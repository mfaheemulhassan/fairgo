import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fairgo_button.dart';

/// Intercity ride request screen: from/to city, date/time, seats, and fair fare negotiation.
class IntercityScreen extends StatefulWidget {
  const IntercityScreen({super.key});

  @override
  State<IntercityScreen> createState() => _IntercityScreenState();
}

class _IntercityScreenState extends State<IntercityScreen> {
  static const _cities = [
    'Islamabad',
    'Rawalpindi',
    'Lahore',
    'Peshawar',
    'Faisalabad',
    'Multan',
    'Abbottabad',
    'Murree',
  ];

  static const _distanceMatrixKm = <String, double>{
    'Islamabad->Lahore': 375,
    'Islamabad->Peshawar': 185,
    'Islamabad->Faisalabad': 320,
    'Islamabad->Multan': 535,
    'Islamabad->Abbottabad': 125,
    'Islamabad->Murree': 65,
    'Rawalpindi->Lahore': 365,
  };

  String _fromCity = 'Islamabad';
  String _toCity = 'Lahore';
  DateTime _departure = DateTime.now().add(const Duration(hours: 3));
  int _seats = 2;
  double _offerAdjust = 0;
  bool _submitted = false;

  double get _estDistanceKm {
    final a = '$_fromCity->$_toCity';
    final b = '$_toCity->$_fromCity';
    return _distanceMatrixKm[a] ?? _distanceMatrixKm[b] ?? 260.0;
  }

  double get _suggestedFare => ((_estDistanceKm * 12) + (_seats * 450))
      .roundToDouble();

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _departure,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_departure),
    );
    if (time == null || !mounted) return;
    setState(() {
      _departure = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final proposed = (_suggestedFare + _offerAdjust).clamp(500.0, 99999.0);
    final df = DateFormat('EEE, dd MMM • hh:mm a');

    return Scaffold(
      appBar: AppBar(title: const Text('Intercity Rides')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (_submitted)
            Card(
              color: AppColors.primaryContainer.withValues(alpha: 0.55),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.success),
                        const SizedBox(width: 8),
                        Text('Intercity Request Posted!', style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('$_fromCity → $_toCity • $_seats seat(s)'),
                    Text('Departure: ${df.format(_departure)}'),
                    Text(
                      'Your offer: ${AppFormatters.pkr(proposed)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _submitted = false),
                      child: const Text('Book Another Trip'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _fromCity,
                      decoration: const InputDecoration(
                        labelText: 'From City',
                        prefixIcon: Icon(Icons.trip_origin_rounded, color: AppColors.primary),
                      ),
                      items: _cities
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null && v != _toCity) {
                          setState(() {
                            _fromCity = v;
                            _offerAdjust = 0;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _toCity,
                      decoration: const InputDecoration(
                        labelText: 'To City',
                        prefixIcon: Icon(Icons.location_on_rounded, color: AppColors.error),
                      ),
                      items: _cities
                          .where((c) => c != _fromCity)
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _toCity = v;
                            _offerAdjust = 0;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                title: const Text('Departure Date & Time'),
                subtitle: Text(df.format(_departure)),
                trailing: const Icon(Icons.edit_rounded, size: 18),
                onTap: _pickDateTime,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.event_seat_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Seats needed', style: TextStyle(fontWeight: FontWeight.w600))),
                    IconButton(
                      onPressed: _seats > 1 ? () => setState(() => _seats--) : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text('$_seats', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    IconButton(
                      onPressed: _seats < 6 ? () => setState(() => _seats++) : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    Text(
                      'Est. ${_estDistanceKm.round()} km • Suggested ${AppFormatters.pkr(_suggestedFare)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton.filled(
                          onPressed: () => setState(() => _offerAdjust -= 100),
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
                          onPressed: () => setState(() => _offerAdjust += 100),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FairGoButton(
              label: 'Request Intercity • ${AppFormatters.pkr(proposed)}',
              icon: Icons.route_rounded,
              onPressed: () => setState(() => _submitted = true),
            ),
          ],
        ],
      ),
    );
  }
}
