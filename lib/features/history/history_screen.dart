import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/classifier/classifier.dart';
import '../scan/result_screen.dart';
import 'scan_repository.dart';
import '../scan/confidence_bar.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final ScanRepository _repository;
  late Future<List<ScanRecord>> _scans;

  @override
  void initState() {
    super.initState();
    _repository = context.read<ScanRepository>();
    _scans = _repository.getScans();
    _repository.addListener(_reload);
  }

  @override
  void dispose() {
    _repository.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    setState(() {
      _scans = _repository.getScans();
    });
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> _confirmDelete(ScanRecord scan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam imbasan?'),
        content: const Text('Imbasan ini akan dipadam secara kekal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Padam'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _repository.deleteScan(scan);
    }
  }

  Widget _summaryCard(String label, int count, double width) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(List<ScanRecord> scans) {
    // Healthy leaf scans are not counted in any card.
    final counted = scans.where((s) => s.disease != Disease.healthy).toList();
    final cardWidth = (MediaQuery.of(context).size.width - 32 - 8) / 2;

    int countOf(Disease d) => counted.where((s) => s.disease == d).length;

    return Wrap(
      spacing: 8,
      runSpacing: 0,
      children: [
        _summaryCard('Jumlah Imbasan', counted.length, cardWidth),
        _summaryCard(
            diseaseName(Disease.blast), countOf(Disease.blast), cardWidth),
        _summaryCard(diseaseName(Disease.brownSpot),
            countOf(Disease.brownSpot), cardWidth),
        _summaryCard(diseaseName(Disease.sheathBlight),
            countOf(Disease.sheathBlight), cardWidth),
        _summaryCard(diseaseName(Disease.bacterialLeafBlight),
            countOf(Disease.bacterialLeafBlight), cardWidth),
      ],
    );
  }

  Widget _scanTile(ScanRecord scan) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(8),
        onTap: () => context.push('/sejarah/scan', extra: scan.id),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(scan.imagePath),
            width: 64,
            height: 64,
            fit: BoxFit.cover,
          ),
        ),
        title: Text(diseaseName(scan.disease)),
        subtitle: Text(
          '${_formatDate(scan.createdAt)} • ${confidenceText(scan.confidence)}',
        ),        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _confirmDelete(scan),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sejarah')),
      body: FutureBuilder<List<ScanRecord>>(
        future: _scans,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final scans = snapshot.data ?? [];
          if (scans.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada imbasan.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _summary(scans),
              const SizedBox(height: 16),
              for (final scan in scans) ...[
                _scanTile(scan),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}