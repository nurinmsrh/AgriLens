import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'classifier.dart';

class TfliteClassifier implements Classifier {
  static const _modelPath = 'assets/models/agrilens_resnet50_fp16.tflite';
  static const _size = 224;
  static const _threshold = 0.70; // placeholder, tune with test images

  // Must match the order in labels.txt
  static const _classes = [
    Disease.bacterialLeafBlight,
    Disease.blast,
    Disease.brownSpot,
    Disease.healthy, // "normal" in labels.txt
    Disease.tungro,
  ];

  Interpreter? _interpreter;
  IsolateInterpreter? _runner;

  Future<void> _load() async {
    if (_runner != null) return;
    _interpreter = await Interpreter.fromAsset(_modelPath);
    _runner = await IsolateInterpreter.create(address: _interpreter!.address);
  }

  @override
  Future<ClassificationResult> classify(String imagePath) async {
    await _load();

    // Prepare the photo off the main thread
    final input = await Isolate.run(() => _preprocess(imagePath));
    final output = [List<double>.filled(_classes.length, 0)];

    await _runner!.run(input, output);

    final scores = output.first;
    var best = 0;
    for (var i = 1; i < scores.length; i++) {
      if (scores[i] > scores[best]) best = i;
    }

    return ClassificationResult(
      disease: scores[best] >= _threshold ? _classes[best] : null,
      confidence: scores[best],
    );
  }

  static Uint8List _preprocess(String path) {
    final decoded = img.decodeImage(File(path).readAsBytesSync());
    if (decoded == null) throw Exception('Cannot read photo');

    // Fix rotation, then stretch to 224x224 (same as training)
    final resized = img.copyResize(
      img.bakeOrientation(decoded),
      width: _size,
      height: _size,
      interpolation: img.Interpolation.linear,
    ).convert(format: img.Format.uint8, numChannels: 3);

    // RGB, 0-255, no dividing
    final data = Float32List(_size * _size * 3);
    var i = 0;
    for (final pixel in resized) {
      data[i++] = pixel.r.toDouble();
      data[i++] = pixel.g.toDouble();
      data[i++] = pixel.b.toDouble();
    }
    return data.buffer.asUint8List();
  }
}
