import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/colors/app_colors.dart';

/// "How focused were you?" plus a one-line takeaway.
class ReflectionDialog extends StatefulWidget {
  const ReflectionDialog({super.key});
  @override
  State<ReflectionDialog> createState() => _ReflectionDialogState();
}

class _ReflectionDialogState extends State<ReflectionDialog> {
  int? _rating;
  final _line = TextEditingController();

  static const _labels = {1: 'Distracted', 2: 'Scattered', 3: 'Okay', 4: 'Focused', 5: 'Deep focus'};

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Session reflection'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('How focused were you?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i – ${_labels[i]}',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _rating = i);
                },
                icon: AnimatedScale(
                  scale: _rating == i ? 1.25 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(_rating != null && i <= _rating! ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 34, color: _rating != null && i <= _rating! ? Palette.warning : Palette.muted),
                ),
              ),
          ]),
          Center(child: Text(_rating == null ? 'Tap a star' : _labels[_rating]!, style: const TextStyle(color: Palette.muted))),
          const SizedBox(height: 16),
          TextField(
            controller: _line,
            maxLength: 140,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'One thing you learned'),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep focusing')),
        FilledButton(onPressed: () => Navigator.pop(context, (rating: _rating, line: _line.text.trim())), child: const Text('Save session')),
      ],
    );
  }
}
