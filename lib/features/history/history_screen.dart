import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/classifier/classifier.dart';
import '../../core/widgets/agrilens_app_bar.dart';

import '../scan/confidence_bar.dart';
import '../scan/result_screen.dart';
import 'scan_repository.dart';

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

  // "Aplikasi agak pasti" -> "Agak pasti", so it fits on the card.
  String _confidenceWord(double confidence) {
    final word = confidenceText(confidence).replaceFirst('Aplikasi ', '');
    return word[0].toUpperCase() + word.substring(1);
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

  RoundedRectangleBorder _cardShape(double radius) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    );
  }

  Widget _totalBanner(ColorScheme scheme, int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.history, color: scheme.onPrimaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Jumlah imbasan: $total',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countTile(ColorScheme scheme, String label, int count) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(label),
        ],
      ),
    );
  }

  Widget _summaryGrid(ColorScheme scheme, List<ScanRecord> scans) {
    // Healthy leaf scans are not counted in any card.
    final diseases = Disease.values.where((d) => d != Disease.healthy).toList();
    int countOf(Disease d) => scans.where((s) => s.disease == d).length;

    final rows = <Widget>[];
    for (var i = 0; i < diseases.length; i += 2) {
      final pair = diseases.skip(i).take(2).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < 2; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(
                  child: j < pair.length
                      ? _countTile(
                    scheme,
                    diseaseName(pair[j]),
                    countOf(pair[j]),
                  )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
      if (i + 2 < diseases.length) rows.add(const SizedBox(height: 12));
    }

    return Card(
      elevation: 0,
      shape: _cardShape(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: rows),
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

  Widget _scanTile(ColorScheme scheme, ScanRecord scan) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: _cardShape(16),
      child: InkWell(
        onTap: () => context.push('/sejarah/scan', extra: scan.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _thumb(scheme, scan.imagePath),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      diseaseName(scan.disease),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(scan.createdAt),
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                _confidenceWord(scan.confidence),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 22),
                onPressed: () => _confirmDelete(scan),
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
      body: FutureBuilder<List<ScanRecord>>(
        future: _scans,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final scans = snapshot.data ?? [];
          final counted =
          scans.where((s) => s.disease != Disease.healthy).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Sejarah imbasan',
                style: textTheme.titleLarge?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 16),
              if (scans.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Belum ada imbasan.',
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                _totalBanner(scheme, counted.length),
                const SizedBox(height: 16),
                _summaryGrid(scheme, counted),
                const SizedBox(height: 16),
                for (final scan in scans) ...[
                  _scanTile(scheme, scan),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}