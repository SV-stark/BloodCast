import 'package:flutter/material.dart';

import '../theme/bloodcast_theme.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.url,
    this.size = 48,
    this.borderRadius = 8,
  });

  final String url;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    if (url.trim().isEmpty) {
      return _Placeholder(size: size, borderRadius: radius);
    }

    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 2).round().clamp(64, 600),
        errorBuilder: (_, _, _) => _Placeholder(size: size, borderRadius: radius),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _Placeholder(size: size, borderRadius: radius);
        },
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.size,
    required this.borderRadius,
  });

  final double size;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF2B1219),
            Color(0xFF171722),
          ],
        ),
        border: Border.all(color: BloodCastColors.borderDark, width: 0.7),
      ),
      child: Icon(
        Icons.podcasts_rounded,
        size: (size * 0.44).clamp(16.0, 56.0),
        color: BloodCastColors.crimsonBright.withValues(alpha: 0.85),
      ),
    );
  }
}
