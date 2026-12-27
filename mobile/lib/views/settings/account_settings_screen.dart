import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/profile_avatar.dart';
import '../onboarding/language_selection_screen.dart';

class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

  void _message(BuildContext context, String text) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickAvatar(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    try {
      final file =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final error = await auth.uploadAvatar(file);
      if (error != null && context.mounted) _message(context, error);
    } catch (_) {
      if (context.mounted) _message(context, 'Could not open the gallery.');
    }
  }

  Future<void> _setTheme(BuildContext context, ThemeMode mode) async {
    final settings = context.read<SettingsViewModel>();
    final ok = await settings.setThemeMode(mode);
    if (!ok && context.mounted && settings.errorMessage != null) {
      _message(context, settings.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final auth = context.watch<AuthViewModel>();
    final settings = context.watch<SettingsViewModel>();
    final user = auth.user;
    final native = settings.languageNameFor(settings.nativeLang);
    final target = settings.languageNameFor(settings.targetLang);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text(
          'Account',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        shape: Border(bottom: BorderSide(color: p.border)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    GlassCard(
                      accent: true,
                      child: Row(
                        children: [
                          Semantics(
                            button: true,
                            label: 'Change profile photo',
                            child: GestureDetector(
                              onTap: auth.isUploadingAvatar
                                  ? null
                                  : () => _pickAvatar(context),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ProfileAvatar(
                                    avatarUrl: user?.avatarUrl,
                                    size: 76,
                                    outline: false,
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: CircleAvatar(
                                      radius: 13,
                                      backgroundColor: p.surfaceElevated,
                                      child: auth.isUploadingAvatar
                                          ? const SizedBox.square(
                                              dimension: 13,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Icon(
                                              Icons.photo_camera_outlined,
                                              size: 14,
                                              color: p.isDark
                                                  ? AppColors.profileIconDark
                                                  : AppColors.profileIconLight,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.email ?? '',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.surfaceElevated,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    user?.providerLabel ?? '',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.palette_outlined, color: p.textSecondary),
                          const SizedBox(width: 12),
                          const Expanded(child: Text('Theme')),
                          _ThemeToggle(
                            dark: settings.isDarkMode,
                            enabled: !settings.isSavingTheme,
                            onChanged: (mode) => _setTheme(context, mode),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 18,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LanguageSelectionScreen(
                            isOnboarding: false,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.language, color: p.textSecondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              native.isEmpty || target.isEmpty
                                  ? 'Language'
                                  : 'Language ($native → $target)',
                            ),
                          ),
                          Icon(Icons.chevron_right, color: p.textSecondary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: auth.logout,
                style: FilledButton.styleFrom(
                  backgroundColor: p.actionBackground,
                  foregroundColor: p.actionForeground,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout, size: 19),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle({
    required this.dark,
    required this.enabled,
    required this.onChanged,
  });

  final bool dark;
  final bool enabled;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget option(String label, ThemeMode mode, bool selected) => Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            onTap: enabled ? () => onChanged(mode) : null,
            child: Container(
              padding: const EdgeInsets.all(1.3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: selected ? AppColors.accentGradient : null,
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: selected ? p.surface : Colors.transparent,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: selected ? p.textPrimary : p.textMuted,
                  ),
                ),
              ),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          option('Dark', ThemeMode.dark, dark),
          option('Light', ThemeMode.light, !dark),
        ],
      ),
    );
  }
}
