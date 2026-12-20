import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../domain/ride_model.dart';

class RideHistoryScreen extends StatelessWidget {
  const RideHistoryScreen({super.key});

  List<RideModel> _sampleHistory() {
    final now = DateTime.now();
    return [
      RideModel(
        id: 'hist-101',
        passengerId: 'demo-user-001',
        passengerName: 'Ali Khan',
        driverName: 'Usman Tariq',
        driverVehicle: 'Toyota Corolla GLi',
        driverPlate: 'LEA-4821',
        pickup: const RidePlace(
          name: 'Gulberg III',
          address: 'Lahore',
          lat: 31.5204,
          lng: 74.3587,
        ),
        dropoff: const RidePlace(
          name: 'Liberty Market',
          address: 'Lahore',
          lat: 31.5112,
          lng: 74.3435,
        ),
        distanceKm: 3.4,
        durationMin: 12,
        suggestedFarePkr: 220,
        proposedFarePkr: 220,
        agreedFarePkr: 220,
        status: RideStatus.completed,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      RideModel(
        id: 'hist-102',
        passengerId: 'demo-user-001',
        passengerName: 'Ali Khan',
        driverName: 'Hamza Raza',
        driverVehicle: 'Honda City Aspire',
        driverPlate: 'LEC-3317',
        pickup: const RidePlace(
          name: 'FAST NUCES Lahore',
          address: 'Faisal Town',
          lat: 31.4815,
          lng: 74.3030,
        ),
        dropoff: const RidePlace(
          name: 'Emporium Mall',
          address: 'Johar Town',
          lat: 31.4673,
          lng: 74.2662,
        ),
        distanceKm: 6.2,
        durationMin: 18,
        suggestedFarePkr: 330,
        proposedFarePkr: 320,
        agreedFarePkr: 330,
        promoCode: 'FAIR20',
        discountPkr: 66,
        status: RideStatus.completed,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
    ];
  }

  void _showReceipt(BuildContext context, RideModel ride) {
    final df = DateFormat('dd MMM yyyy, hh:mm a');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Trip Receipt'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ride ID: ${ride.id}'),
            if (ride.createdAt != null)
              Text('Date: ${df.format(ride.createdAt!)}'),
            const Divider(),
            Text('From: ${ride.pickup.name}'),
            Text('To: ${ride.dropoff.name}'),
            Text(
              'Driver: ${ride.driverName ?? '-'} (${ride.driverPlate ?? '-'})',
            ),
            const Divider(),
            Text(
              'Fare: ${AppFormatters.pkr(ride.agreedFarePkr ?? ride.proposedFarePkr)}',
            ),
            if (ride.discountPkr > 0)
              Text(
                'Promo (${ride.promoCode}): -${AppFormatters.pkr(ride.discountPkr)}',
                style: const TextStyle(color: AppColors.success),
              ),
            const SizedBox(height: 6),
            Text(
              'Total Paid: ${AppFormatters.pkr(ride.finalPayablePkr)}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rides = _sampleHistory();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ride History')),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: rides.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final r = rides[i];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryContainer,
                child: Icon(Icons.receipt_long_rounded, color: AppColors.primary),
              ),
              title: Text(
                '${r.pickup.name} → ${r.dropoff.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${r.driverName ?? ''} • ${AppFormatters.distanceKm(r.distanceKm)}',
                style: theme.textTheme.bodySmall,
              ),
              trailing: Text(
                AppFormatters.pkr(r.finalPayablePkr),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              onTap: () => _showReceipt(context, r),
            ),
          );
        },
      ),
    );
  }
}
