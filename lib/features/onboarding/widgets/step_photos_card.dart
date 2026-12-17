import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';

class StepPhotosCard extends StatefulWidget {
  final OnboardingDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onContinue;

  const StepPhotosCard({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.onContinue,
  });

  @override
  State<StepPhotosCard> createState() => _StepPhotosCardState();
}

class _StepPhotosCardState extends State<StepPhotosCard> {
  int get _filledCount => widget.draft.photos.where((p) => p != null).length;

  void _swapSlots(int fromIndex, int toIndex) {
    if (fromIndex == toIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      final temp = widget.draft.photos[fromIndex];
      widget.draft.photos[fromIndex] = widget.draft.photos[toIndex];
      widget.draft.photos[toIndex] = temp;
    });
    widget.onChanged();
  }

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(int slotIndex, ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 72,
        maxWidth: 1080,
      );
      if (picked == null || !mounted) return;
      final localPath = picked.path;
      setState(() {
        widget.draft.photos[slotIndex] = localPath;
      });
      widget.onChanged();
      // Pre-upload to Supabase bucket immediately so profile creation is instant & reliable
      ApiService.uploadImageToBucket(
        filePath: localPath,
        bucket: 'profile-photos',
      ).then((url) {
        if (mounted &&
            url.startsWith('http') &&
            widget.draft.photos[slotIndex] == localPath) {
          setState(() => widget.draft.photos[slotIndex] = url);
          widget.onChanged();
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not access photos. Please check permissions.'),
          backgroundColor: AppColors.obsidianCard,
        ),
      );
    }
  }

  void _openPhotoPicker(int slotIndex) {
    HapticFeedback.lightImpact();
    final hasExisting = widget.draft.photos[slotIndex] != null;
    if (!hasExisting) {
      // Empty slot: open phone Gallery directly
      _pickImage(slotIndex, ImageSource.gallery);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.obsidianCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.roseGold),
                title: const Text('Choose from Gallery',
                    style: TextStyle(color: AppColors.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(slotIndex, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.textPrimary),
                title: const Text('Take a Photo',
                    style: TextStyle(color: AppColors.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(slotIndex, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.error),
                title: const Text('Remove Photo',
                    style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    widget.draft.photos[slotIndex] = null;
                  });
                  widget.onChanged();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = _filledCount >= 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'STEP 02 • CURATION',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Show your real\nenergy.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.3,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Hold & drag to reorder slots.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              Text(
                '$_filledCount / 3',
                style: TextStyle(
                  color: canContinue ? AppColors.roseGold : AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // ── 3-Slot Asymmetric Bento Grid ──
          // Left: Large 4:5 vertical main frame | Right: 2 stacked frames matching exact height
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 0.96,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Main Frame (4:5 vertical proportion)
                    Expanded(
                      flex: 62,
                      child: AspectRatio(
                        aspectRatio: 4 / 5,
                        child: _BentoPhotoSlot(
                          index: 0,
                          label: 'Main Frame',
                          assetPath: widget.draft.photos[0],
                          isPrimary: true,
                          onTap: () => _openPhotoPicker(0),
                          onSwapWith: (fromIdx) => _swapSlots(fromIdx, 0),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Right Column: 2 Stacked Frames
                    Expanded(
                      flex: 38,
                      child: Column(
                        children: [
                          Expanded(
                            child: _BentoPhotoSlot(
                              index: 1,
                              label: 'Candid',
                              assetPath: widget.draft.photos[1],
                              isPrimary: false,
                              onTap: () => _openPhotoPicker(1),
                              onSwapWith: (fromIdx) => _swapSlots(fromIdx, 1),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: _BentoPhotoSlot(
                              index: 2,
                              label: 'Moment',
                              assetPath: widget.draft.photos[2],
                              isPrimary: false,
                              onTap: () => _openPhotoPicker(2),
                              onSwapWith: (fromIdx) => _swapSlots(fromIdx, 2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Quick subtle auto-curate link for fast UI testing
          if (_filledCount < 3)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: VelvetPress(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      for (var i = 0; i < 3; i++) {
                        widget.draft.photos[i] ??=
                            VivrMockData.sampleGalleryPhotos[i];
                      }
                    });
                    widget.onChanged();
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      'Auto-fill sample photos',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.glassBorder,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          VelvetGradientButton(
            label: canContinue ? 'Continue' : 'Add at least 1 photo',
            enabled: canContinue,
            onTap: widget.onContinue,
          ),
        ],
      ),
    );
  }
}

class _BentoPhotoSlot extends StatelessWidget {
  final int index;
  final String label;
  final String? assetPath;
  final bool isPrimary;
  final VoidCallback onTap;
  final ValueChanged<int> onSwapWith;

  const _BentoPhotoSlot({
    required this.index,
    required this.label,
    required this.assetPath,
    required this.isPrimary,
    required this.onTap,
    required this.onSwapWith,
  });

  @override
  Widget build(BuildContext context) {
    final slotWidget = DragTarget<int>(
      onWillAcceptWithDetails: (details) => details.data != index,
      onAcceptWithDetails: (details) => onSwapWith(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return VelvetPress(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: VivrCurves.velvet,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: assetPath != null
                  ? AppColors.obsidianCard
                  : AppColors.glassFill,
              border: isHovering
                  ? Border.all(color: AppColors.roseGold, width: 1.5)
                  : (assetPath != null
                      ? Border.all(color: AppColors.glassBorder, width: 1)
                      : null),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 360),
                switchInCurve: VivrCurves.velvet,
                child: assetPath != null
                    ? _FilledPhotoContent(
                        key: ValueKey(assetPath),
                        assetPath: assetPath!,
                        isPrimary: isPrimary,
                      )
                    : _EmptyDashedContent(
                        key: ValueKey('empty-$index'),
                        label: label,
                        isPrimary: isPrimary,
                      ),
              ),
            ),
          ),
        );
      },
    );

    if (assetPath == null) return slotWidget;

    return LongPressDraggable<int>(
      data: index,
      onDragStarted: () => HapticFeedback.mediumImpact(),
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          width: isPrimary ? 150 : 105,
          height: isPrimary ? 190 : 130,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.roseGold, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 24,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: VivrPhoto(assetPath, fit: BoxFit.cover),
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: slotWidget,
      ),
      child: slotWidget,
    );
  }
}

class _FilledPhotoContent extends StatelessWidget {
  final String assetPath;
  final bool isPrimary;

  const _FilledPhotoContent({
    super.key,
    required this.assetPath,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        VivrPhoto(assetPath, fit: BoxFit.cover),
        // Subtle top-right corner drag/reorder handle
        Positioned(
          top: 10,
          right: 10,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: const Icon(
                  Icons.drag_indicator_rounded,
                  color: AppColors.textPrimary,
                  size: 15,
                ),
              ),
            ),
          ),
        ),
        if (isPrimary)
          Positioned(
            left: 12,
            bottom: 12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: const Text(
                    'Cover',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyDashedContent extends StatelessWidget {
  final String label;
  final bool isPrimary;

  const _EmptyDashedContent({
    super.key,
    required this.label,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: Colors.white.withValues(alpha: 0.14),
        radius: 21,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isPrimary ? 44 : 34,
              height: isPrimary ? 44 : 34,
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Icon(
                Icons.add_rounded,
                color: AppColors.textSecondary,
                size: isPrimary ? 22 : 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: isPrimary ? 12 : 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedRRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(1);

    final path = Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashSpace = 5.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}

class _SampleGallerySheet extends StatelessWidget {
  final int slotIndex;
  final bool hasExisting;
  final ValueChanged<String> onSelectPhoto;
  final VoidCallback onFillAll;
  final VoidCallback onRemove;

  const _SampleGallerySheet({
    required this.slotIndex,
    required this.hasExisting,
    required this.onSelectPhoto,
    required this.onFillAll,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppColors.glassBorder),
          left: BorderSide(color: AppColors.glassBorder),
          right: BorderSide(color: AppColors.glassBorder),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.glassBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Choose Photo • Slot ${slotIndex + 1}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                VelvetPress(
                  onTap: onFillAll,
                  child: const Text(
                    'Fill all 3',
                    style: TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Prototype gallery preview (local device picker connects later)',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 136,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: VivrMockData.sampleGalleryPhotos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final path = VivrMockData.sampleGalleryPhotos[i];
                  return VelvetPress(
                    onTap: () => onSelectPhoto(path),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: AspectRatio(
                        aspectRatio: 4 / 5,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(path, fit: BoxFit.cover),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.glassBorder),
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (hasExisting) ...[
              const SizedBox(height: 16),
              VelvetPress(
                onTap: onRemove,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Remove from slot',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
