import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/classifier/classifier.dart';
import '../../core/database/app_database.dart';

class ScanRecord {
  final int id;
  final String imagePath;
  final Disease disease;
  final double confidence;
  final DateTime createdAt;

  const ScanRecord({
    required this.id,
    required this.imagePath,
    required this.disease,
    required this.confidence,
    required this.createdAt,
  });
}

class ScanRepository extends ChangeNotifier {
  final AppDatabase _appDatabase;

  ScanRepository(this._appDatabase);

  Future<int> saveScan({
    required String tempImagePath,
    required Disease disease,
    required double confidence,
  }) async {
    // Copy the photo into the app's own storage so it is kept permanently.
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'scans'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}${p.extension(tempImagePath)}';
    final saved = await File(tempImagePath).copy(p.join(dir.path, fileName));

    // Store only the file path in the database.
    final db = await _appDatabase.database;
    final id = await db.insert('scans', {
      'image_path': saved.path,
      'disease': disease.name,
      'confidence': confidence,
      'created_at': DateTime.now().toIso8601String(),
    });
    notifyListeners();
    return id;
  }

  Future<List<ScanRecord>> getScans() async {
    final db = await _appDatabase.database;
    final rows = await db.query('scans', orderBy: 'created_at DESC');
    return rows.map((row) {
      return ScanRecord(
        id: row['id'] as int,
        imagePath: row['image_path'] as String,
        disease: Disease.values.byName(row['disease'] as String),
        confidence: (row['confidence'] as num).toDouble(),
        createdAt: DateTime.parse(row['created_at'] as String),
      );
    }).toList();
  }

  Future<void> deleteScan(ScanRecord scan) async {
    final db = await _appDatabase.database;
    await db.delete('scans', where: 'id = ?', whereArgs: [scan.id]);

    final file = File(scan.imagePath);
    if (await file.exists()) {
      await file.delete();
    }
    notifyListeners();
  }
  Future<ScanRecord?> getScan(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'scans',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ScanRecord(
      id: row['id'] as int,
      imagePath: row['image_path'] as String,
      disease: Disease.values.byName(row['disease'] as String),
      confidence: (row['confidence'] as num).toDouble(),
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}