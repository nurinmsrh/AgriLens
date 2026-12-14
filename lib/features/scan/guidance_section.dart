import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/classifier/classifier.dart';
import '../../core/database/content_repository.dart';

class GuidanceSection extends StatelessWidget {
  final Disease disease;

  const GuidanceSection({super.key, required this.disease});

  @override
  Widget build(BuildContext context) {
    // A healthy leaf has no treatment guidance.
    if (disease == Disease.healthy) {
      return const Text(
        'Daun ini kelihatan sihat. Teruskan pemantauan tanaman secara berkala.',
      );
    }

    return FutureBuilder<DiseaseContent?>(
      future: context.read<ContentRepository>().getContent(disease),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final content = snapshot.data;
        if (content == null) {
          return const Text('Panduan tidak tersedia.');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section(context, 'Apa itu penyakit ini', content.description),
            _section(context, 'Tanda-tanda', content.symptoms),
            _section(context, 'Apa perlu dibuat', content.whatToDo),
            _section(context, 'Cara pencegahan', content.prevention),
          ],
        );
      },
    );
  }

  Widget _section(BuildContext context, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(body),
        ],
      ),
    );
  }
}
