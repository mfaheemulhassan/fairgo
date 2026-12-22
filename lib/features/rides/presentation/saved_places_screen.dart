import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/safety_and_places_models.dart';

class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({super.key});

  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  static const _uuid = Uuid();
  final List<SavedPlaceModel> _places = [
    const SavedPlaceModel(
      id: 'home',
      userId: 'demo',
      label: 'Home',
      address: 'Model Town, Lahore',
      lat: 31.4838,
      lng: 74.3168,
    ),
    const SavedPlaceModel(
      id: 'work',
      userId: 'demo',
      label: 'Work / University',
      address: 'FAST NUCES, Faisal Town, Lahore',
      lat: 31.4815,
      lng: 74.3030,
    ),
  ];

  Future<void> _addPlace() async {
    final labelCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Saved Place'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(labelText: 'Label (e.g. Gym)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: addrCtrl,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && labelCtrl.text.trim().isNotEmpty) {
      setState(() {
        _places.add(
          SavedPlaceModel(
            id: _uuid.v4(),
            userId: 'demo',
            label: labelCtrl.text.trim(),
            address: addrCtrl.text.trim().isEmpty
                ? 'Islamabad, Pakistan'
                : addrCtrl.text.trim(),
            lat: 33.6844,
            lng: 73.0479,
          ),
        );
      });
    }
    labelCtrl.dispose();
    addrCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Places')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPlace,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Add'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _places.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final p = _places[i];
          final icon = p.label.toLowerCase().contains('home')
              ? Icons.home_rounded
              : p.label.toLowerCase().contains('work')
                  ? Icons.work_rounded
                  : Icons.place_rounded;
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primaryContainer,
                child: Icon(icon, color: AppColors.primary),
              ),
              title: Text(p.label),
              subtitle: Text(p.address),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                onPressed: () => setState(() => _places.removeAt(i)),
              ),
            ),
          );
        },
      ),
    );
  }
}
