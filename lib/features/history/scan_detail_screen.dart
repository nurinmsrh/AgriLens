import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/classifier/classifier.dart';
import '../../core/database/content_repository.dart';
import '../scan/confidence_bar.dart';
import '../scan/guidance_section.dart';
import '../scan/result_screen.dart';
import '../treatment/treatment_repository.dart';
import 'scan_repository.dart';

class _DetailData {
  final ScanRecord scan;
  final int? caseId;

  const _DetailData(this.scan, this.caseId);
}

class ScanDetailScreen extends StatefulWidget {
  final int scanId;

  const ScanDetailScreen({super.key, required this.scanId});

  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen> {
  late final ScanRepository _scans;
  late final TreatmentRepository _treatments;
  late final ContentRepository _content;
  late Future<_DetailData?> _data;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _scans = context.read<ScanRepository>();
    _treatments = context.read<TreatmentRepository>();
    _content = context.read<ContentRepository>();
    _data = _load();
    _treatments.addListener(_reload);
  }

  @override
  void dispose() {
    _treatments.removeListener(_reload);
    super.dispose();
  }

  Future<_DetailData?> _load() async {
    final scan = await _scans.getScan(widget.scanId);
    if (scan == null) return null;
    final caseId = await _treatments.getCaseIdForScan(widget.scanId);
    return _DetailData(scan, caseId);
  }

  void _reload() {
    setState(() {
      _data = _load();
    });
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> _startTreatment(ScanRecord scan) async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final content = await _content.getContent(scan.disease);
      if (content == null) throw Exception('No content for this disease');

      // Each bullet in "Apa perlu dibuat" becomes one tick-off step.
      final steps = content.whatToDo
          .split('\n')
          .map((line) => line.replaceFirst('• ', '').trim())
          .where((line) => line.isNotEmpty)
          .toList();

      final caseId =
      await _treatments.startCase(scanId: scan.id, steps: steps);
      if (!mounted) return;
      context.go('/rawatan/case', extra: caseId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rawatan tidak dapat dimulakan. Sila cuba lagi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Butiran Imbasan')),
      body: FutureBuilder<_DetailData?>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (snapshot.hasError || data == null) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Rekod ini tidak dapat dibuka.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go('/sejarah'),
                  child: const Text('Kembali ke Sejarah'),
                ),
              ],
            );
          }

          final scan = data.scan;
          final caseId = data.caseId;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(scan.imagePath),
                  height: 260,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                diseaseName(scan.disease),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text('Tarikh: ${_formatDate(scan.createdAt)}'),
              const SizedBox(height: 16),
              ConfidenceBar(confidence: scan.confidence),
              const SizedBox(height: 24),
              GuidanceSection(disease: scan.disease),
              const SizedBox(height: 8),
              // A healthy leaf has nothing to treat, so no button.
              if (scan.disease != Disease.healthy)
                if (caseId == null)
                  ElevatedButton(
                    onPressed: _starting ? null : () => _startTreatment(scan),
                    child: const Text('Mula Rawatan'),
                  )
                else
                  ElevatedButton(
                    onPressed: () =>
                        context.go('/rawatan/case', extra: caseId),
                    child: const Text('Lihat Rawatan'),
                  ),
            ],
          );
        },
      ),
    );
  }
}
