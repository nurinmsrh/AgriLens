import 'package:flutter/foundation.dart';

import '../../core/classifier/classifier.dart';
import '../../core/database/app_database.dart';

class TreatmentCase {
  final int id;
  final int scanId;
  final Disease disease;
  final String imagePath;
  final String status;
  final DateTime createdAt;
  final int totalSteps;
  final int doneSteps;

  const TreatmentCase({
    required this.id,
    required this.scanId,
    required this.disease,
    required this.imagePath,
    required this.status,
    required this.createdAt,
    required this.totalSteps,
    required this.doneSteps,
  });
}

class TreatmentStep {
  final int id;
  final String description;
  final bool isDone;

  const TreatmentStep({
    required this.id,
    required this.description,
    required this.isDone,
  });
}

String statusLabel(String status) {
  switch (status) {
    case 'pulih':
      return 'Pulih';
    case 'tidakPulih':
      return 'Tidak Pulih';
    default:
      return 'Sedang Dirawat';
  }
}

class TreatmentRepository extends ChangeNotifier {
  final AppDatabase _appDatabase;

  TreatmentRepository(this._appDatabase);

  Future<int> startCase({
    required int scanId,
    required List<String> steps,
  }) async {
    final db = await _appDatabase.database;

    // One transaction: either the case and all its steps are saved, or nothing.
    final caseId = await db.transaction((txn) async {
      final id = await txn.insert('treatment_cases', {
        'scan_id': scanId,
        'status': 'sedangDirawat',
        'created_at': DateTime.now().toIso8601String(),
      });
      for (final step in steps) {
        await txn.insert('treatment_steps', {
          'case_id': id,
          'description': step,
          'is_done': 0,
        });
      }
      return id;
    });

    notifyListeners();
    return caseId;
  }

  Future<List<TreatmentCase>> getCases() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT c.id, c.scan_id, c.status, c.created_at,
             s.disease, s.image_path,
             (SELECT COUNT(*) FROM treatment_steps
                WHERE case_id = c.id) AS total_steps,
             (SELECT COUNT(*) FROM treatment_steps
                WHERE case_id = c.id AND is_done = 1) AS done_steps
      FROM treatment_cases c
      JOIN scans s ON s.id = c.scan_id
      ORDER BY c.created_at DESC
    ''');

    return rows.map((row) {
      return TreatmentCase(
        id: row['id'] as int,
        scanId: row['scan_id'] as int,
        disease: Disease.values.byName(row['disease'] as String),
        imagePath: row['image_path'] as String,
        status: row['status'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        totalSteps: row['total_steps'] as int,
        doneSteps: row['done_steps'] as int,
      );
    }).toList();
  }

  Future<List<TreatmentStep>> getSteps(int caseId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'treatment_steps',
      where: 'case_id = ?',
      whereArgs: [caseId],
      orderBy: 'id ASC',
    );
    return rows.map((row) {
      return TreatmentStep(
        id: row['id'] as int,
        description: row['description'] as String,
        isDone: (row['is_done'] as int) == 1,
      );
    }).toList();
  }

  Future<void> setStepDone(int stepId, bool done) async {
    final db = await _appDatabase.database;
    await db.update(
      'treatment_steps',
      {'is_done': done ? 1 : 0},
      where: 'id = ?',
      whereArgs: [stepId],
    );
    notifyListeners();
  }

  Future<void> setStatus(int caseId, String status) async {
    final db = await _appDatabase.database;
    await db.update(
      'treatment_cases',
      {'status': status},
      where: 'id = ?',
      whereArgs: [caseId],
    );
    notifyListeners();
  }
  Future<int?> getCaseIdForScan(int scanId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'treatment_cases',
      columns: ['id'],
      where: 'scan_id = ?',
      whereArgs: [scanId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['id'] as int;
  }
}