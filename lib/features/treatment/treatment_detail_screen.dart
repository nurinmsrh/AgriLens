import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../scan/result_screen.dart';
import 'treatment_repository.dart';

class _DetailData {
  final TreatmentCase treatmentCase;
  final List<TreatmentStep> steps;

  const _DetailData(this.treatmentCase, this.steps);
}

class TreatmentDetailScreen extends StatefulWidget {
  final int caseId;

  const TreatmentDetailScreen({super.key, required this.caseId});

  @override
  State<TreatmentDetailScreen> createState() => _TreatmentDetailScreenState();
}

class _TreatmentDetailScreenState extends State<TreatmentDetailScreen> {
  late final TreatmentRepository _repository;
  late Future<_DetailData?> _data;

  static const _statuses = ['sedangDirawat', 'pulih', 'tidakPulih'];

  @override
  void initState() {
    super.initState();
    _repository = context.read<TreatmentRepository>();
    _data = _load();
    _repository.addListener(_reload);
  }

  @override
  void dispose() {
    _repository.removeListener(_reload);
    super.dispose();
  }

  Future<_DetailData?> _load() async {
    final cases = await _repository.getCases();
    final matches = cases.where((c) => c.id == widget.caseId);
    if (matches.isEmpty) return null;
    final steps = await _repository.getSteps(widget.caseId);
    return _DetailData(matches.first, steps);
  }

  void _reload() {
    setState(() {
      _data = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Butiran Rawatan')),
      body: FutureBuilder<_DetailData?>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: Text('Rawatan tidak dijumpai.'));
          }
          final c = data.treatmentCase;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(c.imagePath),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                diseaseName(c.disease),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              const Text(
                'Status',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in _statuses)
                    ChoiceChip(
                      label: Text(statusLabel(status)),
                      selected: c.status == status,
                      onSelected: (_) =>
                          _repository.setStatus(c.id, status),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Langkah Rawatan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              for (final step in data.steps)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: step.isDone,
                  title: Text(step.description),
                  onChanged: (value) =>
                      _repository.setStepDone(step.id, value ?? false),
                ),
            ],
          );
        },
      ),
    );
  }
}
