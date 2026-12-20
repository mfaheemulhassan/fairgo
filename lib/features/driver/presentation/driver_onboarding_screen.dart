import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../rides/domain/driver_model.dart';
import 'driver_controller.dart';

class DriverOnboardingScreen extends ConsumerStatefulWidget {
  const DriverOnboardingScreen({super.key});

  @override
  ConsumerState<DriverOnboardingScreen> createState() =>
      _DriverOnboardingScreenState();
}

class _DriverOnboardingScreenState
    extends ConsumerState<DriverOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _makeCtrl = TextEditingController(text: 'Toyota');
  final _modelCtrl = TextEditingController(text: 'Corolla GLi');
  final _colorCtrl = TextEditingController(text: 'Silver');
  final _plateCtrl = TextEditingController(text: 'LEA-4821');
  String _category = 'economy';

  Uint8List? _cnicBytes;
  Uint8List? _licenseBytes;
  Uint8List? _vehicleBytes;

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _colorCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDoc(String kind) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        if (kind == 'cnic') _cnicBytes = bytes;
        if (kind == 'license') _licenseBytes = bytes;
        if (kind == 'vehicle') _vehicleBytes = bytes;
      });
    } catch (_) {}
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(driverControllerProvider.notifier).submitOnboarding(
          vehicle: DriverVehicleInfo(
            make: _makeCtrl.text.trim(),
            model: _modelCtrl.text.trim(),
            color: _colorCtrl.text.trim(),
            plateNumber: _plateCtrl.text.trim().toUpperCase(),
            category: _category,
          ),
          documents: DriverDocuments(
            cnicUrl: _cnicBytes != null ? 'uploaded://cnic' : '',
            licenseUrl: _licenseBytes != null ? 'uploaded://license' : '',
            vehiclePhotoUrl: _vehicleBytes != null ? 'uploaded://vehicle' : '',
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Submitted! Your account is pending admin verification.'),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(driverControllerProvider).verificationStatus;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Driver Onboarding')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _StatusBanner(status: status),
            const SizedBox(height: AppSpacing.lg),
            Text('Vehicle Details', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            TextFormField(
              controller: _makeCtrl,
              decoration: const InputDecoration(labelText: 'Make (e.g. Toyota)'),
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _modelCtrl,
              decoration: const InputDecoration(labelText: 'Model (e.g. Corolla)'),
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _colorCtrl,
                    decoration: const InputDecoration(labelText: 'Color'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextFormField(
                    controller: _plateCtrl,
                    decoration: const InputDecoration(labelText: 'Plate No.'),
                    validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              children: ['economy', 'comfort', 'bike', 'ac'].map((c) {
                return ChoiceChip(
                  label: Text(c.toUpperCase()),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Verification Documents', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            _DocTile(
              title: 'CNIC (Front)',
              uploaded: _cnicBytes != null,
              onTap: () => _pickDoc('cnic'),
            ),
            const SizedBox(height: 8),
            _DocTile(
              title: 'Driving License',
              uploaded: _licenseBytes != null,
              onTap: () => _pickDoc('license'),
            ),
            const SizedBox(height: 8),
            _DocTile(
              title: 'Vehicle Photo',
              uploaded: _vehicleBytes != null,
              onTap: () => _pickDoc('vehicle'),
            ),
            const SizedBox(height: AppSpacing.xl),
            FairGoButton(
              label: 'Submit for Verification',
              icon: Icons.verified_user_outlined,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});
  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon, label) = switch (status) {
      VerificationStatus.approved => (
          AppColors.success,
          Icons.verified_rounded,
          'Verified Driver — ready to receive rides.',
        ),
      VerificationStatus.rejected => (
          AppColors.error,
          Icons.cancel_rounded,
          'Verification rejected — please re-upload documents.',
        ),
      VerificationStatus.pending => (
          AppColors.warning,
          Icons.hourglass_top_rounded,
          'Pending Verification — admin review in progress.',
        ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.title,
    required this.uploaded,
    required this.onTap,
  });

  final String title;
  final bool uploaded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          uploaded ? Icons.check_circle_rounded : Icons.upload_file_rounded,
          color: uploaded ? AppColors.success : AppColors.primary,
        ),
        title: Text(title),
        subtitle: Text(uploaded ? 'Selected for upload' : 'Tap to upload image'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
