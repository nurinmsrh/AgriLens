import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../history/scan_repository.dart';
import '../scan/confidence_bar.dart';
import '../scan/result_screen.dart';
import '../treatment/treatment_repository.dart';
import '../../core/widgets/agrilens_app_bar.dart';

class _HomeData {
  final ScanRecord? latestScan;
  final List<TreatmentCase> activeCases;

  const _HomeData(this.latestScan, this.activeCases);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TreatmentRepository _treatments;
  late final ScanRepository _scans;
  late Future<_HomeData> _data;

  @override
  void initState() {
    super.initState();
    _treatments = context.read<TreatmentRepository>();
    _scans = context.read<ScanRepository>();
    _data = _load();
    _treatments.addListener(_reload);
    // Deleting a scan also removes its case, so reload on that too.
    _scans.addListener(_reload);
  }

  @override
  void dispose() {
    _treatments.removeListener(_reload);
    _scans.removeListener(_reload);
    super.dispose();
  }

  Future<_HomeData> _load() async {
    final scans = await _scans.getScans();
    final cases = await _treatments.getCases();
    return _HomeData(
      scans.isEmpty ? null : scans.first,
      cases.where((c) => c.status == 'sedangDirawat').toList(),
    );
  }

  void _reload() {
    setState(() {
      _data = _load();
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const AgriLensAppBar(),
      body: FutureBuilder<_HomeData>(
        future: _data,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final active = data?.activeCases ?? const <TreatmentCase>[];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _hero(context, scheme),
              const SizedBox(height: 24),
              _sectionHeader(
                context,
                'Terakhir diimbas',
                TextButton(
                  onPressed: () => context.go('/sejarah'),
                  child: const Text(
                    'Lihat sejarah →',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (snapshot.connectionState != ConnectionState.done)
                const Center(child: CircularProgressIndicator())
              else if (snapshot.hasError)
                _messageCard('Data tidak dapat dimuat.')
              else if (data!.latestScan == null)
                  _messageCard('Belum ada imbasan.')
                else
                  _scanCard(context, scheme, data.latestScan!),
              const SizedBox(height: 24),
              _sectionHeader(
                context,
                'Rawatan perlu tindakan',
                active.isEmpty ? null : _countBadge(active.length),
              ),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.done &&
                  !snapshot.hasError) ...[
                if (active.isEmpty)
                  _messageCard('Tiada rawatan yang perlu tindakan.')
                else
                  for (final c in active.take(3)) ...[
                    _caseCard(context, scheme, c),
                    const SizedBox(height: 8),
                  ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _offlineChip(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off, size: 16, color: scheme.onPrimaryContainer),
          const SizedBox(width: 6),
          Text(
            'Mod Luar Talian',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: scheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context, ColorScheme scheme) {
    final dark = Color.lerp(scheme.primary, Colors.black, 0.45)!;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, dark],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.eco_outlined, size: 16, color: scheme.onPrimary),
              const SizedBox(width: 6),
              Text(
                'PENJAGAAN PADI',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: scheme.onPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Selamat datang!',
            style: textTheme.titleLarge?.copyWith(
              fontSize: 32,
              color: scheme.onPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Periksa kesihatan daun padi anda, walaupun tanpa internet.',
            style: textTheme.bodyLarge?.copyWith(color: scheme.onPrimary),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => context.go('/imbas'),
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
            ),
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Imbas Daun Sekarang'),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, Widget? trailing) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontSize: 20),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _countBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orange.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count kes',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.orange.shade900,
        ),
      ),
    );
  }

  Widget _messageCard(String message) {
    return Card(
      elevation: 0,
      shape: _cardShape(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message),
      ),
    );
  }

  RoundedRectangleBorder _cardShape() {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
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

  Widget _scanCard(BuildContext context, ColorScheme scheme, ScanRecord scan) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: _cardShape(),
      child: InkWell(
        onTap: () => context.go('/sejarah/scan', extra: scan.id),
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
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Widget _caseCard(BuildContext context, ColorScheme scheme, TreatmentCase c) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: _cardShape(),
      child: InkWell(
        onTap: () => context.go('/rawatan/case', extra: c.id),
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
                    _statusChip(c.status),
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

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orange.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 16,
            color: Colors.orange.shade900,
          ),
          const SizedBox(width: 4),
          Text(
            statusLabel(status),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.orange.shade900,
            ),
          ),
        ],
      ),
    );
  }
}