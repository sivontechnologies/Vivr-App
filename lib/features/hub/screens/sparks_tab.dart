import 'package:flutter/material.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_curved_header.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/features/hub/widgets/video_date_sheet.dart';

class SparksTab extends StatelessWidget {
  final List<VerifiedProfile> likedProfiles;

  const SparksTab({super.key, required this.likedProfiles});

  @override
  Widget build(BuildContext context) {
    final activeSparks = <VerifiedProfile>[
      ...likedProfiles,
      ...VivrMockData.discoveryFeed.take(2),
    ];
    final seenIds = <String>{};
    final uniqueSparks = activeSparks.where((p) => seenIds.add(p.id)).toList();

    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return VivrCurvedHeaderPage(
      subtitle: 'Vivr • Mutual Interest',
      title: 'Sparks',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppColors.roseGold, size: 13),
            SizedBox(width: 6),
            Text(
              '2 / 3 Active',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, 20, 18, 140 + bottomInset),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Vivr caps active chats at 3 so every spark gets real attention.',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.8),
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(height: 18),

        ...uniqueSparks.map((profile) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.obsidianCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: VivrPhoto(
                      profile.photos.first,
                      width: 64,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${profile.name}, ${profile.age}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profile.city,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          profile.sharedVibe,
                          style: const TextStyle(
                            color: AppColors.roseGold,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  VelvetPress(
                    onTap: () => VideoDateSheet.show(context, profile),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: const Icon(
                        Icons.videocam_outlined,
                        color: AppColors.textPrimary,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    ),
    );
  }
}
