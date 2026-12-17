import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/features/onboarding/widgets/step_selfie_card.dart';

/// Full-screen Edit Profile page opened directly from ProfileTab or Settings.
class EditProfilePage extends StatefulWidget {
  final OnboardingDraft draft;

  const EditProfilePage({super.key, required this.draft});

  static Future<bool?> open(BuildContext context, OnboardingDraft draft) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditProfilePage(draft: draft)),
    );
  }

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _promptCtrl;
  late String _gender;
  late String _preference;
  late List<String?> _photos;
  bool _saving = false;
  final ImagePicker _picker = ImagePicker();

  static const _genders = ['Woman', 'Man', 'Non-binary'];
  static const _prefs = ['Women', 'Men', 'Everyone'];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.draft.firstName);
    _cityCtrl = TextEditingController(text: widget.draft.city);
    _promptCtrl = TextEditingController(text: widget.draft.vibePrompt);
    _gender = _genders.contains(widget.draft.gender) ? widget.draft.gender : 'Man';
    _preference =
        _prefs.contains(widget.draft.preference) ? widget.draft.preference : 'Everyone';
    _photos = List<String?>.from(widget.draft.photos);
    while (_photos.length < 3) {
      _photos.add(null);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(int index) async {
    HapticFeedback.lightImpact();
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 72,
      maxWidth: 1080,
    );
    if (picked != null && mounted) {
      setState(() => _photos[index] = picked.path);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);

    widget.draft.firstName = _nameCtrl.text.trim();
    widget.draft.city = _cityCtrl.text.trim();
    widget.draft.vibePrompt = _promptCtrl.text.trim();
    widget.draft.gender = _gender;
    widget.draft.preference = _preference;
    for (var i = 0; i < 3; i++) {
      widget.draft.photos[i] = _photos[i];
    }

    await SessionService.saveUserDraft(widget.draft);
    final ok = await ApiService.updateMyProfile(widget.draft);
    await SessionService.saveUserDraft(widget.draft);

    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.obsidianCard,
          content: Text(
            'Photo upload failed — please check your connection and tap Save again.',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      appBar: AppBar(
        backgroundColor: AppColors.obsidian,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.roseGold),
                  )
                : const Text(
                    'Save',
                    style: TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
        children: [
          const Text(
            'YOUR PHOTOS',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(3, (i) {
              final src = _photos[i];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
                  child: VelvetPress(
                    onTap: () => _pickPhoto(i),
                    child: AspectRatio(
                      aspectRatio: 0.8,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.obsidianCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: src != null && src.trim().isNotEmpty
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  VivrPhoto(src, fit: BoxFit.cover),
                                  Positioned(
                                    right: 6,
                                    bottom: 6,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.65),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.edit_rounded,
                                          color: Colors.white, size: 13),
                                    ),
                                  ),
                                ],
                              )
                            : const Center(
                                child: Icon(Icons.add_photo_alternate_outlined,
                                    color: AppColors.roseGold, size: 26),
                              ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 22),
          _EditField(label: 'First Name', controller: _nameCtrl),
          const SizedBox(height: 14),
          _EditField(label: 'Neighborhood / City', controller: _cityCtrl),
          const SizedBox(height: 14),
          _EditField(
            label: 'Vibe Prompt',
            controller: _promptCtrl,
            maxLines: 3,
          ),
          const SizedBox(height: 20),
          const Text(
            'I AM',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _genders.map((g) {
              final selected = _gender == g;
              return ChoiceChip(
                label: Text(g),
                selected: selected,
                selectedColor: AppColors.roseGold,
                backgroundColor: AppColors.obsidianCard,
                labelStyle: TextStyle(
                  color: selected ? AppColors.obsidian : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _gender = g),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text(
            'INTERESTED IN',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _prefs.map((p) {
              final selected = _preference == p;
              return ChoiceChip(
                label: Text(p),
                selected: selected,
                selectedColor: AppColors.roseGold,
                backgroundColor: AppColors.obsidianCard,
                labelStyle: TextStyle(
                  color: selected ? AppColors.obsidian : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _preference = p),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;

  const _EditField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.obsidianCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14.5),
            cursorColor: AppColors.roseGold,
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
          ),
        ),
      ],
    );
  }
}

/// Live 4-Direction + Eye Blink Selfie Re-Verification screen.
/// Used both from "Re-Verify" in Settings and for the compulsory weekly check.
class LiveSelfieReverifyPage extends StatelessWidget {
  final OnboardingDraft draft;
  final bool compulsoryWeekly;

  const LiveSelfieReverifyPage({
    super.key,
    required this.draft,
    this.compulsoryWeekly = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    required OnboardingDraft draft,
    bool compulsoryWeekly = false,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => LiveSelfieReverifyPage(
          draft: draft,
          compulsoryWeekly: compulsoryWeekly,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !compulsoryWeekly,
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        appBar: AppBar(
          backgroundColor: AppColors.obsidian,
          elevation: 0,
          automaticallyImplyLeading: !compulsoryWeekly,
          title: Text(
            compulsoryWeekly
                ? 'Weekly Selfie Check-In'
                : 'Re-Verify Live Selfie',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: SafeArea(
          child: StepSelfieCard(
            draft: draft,
            onVerifiedComplete: () async {
              await SessionService.markSelfieVerifiedNow();
              await ApiService.updateMyProfile(draft);
              if (context.mounted) {
                Navigator.of(context).pop(true);
              }
            },
          ),
        ),
      ),
    );
  }
}
