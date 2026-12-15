import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vivr/core/theme/app_colors.dart';

/// Universal photo renderer for Vivr:
/// Supports Supabase Storage `https://` URLs, local picked `File` paths,
/// and bundled `assets/` images with graceful fallback.
class VivrPhoto extends StatelessWidget {
  final String? source;
  final BoxFit fit;
  final Alignment alignment;
  final double? width;
  final double? height;
  final String fallbackAsset;

  const VivrPhoto(
    this.source, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.fallbackAsset = 'assets/images/portrait_vinyl.jpg',
  });

  @override
  Widget build(BuildContext context) {
    final src = (source ?? '').trim();
    if (src.isEmpty) {
      return Image.asset(
        fallbackAsset,
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
      );
    }

    if (src.startsWith('http://') || src.startsWith('https://')) {
      final decodeWidth = (width != null && width!.isFinite)
          ? (width! * 2.5).round().clamp(160, 1080)
          : 900;
      return CachedNetworkImage(
        imageUrl: src,
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
        memCacheWidth: decodeWidth,
        maxWidthDiskCache: 1080,
        fadeInDuration: const Duration(milliseconds: 140),
        fadeOutDuration: const Duration(milliseconds: 80),
        placeholder: (context, _) => Container(
          width: width,
          height: height,
          color: AppColors.obsidianCard,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.roseGold,
            ),
          ),
        ),
        errorWidget: (_, __, ___) => Image.asset(
          fallbackAsset,
          fit: fit,
          alignment: alignment,
          width: width,
          height: height,
        ),
      );
    }

    if (src.startsWith('assets/')) {
      return Image.asset(
        src,
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAsset,
          fit: fit,
          alignment: alignment,
          width: width,
          height: height,
        ),
      );
    }

    final file = File(src);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAsset,
          fit: fit,
          alignment: alignment,
          width: width,
          height: height,
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      color: AppColors.obsidianCard,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_outline_rounded,
        color: AppColors.textMuted,
        size: 32,
      ),
    );
  }
}
