enum Disease {
  blast,
  brownSpot,
  sheathBlight,
  bacterialLeafBlight,
  healthy,
}

class ClassificationResult {
  /// The predicted class, or null when the model is not sure enough.
  final Disease? disease;

  /// Confidence from 0.0 to 1.0.
  final double confidence;

  const ClassificationResult({
    required this.disease,
    required this.confidence,
  });

  /// True for the "Tidak pasti" case: no disease name is shown.
  bool get isUncertain => disease == null;
}

abstract class Classifier {
  /// Takes the path of a photo and returns what the model thinks it is.
  Future<ClassificationResult> classify(String imagePath);
}
