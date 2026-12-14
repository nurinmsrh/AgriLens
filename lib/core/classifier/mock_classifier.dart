import 'dart:math';

import 'classifier.dart';

class MockClassifier implements Classifier {
  final Random _random = Random();

  @override
  Future<ClassificationResult> classify(String imagePath) async {
    // Pretend the model is thinking for a moment.
    await Future.delayed(const Duration(seconds: 1));

    // About 1 in 5 scans comes back as "Tidak pasti".
    if (_random.nextInt(5) == 0) {
      return ClassificationResult(
        disease: null,
        confidence: 0.3 + _random.nextDouble() * 0.2,
      );
    }

    final diseases = Disease.values;
    final disease = diseases[_random.nextInt(diseases.length)];
    final confidence = 0.7 + _random.nextDouble() * 0.28;

    return ClassificationResult(disease: disease, confidence: confidence);
  }
}
