import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_button.dart';
import 'auth_controller.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  Uint8List? _pickedBytes;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _pickedBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not pick image.')),
      );
    }
  }

  Future<void> _save() async {
    final ok = await ref.read(authControllerProvider.notifier).updateProfile(
          name: _nameCtrl.text,
          phone: _phoneCtrl.text,
          newPhotoBytes: _pickedBytes,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Profile saved' : 'Could not update profile'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final locale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profile)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.primaryContainer,
                  backgroundImage: _pickedBytes != null
                      ? MemoryImage(_pickedBytes!)
                      : (user?.photoUrl.isNotEmpty ?? false)
                          ? NetworkImage(user!.photoUrl) as ImageProvider
                          : null,
                  child: (_pickedBytes == null &&
                          (user?.photoUrl.isEmpty ?? true))
                      ? const Icon(
                          Icons.person_rounded,
                          size: 48,
                          color: AppColors.primary,
                        )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: InkWell(
                    onTap: _pickPhoto,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 16,
                        color: AppColors.onAccentContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              user?.email ?? '',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Chip(
                label: Text(
                  '${user?.role.name.toUpperCase() ?? 'PASSENGER'}  •  ★ ${user?.rating.toStringAsFixed(1) ?? '5.0'}',
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: l10n.fullName,
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.phoneNumber,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FairGoButton(
            label: l10n.save,
            isLoading: auth.isLoading,
            onPressed: _save,
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(l10n.darkMode),
                  value: isDark,
                  onChanged: (_) =>
                      ref.read(themeModeProvider.notifier).toggle(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.translate_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(l10n.language),
                  subtitle: Text(
                    locale.languageCode == 'ur' ? 'اردو (RTL)' : 'English',
                  ),
                  trailing: TextButton(
                    onPressed: () => ref.read(localeProvider.notifier).toggle(),
                    child: Text(locale.languageCode == 'ur' ? 'EN' : 'اردو'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.history_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Ride History & Receipts'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/history'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('FairGo Wallet & Promos'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/wallet'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.bookmarks_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Saved Places (Home / Work)'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/places'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Admin Console'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/admin'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Switch Role'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/role'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.install_mobile_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Install App (Free PWA)'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/install'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('About & Help'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/about'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.science_outlined,
                    color: AppColors.accentDark,
                  ),
                  title: Text(l10n.demoDataTools),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/debug'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FairGoButton(
            label: l10n.signOut,
            isOutlined: true,
            foregroundColor: AppColors.error,
            icon: Icons.logout_rounded,
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (context.mounted) context.go('/auth');
            },
          ),
        ],
      ),
    );
  }
}
