import 'package:sqflite/sqflite.dart';

import '../classifier/classifier.dart';
import 'app_database.dart';

// Raise this number whenever the text below changes.
const int _contentVersion = 2;

class DiseaseContent {
  final String description;
  final String symptoms;
  final String whatToDo;
  final String prevention;
  final List<String> steps;
  final int version;

  const DiseaseContent({
    required this.description,
    required this.symptoms,
    required this.whatToDo,
    required this.prevention,
    required this.steps,
    required this.version,
  });
}

class ContentRepository {
  final AppDatabase _appDatabase;
  bool _seeded = false;

  ContentRepository(this._appDatabase);

  Future<DiseaseContent?> getContent(Disease disease) async {
    final db = await _appDatabase.database;
    await _seedOrUpgrade(db);

    final rows = await db.query(
      'content',
      where: 'disease = ?',
      whereArgs: [disease.name],
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final stepsText = row['steps'] as String;
    return DiseaseContent(
      description: row['description'] as String,
      symptoms: row['symptoms'] as String,
      whatToDo: row['what_to_do'] as String,
      prevention: row['prevention'] as String,
      steps: stepsText
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList(),
      version: row['version'] as int,
    );
  }

  // Adds the text the first time, and replaces it when the version is old.
  Future<void> _seedOrUpgrade(Database db) async {
    if (_seeded) return;

    for (final entry in _initialContent.entries) {
      final existing = await db.query(
        'content',
        columns: ['version'],
        where: 'disease = ?',
        whereArgs: [entry.key],
      );
      final values = {
        'disease': entry.key,
        'description': entry.value[0],
        'symptoms': entry.value[1],
        'what_to_do': entry.value[2],
        'prevention': entry.value[3],
        'steps': entry.value[4],
        'version': _contentVersion,
      };
      if (existing.isEmpty) {
        await db.insert('content', values);
      } else if ((existing.first['version'] as int) < _contentVersion) {
        await db.update(
          'content',
          values,
          where: 'disease = ?',
          whereArgs: [entry.key],
        );
      }
    }
    _seeded = true;
  }
}

// Placeholder wording in simple language. To be reviewed by the
// agricultural officer. No product names or doses.
// Order: description, symptoms, what to do, prevention, steps ("Saya telah...").
const Map<String, List<String>> _initialContent = {
  'blast': [
    'Penyakit ini datang dari kulat. Ia menyerang daun padi, dan lebih cepat merebak bila cuaca lembap dan basah.',
    '• Ada tompok pada daun, bentuknya macam belah ketupat\n• Tengah tompok warna kelabu atau putih, tepinya perang\n• Kalau teruk, daun jadi kering dan mati',
    '• Jumpa pegawai pertanian untuk pastikan penyakit ini dan minta nasihat rawatan\n• Jangan baja terlalu banyak\n• Buang daun yang teruk dijangkiti, dan jauhkan dari sawah',
    '• Guna benih padi yang bersih dan jenis yang tahan penyakit\n• Baja secukupnya, jangan terlalu banyak\n• Jangan tanam terlalu rapat',
    'Saya telah berjumpa pegawai pertanian untuk nasihat rawatan\nSaya telah mengurangkan baja yang saya beri\nSaya telah membuang daun yang teruk dijangkiti',
  ],
  'brownSpot': [
    'Penyakit ini datang dari kulat. Ia selalu berlaku bila tanah kurang subur atau padi kurang makanan.',
    '• Tompok perang kecil berbentuk bujur pada daun\n• Kadang-kadang ada lingkaran kuning di sekeliling tompok\n• Kalau teruk, daun jadi kering',
    '• Jumpa pegawai pertanian untuk pastikan penyakit ini dan minta nasihat rawatan\n• Beri baja secukupnya supaya padi cukup makanan\n• Buang daun yang teruk dijangkiti',
    '• Guna benih padi yang bersih\n• Pastikan tanah dibaja secukupnya\n• Jaga paras air sawah dengan baik',
    'Saya telah berjumpa pegawai pertanian untuk nasihat rawatan\nSaya telah memberi baja secukupnya\nSaya telah membuang daun yang teruk dijangkiti',
  ],
  'Tungro (not confirmed yet)': [
    'Penyakit ini datang dari kulat. Ia menyerang bahagian bawah pokok padi yang dekat dengan air, kemudian naik ke atas.',
    '• Tompok bujur warna kelabu kehijauan pada bahagian bawah pokok, dekat dengan air\n• Tompok boleh naik ke atas hingga ke daun',
    '• Jumpa pegawai pertanian untuk pastikan penyakit ini dan minta nasihat rawatan\n• Jangan baja terlalu banyak\n• Kurangkan kelembapan dan jangan tanam terlalu rapat, jika boleh',
    '• Tanam dengan jarak yang sesuai\n• Baja secukupnya, jangan terlalu banyak\n• Bersihkan sawah daripada rumpai dan sisa tanaman',
    'Saya telah berjumpa pegawai pertanian untuk nasihat rawatan\nSaya telah mengurangkan baja yang saya beri\nSaya telah membersihkan rumpai dan sisa tanaman di sawah',
  ],
  'bacterialLeafBlight': [
    'Penyakit ini datang dari kuman (bakteria). Ia merebak melalui air, terutama selepas hujan lebat atau banjir.',
    '• Jalur basah warna kuning atau putih, mula dari hujung atau tepi daun\n• Jalur memanjang dan daun jadi kering\n• Daun nampak layu',
    '• Jumpa pegawai pertanian untuk pastikan penyakit ini dan minta nasihat rawatan\n• Jangan baja terlalu banyak\n• Jangan biarkan air dari sawah yang berpenyakit mengalir ke sawah lain',
    '• Guna benih padi yang bersih dan jenis yang tahan penyakit\n• Cuci alat selepas digunakan\n• Jaga air sawah dengan baik',
    'Saya telah berjumpa pegawai pertanian untuk nasihat rawatan\nSaya telah mengurangkan baja yang saya beri\nSaya telah menghalang air dari sawah yang berpenyakit mengalir ke sawah lain',
  ],
};