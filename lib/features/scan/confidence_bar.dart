import 'package:flutter/material.dart';

enum ConfidenceLevel { high, medium, low }

// Placeholder thresholds. To be adjusted when the real model's
// "Tidak pasti" threshold is known.
ConfidenceLevel confidenceLevel(double confidence) {
  if (confidence >= 0.85) return ConfidenceLevel.high;
  if (confidence >= 0.70) return ConfidenceLevel.medium;
  return ConfidenceLevel.low;
}

String confidenceText(double confidence) {
  switch (confidenceLevel(confidence)) {
    case ConfidenceLevel.high:
      return 'Aplikasi sangat pasti';
    case ConfidenceLevel.medium:
      return 'Aplikasi agak pasti';
    case ConfidenceLevel.low:
      return 'Aplikasi kurang pasti';
  }
}

// Short version for lists, e.g. "Aplikasi agak pasti (88/100)".
String confidenceShort(double confidence) {
  final score = (confidence * 100).round();
  return '${confidenceText(confidence)} ($score/100)';
}

class ConfidenceBar extends StatelessWidget {
  final double confidence;

  const ConfidenceBar({super.key, required this.confidence});

  @override
  Widget build(BuildContext context) {
    final level = confidenceLevel(confidence);
    final score = (confidence * 100).round();
    final filled = level == ConfidenceLevel.high
        ? 3
        : level == ConfidenceLevel.medium
        ? 2
        : 1;
    final color = level == ConfidenceLevel.high
        ? Colors.green.shade700
        : level == ConfidenceLevel.medium
        ? Colors.amber.shade700
        : Colors.orange.shade700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Container(
                  height: 10,
                  margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i < filled ? color : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          confidenceText(confidence),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text('Aplikasi beri markah $score daripada 100 untuk jawapan ini.'),
        const SizedBox(height: 4),
        Text(
          'Makin tinggi markah, makin yakin aplikasi. Ini hanya anggaran, '
              'bukan jaminan. Sila tanya pegawai pertanian untuk pengesahan.',
          style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}