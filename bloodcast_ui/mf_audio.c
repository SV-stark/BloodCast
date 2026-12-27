#define COBJMACROS
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <objbase.h>
#include <oleauto.h>
#include <mfapi.h>
#include <mfmediaengine.h>
#include <audiosessiontypes.h>
#include <winhttp.h>
#include <commdlg.h>
#include <math.h>
#include <string.h>

typedef struct BcNotify {
    IMFMediaEngineNotifyVtbl *lpVtbl;
    LONG ref;
} BcNotify;

static HRESULT STDMETHODCALLTYPE bc_notify_qi(IMFMediaEngineNotify *This, REFIID riid, void **ppv) {
    if (IsEqualIID(riid, &IID_IUnknown) || IsEqualIID(riid, &IID_IMFMediaEngineNotify)) {
        *ppv = This;
        IMFMediaEngineNotify_AddRef(This);
        return S_OK;
    }
    *ppv = NULL;
    return E_NOINTERFACE;
}

static ULONG STDMETHODCALLTYPE bc_notify_addref(IMFMediaEngineNotify *This) {
    return (ULONG)InterlockedIncrement(&((BcNotify *)This)->ref);
}

static ULONG STDMETHODCALLTYPE bc_notify_release(IMFMediaEngineNotify *This) {
    return (ULONG)InterlockedDecrement(&((BcNotify *)This)->ref);
}

static HRESULT STDMETHODCALLTYPE bc_notify_event(
    IMFMediaEngineNotify *This,
    DWORD event_id,
    DWORD_PTR param1,
    DWORD param2
) {
    (void)This; (void)event_id; (void)param1; (void)param2;
    return S_OK;
}

static IMFMediaEngineNotifyVtbl g_notify_vtbl = {
    bc_notify_qi,
    bc_notify_addref,
    bc_notify_release,
    bc_notify_event
};

static BcNotify g_notify = { &g_notify_vtbl, 1 };
static IMFMediaEngine *g_engine = NULL;
static BOOL g_mf_started = FALSE;
static BOOL g_com_init = FALSE;

static int bc_ensure_engine(void) {
    if (g_engine != NULL) return 0;

    HRESULT hr = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
    if (SUCCEEDED(hr)) g_com_init = TRUE;

    if (!g_mf_started) {
        hr = MFStartup(MF_VERSION, MFSTARTUP_FULL);
        if (FAILED(hr)) return (int)hr;
        g_mf_started = TRUE;
    }

    IMFMediaEngineClassFactory *factory = NULL;
    hr = CoCreateInstance(
        &CLSID_MFMediaEngineClassFactory,
        NULL,
        CLSCTX_INPROC_SERVER,
        &IID_IMFMediaEngineClassFactory,
        (void **)&factory
    );
    if (FAILED(hr) || factory == NULL) return (int)(hr ? hr : E_FAIL);

    IMFAttributes *attrs = NULL;
    hr = MFCreateAttributes(&attrs, 2);
    if (FAILED(hr) || attrs == NULL) {
        IMFMediaEngineClassFactory_Release(factory);
        return (int)(hr ? hr : E_FAIL);
    }

    IMFAttributes_SetUnknown(attrs, &MF_MEDIA_ENGINE_CALLBACK, (IUnknown *)&g_notify);
    IMFAttributes_SetUINT32(attrs, &MF_MEDIA_ENGINE_AUDIO_CATEGORY, AudioCategory_Media);

    hr = IMFMediaEngineClassFactory_CreateInstance(
        factory,
        MF_MEDIA_ENGINE_AUDIOONLY,
        attrs,
        &g_engine
    );

    IMFAttributes_Release(attrs);
    IMFMediaEngineClassFactory_Release(factory);

    if (FAILED(hr) || g_engine == NULL) {
        g_engine = NULL;
        return (int)(hr ? hr : E_FAIL);
    }

    IMFMediaEngine_SetVolume(g_engine, 1.0);
    return 0;
}

