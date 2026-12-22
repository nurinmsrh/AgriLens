import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/agrilens_app_bar.dart';
import '../history/scan_repository.dart';
import '../scan/result_screen.dart';
import 'treatment_repository.dart';

class TreatmentScreen extends StatefulWidget {
  const TreatmentScreen({super.key});

  @override
  State<TreatmentScreen> createState() => _TreatmentScreenState();
}

class _TreatmentScreenState extends State<TreatmentScreen> {
  late final TreatmentRepository _treatments;
  late final ScanRepository _scans;
  late Future<List<TreatmentCase>> _cases;

  @override
  void initState() {
    super.initState();
    _treatments = context.read<TreatmentRepository>();
    _scans = context.read<ScanRepository>();
    _cases = _treatments.getCases();
    _treatments.addListener(_reload);
    // Deleting a scan also deletes its case, so reload on that too.
    _scans.addListener(_reload);
  }

  @override
  void dispose() {
    _treatments.removeListener(_reload);
    _scans.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    setState(() {
      _cases = _treatments.getCases();
    });
  }

  String _formatDate(DateTime d) {
    const months = [
      'Januari',
      'Februari',
      'Mac',
      'April',
      'Mei',
      'Jun',
      'Julai',
      'Ogos',
      'September',
      'Oktober',
      'November',
      'Disember',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Widget _statusChip(ColorScheme scheme, String status) {
    final Color background;
    final Color foreground;
    final IconData icon;

    switch (status) {
      case 'pulih':
        background = scheme.primaryContainer;
        foreground = scheme.onPrimaryContainer;
        icon = Icons.eco_outlined;
        break;
      case 'tidakPulih':
        background = Colors.red.shade100;
        foreground = Colors.red.shade900;
        icon = Icons.warning_amber_rounded;
        break;
      default:
        background = Colors.orange.shade100;
        foreground = Colors.orange.shade900;
        icon = Icons.warning_amber_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 4),
          Text(
            statusLabel(status),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb(ColorScheme scheme, String path) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(path),
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 64,
          height: 64,
          color: scheme.surfaceContainerHighest,
          child: const Icon(Icons.image_not_supported_outlined),
        ),
      ),
    );
  }

  Widget _caseCard(ColorScheme scheme, TreatmentCase c) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => context.push('/rawatan/case', extra: c.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _thumb(scheme, c.imagePath),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      diseaseName(c.disease),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(c.createdAt),
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _statusChip(scheme, c.status),
                        Text(
                          '${c.doneSteps} daripada ${c.totalSteps} langkah siap',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const AgriLensAppBar(),
      body: FutureBuilder<List<TreatmentCase>>(
        future: _cases,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final cases = snapshot.data ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Rawatan',
                style: textTheme.titleLarge?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 16),
              if (cases.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Belum ada rawatan. Mulakan rawatan dari skrin keputusan imbasan.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                for (final c in cases) ...[
                  _caseCard(scheme, c),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}