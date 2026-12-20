import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../domain/wallet_promo_models.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const _uuid = Uuid();
  final _promoCtrl = TextEditingController();
  double _balance = 1500;
  final List<WalletTransactionModel> _txs = [
    WalletTransactionModel(
      id: 'tx-1',
      userId: 'demo',
      amountPkr: 1500,
      type: WalletTxType.topUp,
      title: 'Welcome Wallet Credit',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    WalletTransactionModel(
      id: 'tx-2',
      userId: 'demo',
      amountPkr: -220,
      type: WalletTxType.ridePayment,
      title: 'Ride: Gulberg → Liberty',
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
  ];

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  void _topUp(double amount) {
    setState(() {
      _balance += amount;
      _txs.insert(
        0,
        WalletTransactionModel(
          id: _uuid.v4(),
          userId: 'demo',
          amountPkr: amount,
          type: WalletTxType.topUp,
          title: 'Wallet Top-up',
          createdAt: DateTime.now(),
        ),
      );
    });
  }

  void _applyPromo() {
    final promo = PromoCodeModel.findByCode(_promoCtrl.text);
    if (promo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Invalid promo code. Try FAIR20, UNI50, or WELCOME100.'),
        ),
      );
      return;
    }
    _promoCtrl.clear();
    setState(() {
      _balance += promo.maxDiscountPkr;
      _txs.insert(
        0,
        WalletTransactionModel(
          id: _uuid.v4(),
          userId: 'demo',
          amountPkr: promo.maxDiscountPkr,
          type: WalletTxType.promoCredit,
          title: 'Promo ${promo.code}: ${promo.description}',
          createdAt: DateTime.now(),
        ),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Promo applied! +${AppFormatters.pkr(promo.maxDiscountPkr)}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('FairGo Wallet')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primaryLight],
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available Balance',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.pkr(_balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [500.0, 1000.0, 2000.0].map((amt) {
                    return ActionChip(
                      backgroundColor: AppColors.accent,
                      label: Text(
                        '+${amt.toInt()}',
                        style: const TextStyle(
                          color: AppColors.onAccentContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () => _topUp(amt),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Promo Code', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promoCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'FAIR20, UNI50, WELCOME100',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _applyPromo,
                style: ElevatedButton.styleFrom(minimumSize: const Size(96, 50)),
                child: const Text('Apply'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Ledger History', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          ..._txs.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (t.isCredit
                            ? AppColors.success
                            : AppColors.error)
                        .withValues(alpha: 0.14),
                    child: Icon(
                      t.isCredit
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: t.isCredit ? AppColors.success : AppColors.error,
                    ),
                  ),
                  title: Text(t.title),
                  trailing: Text(
                    '${t.isCredit ? '+' : ''}${AppFormatters.pkr(t.amountPkr)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: t.isCredit ? AppColors.success : AppColors.error,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