/// Resolves multi-hop podcast CDN redirects (pscrb.fm -> podtrac -> CDN) using WinHTTP HEAD
/// so IMFMediaEngine receives a direct streamable HTTPS MP3 URL.
static void bc_resolve_redirects(const WCHAR *in_url, WCHAR *out_url, DWORD out_chars) {
    wcsncpy_s(out_url, out_chars, in_url, _TRUNCATE);

    URL_COMPONENTS uc;
    WCHAR host[256];
    WCHAR path[2048];
    ZeroMemory(&uc, sizeof(uc));
    uc.dwStructSize = sizeof(uc);
    uc.lpszHostName = host;
    uc.dwHostNameLength = 256;
    uc.lpszUrlPath = path;
    uc.dwUrlPathLength = 2048;

    if (!WinHttpCrackUrl(in_url, 0, 0, &uc)) return;

    HINTERNET hSession = WinHttpOpen(
        L"BloodCast/1.0",
        WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
        WINHTTP_NO_PROXY_NAME,
        WINHTTP_NO_PROXY_BYPASS,
        0
    );
    if (!hSession) return;
    WinHttpSetTimeouts(hSession, 4000, 4000, 4000, 4000);

    HINTERNET hConn = WinHttpConnect(hSession, host, uc.nPort, 0);
    if (!hConn) {
        WinHttpCloseHandle(hSession);
        return;
    }

    DWORD flags = (uc.nScheme == INTERNET_SCHEME_HTTPS) ? WINHTTP_FLAG_SECURE : 0;
    HINTERNET hReq = WinHttpOpenRequest(
        hConn,
        L"GET",
        path,
        NULL,
        WINHTTP_NO_REFERER,
        WINHTTP_DEFAULT_ACCEPT_TYPES,
        flags
    );
    if (hReq) {
        DWORD policy = WINHTTP_OPTION_REDIRECT_POLICY_ALWAYS;
        WinHttpSetOption(hReq, WINHTTP_OPTION_REDIRECT_POLICY, &policy, sizeof(policy));
        LPCWSTR range_hdr = L"Range: bytes=0-1\r\n";
        if (WinHttpSendRequest(hReq, range_hdr, (DWORD)-1, WINHTTP_NO_REQUEST_DATA, 0, 0, 0) &&
            WinHttpReceiveResponse(hReq, NULL)) {
            DWORD len_bytes = out_chars * (DWORD)sizeof(WCHAR);
            WinHttpQueryOption(hReq, WINHTTP_OPTION_URL, out_url, &len_bytes);
        }
        WinHttpCloseHandle(hReq);
    }
    WinHttpCloseHandle(hConn);
    WinHttpCloseHandle(hSession);
}

typedef struct BcResolveJob {
    WCHAR url[4096];
    double start_sec;
    double speed;
    volatile LONG done;
    WCHAR resolved[4096];
} BcResolveJob;

static BcResolveJob *g_pending_job = NULL;
static CRITICAL_SECTION g_job_cs;
static BOOL g_job_cs_init = FALSE;

static void bc_ensure_job_cs(void) {
    if (!g_job_cs_init) {
        InitializeCriticalSection(&g_job_cs);
        g_job_cs_init = TRUE;
    }
}

static int bc_start_source_now(const WCHAR *final_wurl, double start_sec, double speed) {
    int er = bc_ensure_engine();
    if (er != 0) return er;
    BSTR bstr = SysAllocString(final_wurl);
    if (bstr == NULL) return -4;
    double spd = (speed >= 0.25 && speed <= 4.0) ? speed : 1.0;
    IMFMediaEngine_SetAutoPlay(g_engine, TRUE);
    HRESULT hr = IMFMediaEngine_SetSource(g_engine, bstr);
    SysFreeString(bstr);
    if (FAILED(hr)) return (int)hr;
    IMFMediaEngine_Load(g_engine);
    IMFMediaEngine_SetPlaybackRate(g_engine, spd);
    if (start_sec > 0.0) {
        IMFMediaEngine_SetCurrentTime(g_engine, start_sec);
    }
    hr = IMFMediaEngine_Play(g_engine);
    return SUCCEEDED(hr) ? 0 : (int)hr;
}

