import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/classifier/classifier.dart';
import '../../core/database/content_repository.dart';
import '../history/scan_repository.dart';
import '../treatment/treatment_repository.dart';
import 'guidance_section.dart';

// Placeholder Bahasa Melayu names. To be confirmed with the agricultural officer.
String diseaseName(Disease disease) {
  switch (disease) {
    case Disease.blast:
      return 'Karah Daun (Blast)';
    case Disease.brownSpot:
      return 'Bintik Perang';
    case Disease.sheathBlight:
      return 'Hawar Sarung Daun';
    case Disease.bacterialLeafBlight:
      return 'Hawar Daun Bakteria';
    case Disease.healthy:
      return 'Daun Sihat';
  }
}

class ResultScreen extends StatefulWidget {
  final String imagePath;

  const ResultScreen({super.key, required this.imagePath});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final Future<ClassificationResult> _future;
  int? _scanId;
  bool _caseStarted = false;

  @override
  void initState() {
    super.initState();
    _future = _classifyAndSave();
  }

  Future<ClassificationResult> _classifyAndSave() async {
    final classifier = context.read<Classifier>();
    final repository = context.read<ScanRepository>();

    final result = await classifier.classify(widget.imagePath);

    // "Tidak pasti" results are never saved.
    if (!result.isUncertain) {
      _scanId = await repository.saveScan(
        tempImagePath: widget.imagePath,
        disease: result.disease!,
        confidence: result.confidence,
      );
    }
    return result;
  }

  Future<void> _startTreatment(Disease disease) async {
    final scanId = _scanId;
    if (scanId == null || _caseStarted) return;

    final contentRepository = context.read<ContentRepository>();
    final treatmentRepository = context.read<TreatmentRepository>();

    final content = await contentRepository.getContent(disease);
    if (content == null) return;

    // Each bullet in "Apa perlu dibuat" becomes one tick-off step.
    final steps = content.whatToDo
        .split('\n')
        .map((line) => line.replaceFirst('• ', '').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    await treatmentRepository.startCase(scanId: scanId, steps: steps);

    if (!mounted) return;
    setState(() => _caseStarted = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Rawatan dimulakan. Lihat di tab Rawatan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keputusan')),
      body: FutureBuilder<ClassificationResult>(
        future: _future,
        builder: (context, snapshot) {
          final photo = ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(widget.imagePath),
              height: 260,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          );

          if (snapshot.connectionState != ConnectionState.done) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                photo,
                const SizedBox(height: 32),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 16),
                const Center(child: Text('Sedang menganalisis...')),
              ],
            );
          }

          final result = snapshot.data!;

          if (result.isUncertain) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                photo,
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tidak pasti',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text('Cuba ambil gambar sekali lagi:'),
                      SizedBox(height: 8),
                      Text('• Pastikan daun jelas dan tidak kabur'),
                      Text('• Gunakan cahaya yang cukup'),
                      Text('• Letakkan satu daun di dalam bingkai'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go('/imbas'),
                  child: const Text('Ambil Semula'),
                ),
              ],
            );
          }

          final disease = result.disease!;
          final percent = (result.confidence * 100).toStringAsFixed(0);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              photo,
              const SizedBox(height: 24),
              Text(
                diseaseName(disease),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text('Keyakinan: $percent%'),
              const SizedBox(height: 24),
              GuidanceSection(disease: disease),
              const SizedBox(height: 8),
              // A healthy leaf has nothing to treat, so no tracking button.
              if (disease != Disease.healthy) ...[
                ElevatedButton(
                  onPressed:
                  _caseStarted ? null : () => _startTreatment(disease),
                  child: Text(
                    _caseStarted ? 'Rawatan Dimulakan' : 'Mula Rawatan',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton(
                onPressed: () => context.go('/imbas'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  textStyle: const TextStyle(fontSize: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Imbas Lagi'),
              ),
            ],
          );
        },
      ),
    );
  }
}