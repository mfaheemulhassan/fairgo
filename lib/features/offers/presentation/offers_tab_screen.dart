import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../rides/domain/wallet_promo_models.dart';

class OffersTabScreen extends StatelessWidget {
  const OffersTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Offers & Promos')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ...PromoCodeModel.builtInPromos.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.accentContainer,
                    child: Icon(
                      Icons.local_offer_rounded,
                      color: AppColors.accentDark,
                    ),
                  ),
                  title: Text(
                    p.code,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(p.description),
                  trailing: TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: p.code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied promo code: ${p.code}')),
                      );
                    },
                    child: const Text('Copy'),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            color: AppColors.primaryContainer.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Invite Friends & Earn', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                    'Share code FAIRGO-UNI26 and both get PKR 150 wallet credit after the first ride.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        const ClipboardData(text: 'FAIRGO-UNI26'),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Referral code copied!')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('FAIRGO-UNI26'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
