import 'package:flutter/material.dart';

class MinuteStepper extends StatelessWidget {
  const MinuteStepper({super.key, required this.label, required this.value, required this.min, required this.max, required this.step, required this.onChanged});
  final String label;
  final int value, min, max, step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(label.toUpperCase(), style: const TextStyle(color: Colors.white54, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w700)),
      Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Less', onPressed: value <= min ? null : () => onChanged((value - step).clamp(min, max)), icon: const Icon(Icons.remove_circle_outline)),
        ConstrainedBox(constraints: const BoxConstraints(minWidth: 52), child: Text('$value min', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white))),
        IconButton(tooltip: 'More', onPressed: value >= max ? null : () => onChanged((value + step).clamp(min, max)), icon: const Icon(Icons.add_circle_outline)),
      ]),
    ]);
  }
}
