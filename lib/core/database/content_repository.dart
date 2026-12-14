import 'package:sqflite/sqflite.dart';

import '../classifier/classifier.dart';
import 'app_database.dart';

class DiseaseContent {
  final String description;
  final String symptoms;
  final String whatToDo;
  final String prevention;
  final int version;

  const DiseaseContent({
    required this.description,
    required this.symptoms,
    required this.whatToDo,
    required this.prevention,
    required this.version,
  });
}

class ContentRepository {
  final AppDatabase _appDatabase;

  ContentRepository(this._appDatabase);

  Future<DiseaseContent?> getContent(Disease disease) async {
    final db = await _appDatabase.database;
    await _seedIfEmpty(db);

    final rows = await db.query(
      'content',
      where: 'disease = ?',
      whereArgs: [disease.name],
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    return DiseaseContent(
      description: row['description'] as String,
      symptoms: row['symptoms'] as String,
      whatToDo: row['what_to_do'] as String,
      prevention: row['prevention'] as String,
      version: row['version'] as int,
    );
  }

  Future<void> _seedIfEmpty(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM content'),
    );
    if (count != 0) return;

    for (final entry in _initialContent.entries) {
      await db.insert('content', {
        'disease': entry.key,
        'description': entry.value[0],
        'symptoms': entry.value[1],
        'what_to_do': entry.value[2],
        'prevention': entry.value[3],
        'version': 1,
      });
    }
  }
}

// Placeholder wording. To be reviewed by the agricultural officer.
// Order: description, symptoms, what to do, prevention.
const Map<String, List<String>> _initialContent = {
  'blast': [
    'Karah daun ialah penyakit padi yang disebabkan oleh kulat. Ia boleh menyerang daun, batang dan tangkai bunga padi, dan lebih cepat merebak dalam cuaca lembap.',
    '• Bintik berbentuk berlian atau gelendong pada daun\n• Bahagian tengah bintik kelabu atau putih, tepinya perang\n• Bintik boleh bercantum dan menyebabkan daun kering',
    '• Hubungi pegawai pertanian untuk pengesahan dan nasihat rawatan\n• Elakkan baja nitrogen berlebihan\n• Buang bahagian tanaman yang teruk dijangkiti dan jauhkan daripada petak',
    '• Gunakan benih yang bersih dan varieti yang tahan penyakit\n• Baja secara seimbang\n• Jaga paras air sawah dan elakkan tanaman terlalu rapat',
  ],
  'brownSpot': [
    'Bintik perang ialah penyakit kulat pada daun padi. Ia sering berlaku pada tanah yang kurang subur atau tanaman yang kekurangan zat makanan.',
    '• Bintik perang berbentuk bujur pada daun\n• Bintik mungkin dikelilingi lingkaran kuning\n• Daun yang teruk menjadi kering',
    '• Hubungi pegawai pertanian untuk pengesahan dan nasihat rawatan\n• Baja tanaman secara seimbang\n• Buang bahagian tanaman yang teruk dijangkiti',
    '• Gunakan benih yang bersih\n• Pastikan tanah dibaja secara seimbang\n• Jaga paras air sawah dengan baik',
  ],
  'sheathBlight': [
    'Hawar sarung daun ialah penyakit kulat yang menyerang sarung daun berhampiran paras air, dan boleh merebak ke bahagian atas tanaman.',
    '• Bintik bujur atau tidak sekata, kelabu kehijauan, pada sarung daun\n• Bintik bermula berhampiran paras air\n• Boleh merebak ke atas hingga ke daun',
    '• Hubungi pegawai pertanian untuk pengesahan dan nasihat rawatan\n• Elakkan baja nitrogen berlebihan\n• Kurangkan kelembapan dan kesesakan tanaman jika boleh',
    '• Gunakan jarak tanaman yang sesuai\n• Baja secara seimbang\n• Pastikan sawah bersih daripada rumpai dan sisa tanaman',
  ],
  'bacterialLeafBlight': [
    'Hawar daun bakteria disebabkan oleh bakteria dan merebak melalui air, terutama selepas hujan lebat atau banjir.',
    '• Jalur basah berwarna kuning hingga putih bermula dari hujung atau tepi daun\n• Jalur memanjang dan daun menjadi kering\n• Daun kelihatan layu',
    '• Hubungi pegawai pertanian untuk pengesahan dan nasihat rawatan\n• Elakkan baja nitrogen berlebihan\n• Elakkan air mengalir dari petak yang dijangkiti ke petak lain',
    '• Gunakan benih yang bersih dan varieti yang tahan penyakit\n• Bersihkan peralatan selepas digunakan\n• Kawal air sawah dengan baik',
  ],
};
