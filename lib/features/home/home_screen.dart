import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../history/scan_repository.dart';
import '../treatment/treatment_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TreatmentRepository _treatments;
  late final ScanRepository _scans;
  late Future<int> _activeCount;

  @override
  void initState() {
    super.initState();
    _treatments = context.read<TreatmentRepository>();
    _scans = context.read<ScanRepository>();
    _activeCount = _loadActiveCount();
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

  Future<int> _loadActiveCount() async {
    final cases = await _treatments.getCases();
    return cases.where((c) => c.status == 'sedangDirawat').length;
  }

  void _reload() {
    setState(() {
      _activeCount = _loadActiveCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AgriLens')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Selamat datang',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('Imbas daun padi untuk semak penyakit tanaman anda.'),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context.go('/imbas'),
            icon: const Icon(Icons.photo_camera),
            label: const Text('Imbas Daun'),
          ),
          const SizedBox(height: 24),
          FutureBuilder<int>(
            future: _activeCount,
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text('Rawatan sedang dijalankan'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/rawatan'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
