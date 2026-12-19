import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../history/scan_repository.dart';
import '../scan/result_screen.dart';
import 'treatment_repository.dart';
import 'package:go_router/go_router.dart';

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

  Color _statusColor(String status) {
    switch (status) {
      case 'pulih':
        return Colors.green;
      case 'tidakPulih':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rawatan')),
      body: FutureBuilder<List<TreatmentCase>>(
        future: _cases,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final cases = snapshot.data ?? [];
          if (cases.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada rawatan. Mulakan rawatan dari skrin keputusan imbasan.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: cases.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final c = cases[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(8),
                  onTap: () => context.push('/rawatan/case', extra: c.id),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(c.imagePath),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(diseaseName(c.disease)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusLabel(c.status),
                        style: TextStyle(
                          color: _statusColor(c.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text('${c.doneSteps} / ${c.totalSteps} langkah'),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
