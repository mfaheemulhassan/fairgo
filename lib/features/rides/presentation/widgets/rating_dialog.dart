import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/wallet_promo_models.dart';

class RatingResult {
  const RatingResult({
    required this.stars,
    required this.tags,
    required this.comment,
  });

  final int stars;
  final List<String> tags;
  final String comment;
}

class RatingDialog extends StatefulWidget {
  const RatingDialog({
    required this.targetName,
    this.isRatingDriver = true,
    super.key,
  });

  final String targetName;
  final bool isRatingDriver;

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int _stars = 5;
  final Set<String> _selectedTags = {};
  final _commentCtrl = TextEditingController();

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tags =
        widget.isRatingDriver ? RatingTags.driverTags : RatingTags.passengerTags;
    return AlertDialog(
      title: Text('Rate ${widget.targetName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (i) => IconButton(
                  onPressed: () => setState(() => _stars = i + 1),
                  icon: Icon(
                    i < _stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: AppColors.accent,
                    size: 32,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: tags
                  .map(
                    (t) => FilterChip(
                      label: Text(t, style: const TextStyle(fontSize: 11)),
                      selected: _selectedTags.contains(t),
                      onSelected: (v) => setState(() {
                        if (v) {
                          _selectedTags.add(t);
                        } else {
                          _selectedTags.remove(t);
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Add an optional comment...',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Skip'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(
            RatingResult(
              stars: _stars,
              tags: _selectedTags.toList(),
              comment: _commentCtrl.text.trim(),
            ),
          ),
          style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
