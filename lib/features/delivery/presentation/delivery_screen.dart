import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../rides/domain/ride_model.dart';
import '../../rides/domain/vehicle_type_model.dart';

/// Stage 2: Cargo & Parcel Delivery flow using FairGo's vehicle-type pricing
/// and handover Delivery PIN verification.
class DeliveryScreen extends ConsumerStatefulWidget {
  const DeliveryScreen({super.key});

  @override
  ConsumerState<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends ConsumerState<DeliveryScreen> {
  final _itemCtrl = TextEditingController(text: 'Electronics Box');
  final _senderCtrl = TextEditingController(text: 'Ali Khan');
  final _receiverCtrl = TextEditingController(text: 'Bilal Tariq');
  final _receiverPhoneCtrl = TextEditingController(text: '+92 300 5550199');
  final _notesCtrl = TextEditingController();

  VehicleTypeModel _selectedVehicle = VehicleTypeModel.cargoTypes.first;
  String _weightClass = 'Small (<5 kg)';
  bool _fragile = false;
  double _distanceKm = 6.5;
  double _offerAdjust = 0;
  bool _submitted = false;
  final String _deliveryPin = RideModel.generateTripPin();

  static const _weights = {
    'Small (<5 kg)': 0.0,
    'Medium (5-25 kg)': 80.0,
    'Large (25-100 kg)': 200.0,
    'Heavy (100+ kg)': 450.0,
  };

  @override
  void dispose() {
    _itemCtrl.dispose();
    _senderCtrl.dispose();
    _receiverCtrl.dispose();
    _receiverPhoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final breakdown = _selectedVehicle.calculateFare(
      distanceKm: _distanceKm,
      durationMin: _distanceKm * 3,
      weightSurchargePkr: _weights[_weightClass] ?? 0,
    );
    final proposed = (breakdown.suggestedFare + _offerAdjust)
        .clamp(breakdown.minAllowedFare, 99999.0);

    return Scaffold(
      appBar: AppBar(title: const Text('Parcel & Cargo Delivery')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (_submitted)
            Card(
              color: AppColors.primaryContainer.withValues(alpha: 0.5),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.success),
                        const SizedBox(width: 8),
                        Text(
                          'Delivery Requested!',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Vehicle: ${_selectedVehicle.name} • Fare: ${AppFormatters.pkr(proposed)}'),
                    Text(
                      'Handover PIN for Receiver: $_deliveryPin',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _submitted = false),
                      child: const Text('Create Another Delivery'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Text('Choose Cargo Vehicle', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: 98,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: VehicleTypeModel.cargoTypes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final v = VehicleTypeModel.cargoTypes[i];
                  final selected = v.id == _selectedVehicle.id;
                  return InkWell(
                    onTap: () => setState(() {
                      _selectedVehicle = v;
                      _offerAdjust = 0;
                    }),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 112,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryContainer
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : theme.colorScheme.outline,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(v.icon, color: AppColors.primary),
                          const SizedBox(height: 4),
                          Text(
                            v.shortLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            v.capacity,
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _itemCtrl,
              decoration: const InputDecoration(labelText: 'Item Type / Description'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _weightClass,
              decoration: const InputDecoration(labelText: 'Approximate Weight Class'),
              items: _weights.keys
                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _weightClass = v);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fragile item (handle with care)'),
              value: _fragile,
              onChanged: (v) => setState(() => _fragile = v),
            ),
            const SizedBox(height: 6),
            Text('Estimated Route Distance: ${_distanceKm.toStringAsFixed(1)} km'),
            Slider(
              value: _distanceKm,
              min: 1,
              max: 50,
              onChanged: (v) => setState(() => _distanceKm = v),
            ),
            TextField(
              controller: _senderCtrl,
              decoration: const InputDecoration(labelText: 'Sender Name'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _receiverCtrl,
                    decoration: const InputDecoration(labelText: 'Receiver Name'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _receiverPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Receiver Phone'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(labelText: 'Delivery Notes (optional)'),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    Text(
                      'Suggested Fair Price: ${AppFormatters.pkr(breakdown.suggestedFare)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton.filled(
                          onPressed: () => setState(() => _offerAdjust -= 20),
                          icon: const Icon(Icons.remove),
                        ),
                        Text(
                          AppFormatters.pkr(proposed),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        IconButton.filled(
                          onPressed: () => setState(() => _offerAdjust += 20),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FairGoButton(
              label: 'Request ${_selectedVehicle.name} • ${AppFormatters.pkr(proposed)}',
              icon: Icons.local_shipping_rounded,
              onPressed: () => setState(() => _submitted = true),
            ),
          ],
        ],
      ),
    );
  }
}
