import 'package:flutter/material.dart';

import '../config.dart';

class _Step {
  final String label;
  final Color color;
  final bool reached;

  const _Step(this.label, this.color, this.reached);
}

/// Garis waktu status pesanan: Menunggu, Diterima, Selesai.
/// Untuk pesanan yang dibatalkan atau kedaluwarsa, langkah terakhir
/// diganti status akhir berwarna merah atau abu-abu.
class OrderTimeline extends StatelessWidget {
  static const _flow = ['pending', 'confirmed', 'completed'];

  final String status;

  const OrderTimeline({super.key, required this.status});

  List<_Step> _steps() {
    if (status == 'cancelled' || status == 'expired') {
      return [
        _Step(statusLabel('pending'), kGreen, true),
        _Step(statusLabel(status), statusColor(status), true),
      ];
    }
    final current = _flow.indexOf(status);
    return [
      for (var i = 0; i < _flow.length; i++)
        _Step(statusLabel(_flow[i]), kGreen, i <= current),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps();
    return Semantics(
      label: 'Status pesanan: ${statusLabel(status)}',
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++)
            Expanded(child: _column(steps, i)),
        ],
      ),
    );
  }

  Widget _column(List<_Step> steps, int i) {
    final step = steps[i];
    final dotColor = step.reached ? step.color : Colors.grey.shade400;
    final leftColor = i > 0 && steps[i].reached ? steps[i].color : Colors.grey.shade300;
    final rightColor =
        i < steps.length - 1 && steps[i + 1].reached ? steps[i + 1].color : Colors.grey.shade300;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 2,
                color: i == 0 ? Colors.transparent : leftColor,
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: step.reached ? dotColor : Colors.white,
                border: Border.all(color: dotColor, width: 2),
              ),
              child: step.reached ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
            ),
            Expanded(
              child: Container(
                height: 2,
                color: i == steps.length - 1 ? Colors.transparent : rightColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          step.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: step.reached ? FontWeight.bold : FontWeight.normal,
            color: step.reached ? Colors.black87 : Colors.black45,
          ),
        ),
      ],
    );
  }
}
