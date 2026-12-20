import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About & Help')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const SizedBox(height: AppSpacing.md),
          const Center(child: FairGoLogo(size: 72, showWordmark: true)),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              'Version 1.0.0+1 • Mobile Computing Project',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Text(
                'FairGo empowers passengers and drivers with transparent, real-time fare negotiation, Fair Price Meter indicators, 4-digit Trip PIN verification, emergency SOS, and full English/Urdu (RTL) support.',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.support_agent_rounded, color: AppColors.primary),
                  title: Text('Feedback & Support'),
                  subtitle: Text('support@fairgo.pk'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.shield_rounded, color: AppColors.sos),
                  title: const Text('Emergency Helplines (Pakistan)'),
                  subtitle: const Text('Police: 15  •  Rescue: 1122'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Dial 15 (Police) or 1122 (Rescue) in emergencies.'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