static DWORD WINAPI bc_resolve_thread(LPVOID param) {
    BcResolveJob *job = (BcResolveJob *)param;
    bc_resolve_redirects(job->url, job->resolved, 4096);
    InterlockedExchange(&job->done, 1);
    return 0;
}

int bc_mf_poll_ready(void) {
    if (!g_job_cs_init) return 0;
    EnterCriticalSection(&g_job_cs);
    BcResolveJob *job = g_pending_job;
    if (job != NULL && InterlockedCompareExchange(&job->done, 1, 1) == 1) {
        g_pending_job = NULL;
        LeaveCriticalSection(&g_job_cs);
        int rc = bc_start_source_now(job->resolved, job->start_sec, job->speed);
        HeapFree(GetProcessHeap(), 0, job);
        return rc == 0 ? 1 : -1;
    }
    LeaveCriticalSection(&g_job_cs);
    return 0;
}

int bc_mf_play_url(const char *url, double start_sec, double speed) {
    if (url == NULL || url[0] == '\0') return -1;
    int er = bc_ensure_engine();
    if (er != 0) return er;

    char full_path[MAX_PATH * 2];
    const char *src_url = url;
    BOOL is_net = (strstr(url, "://") != NULL);
    if (!is_net) {
        DWORD fl = GetFullPathNameA(url, sizeof(full_path), full_path, NULL);
        if (fl > 0 && fl < sizeof(full_path)) {
            src_url = full_path;
        }
    }

    int wlen = MultiByteToWideChar(CP_UTF8, 0, src_url, -1, NULL, 0);
    if (wlen <= 0) return -2;
    WCHAR *wurl = (WCHAR *)HeapAlloc(GetProcessHeap(), 0, (SIZE_T)wlen * sizeof(WCHAR));
    if (wurl == NULL) return -3;
    MultiByteToWideChar(CP_UTF8, 0, src_url, -1, wurl, wlen);

    if (!is_net) {
        int rc = bc_start_source_now(wurl, start_sec, speed);
        HeapFree(GetProcessHeap(), 0, wurl);
        return rc;
    }

    /* Non-blocking background redirect resolution so the UI thread never hangs! */
    bc_ensure_job_cs();
    BcResolveJob *job = (BcResolveJob *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, sizeof(BcResolveJob));
    if (job == NULL) {
        HeapFree(GetProcessHeap(), 0, wurl);
        return -5;
    }
    wcsncpy_s(job->url, 4096, wurl, _TRUNCATE);
    wcsncpy_s(job->resolved, 4096, wurl, _TRUNCATE);
    job->start_sec = start_sec;
    job->speed = speed;
    job->done = 0;
    HeapFree(GetProcessHeap(), 0, wurl);

    EnterCriticalSection(&g_job_cs);
    g_pending_job = job;
    LeaveCriticalSection(&g_job_cs);

    HANDLE th = CreateThread(NULL, 0, bc_resolve_thread, job, 0, NULL);
    if (th != NULL) {
        CloseHandle(th);
    } else {
        InterlockedExchange(&job->done, 1);
    }
    return 0;
}

void bc_mf_pause(void) {
    if (g_engine != NULL) {
        IMFMediaEngine_Pause(g_engine);
    }
}

void bc_mf_resume(void) {
    if (g_engine != NULL) {
        IMFMediaEngine_Play(g_engine);
    }
}

void bc_mf_seek(double sec) {
    if (g_engine != NULL) {
        IMFMediaEngine_SetCurrentTime(g_engine, sec < 0.0 ? 0.0 : sec);
    }
}

void bc_mf_set_speed(double speed) {
    if (g_engine != NULL && speed >= 0.25 && speed <= 4.0) {
        IMFMediaEngine_SetPlaybackRate(g_engine, speed);
    }
}

