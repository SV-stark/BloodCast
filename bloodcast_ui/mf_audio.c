#define COBJMACROS
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <objbase.h>
#include <oleauto.h>
#include <mfapi.h>
#include <mfmediaengine.h>
#include <audiosessiontypes.h>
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

/// Plays a direct audio URL or local file path using Windows Media Foundation (`IMFMediaEngine`).
/// HTTP redirect resolution is handled in pure Blood via `pkg/http`.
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

    BSTR bstr = SysAllocString(wurl);
    HeapFree(GetProcessHeap(), 0, wurl);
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

void bc_mf_set_volume(double vol) {
    if (g_engine != NULL) {
        double v = vol < 0.0 ? 0.0 : (vol > 1.0 ? 1.0 : vol);
        IMFMediaEngine_SetVolume(g_engine, v);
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
