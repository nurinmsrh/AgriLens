import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;

    final dir = await getDatabasesPath();
    final path = p.join(dir, 'agrilens.db');

    final db = await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE scans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            image_path TEXT NOT NULL,
            disease TEXT NOT NULL,
            confidence REAL NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE treatment_cases (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            scan_id INTEGER NOT NULL,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (scan_id) REFERENCES scans (id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE treatment_steps (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            case_id INTEGER NOT NULL,
            description TEXT NOT NULL,
            is_done INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (case_id) REFERENCES treatment_cases (id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE content (
            disease TEXT PRIMARY KEY,
            description TEXT NOT NULL,
            symptoms TEXT NOT NULL,
            what_to_do TEXT NOT NULL,
            prevention TEXT NOT NULL,
            steps TEXT NOT NULL DEFAULT '',
            version INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE content ADD COLUMN steps TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );

    _db = db;
    return db;
  }
}