double bc_mf_position(void) {
    if (g_engine == NULL) return 0.0;
    double p = IMFMediaEngine_GetCurrentTime(g_engine);
    return (isfinite(p) && p >= 0.0) ? p : 0.0;
}

double bc_mf_duration(void) {
    if (g_engine == NULL) return 0.0;
    double d = IMFMediaEngine_GetDuration(g_engine);
    return (isfinite(d) && d > 0.0) ? d : 0.0;
}

static BOOL CALLBACK bc_set_icon_enum(HWND hwnd, LPARAM lparam) {
    DWORD pid = 0;
    GetWindowThreadProcessId(hwnd, &pid);
    if (pid == GetCurrentProcessId() && IsWindowVisible(hwnd)) {
        HICON *icons = (HICON *)lparam;
        if (icons[0]) SendMessageA(hwnd, WM_SETICON, ICON_BIG, (LPARAM)icons[0]);
        if (icons[1]) SendMessageA(hwnd, WM_SETICON, ICON_SMALL, (LPARAM)icons[1]);
    }
    return TRUE;
}

static BOOL g_icon_applied = FALSE;

void bc_apply_window_icon(void) {
    if (g_icon_applied) return;
    HICON icons[2];
    icons[0] = (HICON)LoadImageA(NULL, "bloodcast.ico", IMAGE_ICON, 256, 256, LR_LOADFROMFILE | LR_DEFAULTSIZE);
    icons[1] = (HICON)LoadImageA(NULL, "bloodcast.ico", IMAGE_ICON, 32, 32, LR_LOADFROMFILE);
    if (icons[0] || icons[1]) {
        EnumWindows(bc_set_icon_enum, (LPARAM)icons);
        g_icon_applied = TRUE;
    }
}

void bc_init_cwd(void) {
    char buf[MAX_PATH * 2];
    DWORD n = GetModuleFileNameA(NULL, buf, sizeof(buf));
    if (n == 0 || n >= sizeof(buf)) return;
    char *slash = strrchr(buf, '\\');
    if (slash != NULL) {
        *slash = '\0';
        SetCurrentDirectoryA(buf);
    }
}

int bc_pick_open_opml(char *out_path, unsigned int cap) {
    if (!out_path || cap < 2) return 0;
    out_path[0] = '\0';
    OPENFILENAMEA ofn;
    ZeroMemory(&ofn, sizeof(ofn));
    ofn.lStructSize = sizeof(ofn);
    ofn.lpstrFilter = "OPML Files (*.opml;*.xml)\0*.opml;*.xml\0All Files (*.*)\0*.*\0";
    ofn.lpstrFile = out_path;
    ofn.nMaxFile = cap;
    ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR;
    return GetOpenFileNameA(&ofn) ? 1 : 0;
}

int bc_pick_save_opml(char *out_path, unsigned int cap) {
    if (!out_path || cap < 2) return 0;
    strncpy_s(out_path, cap, "bloodcast-subscriptions.opml", _TRUNCATE);
    OPENFILENAMEA ofn;
    ZeroMemory(&ofn, sizeof(ofn));
    ofn.lStructSize = sizeof(ofn);
    ofn.lpstrFilter = "OPML Files (*.opml)\0*.opml\0All Files (*.*)\0*.*\0";
    ofn.lpstrDefExt = "opml";
    ofn.lpstrFile = out_path;
    ofn.nMaxFile = cap;
    ofn.Flags = OFN_OVERWRITEPROMPT | OFN_NOCHANGEDIR;
    return GetSaveFileNameA(&ofn) ? 1 : 0;
}

void bc_mf_close(void) {
    if (g_engine != NULL) {
        IMFMediaEngine_Shutdown(g_engine);
        IMFMediaEngine_Release(g_engine);
        g_engine = NULL;
    }
    if (g_mf_started) {
        MFShutdown();
        g_mf_started = FALSE;
    }
    if (g_com_init) {
        CoUninitialize();
        g_com_init = FALSE;
    }
}
