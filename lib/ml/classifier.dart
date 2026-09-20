import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/scan.dart';

class ClassificationResult {
  /// all classes, best first
  final List<Prediction> ranked;
  ClassificationResult(this.ranked);

  Prediction get top => ranked.first;
  List<Prediction> topK(int k) => ranked.take(k).toList();
}

/// Runs dog_skin_model.tflite on the phone.
///
/// Must match the training notebook:
///  - input 224x224 RGB, float32, values 0-255 (NO normalisation, the model does it)
///  - centre square crop (the dataset was built with RESIZE_MODE = "crop")
///  - output = softmax in the order of labels.txt
class SkinClassifier {
  static const modelAsset = 'assets/model/dog_skin_model.tflite';
  static const labelsAsset = 'assets/model/labels.txt';
  static const inputSize = 224;

  Interpreter? _interpreter;
  List<String> _labels = [];

  List<String> get labels => _labels;
  bool get isLoaded => _interpreter != null;

  Future<void> load() async {
    if (_interpreter != null) return;
    final raw = await rootBundle.loadString(labelsAsset);
    _labels = raw.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    _interpreter = await Interpreter.fromAsset(modelAsset, options: InterpreterOptions()..threads = 4);

    final outShape = _interpreter!.getOutputTensor(0).shape; // [1, n]
    if (outShape.last != _labels.length) {
      throw StateError('Model has ${outShape.last} outputs but labels.txt has ${_labels.length} lines. '
          'Copy the labels.txt from the same training run as the model.');
    }
  }

  Future<ClassificationResult> classify(File imageFile) async {
    await load();
    final bytes = await imageFile.readAsBytes();
    // decoding + resizing is slow -> do it in a background isolate
    final input = await compute(_preprocess, bytes);
    final output = [List<double>.filled(_labels.length, 0.0)];
    _interpreter!.run(input, output);

    final probs = output.first;
    final ranked = [for (var i = 0; i < probs.length; i++) Prediction(_labels[i], probs[i])]
      ..sort((a, b) => b.p.compareTo(a.p));
    return ClassificationResult(ranked);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

/// bytes -> [1][224][224][3] float list (runs in an isolate)
List<List<List<List<double>>>> _preprocess(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Could not read this image');
  final oriented = img.bakeOrientation(decoded); // respect camera rotation (EXIF)

  final side = min(oriented.width, oriented.height);
  final cropped = img.copyCrop(oriented,
      x: (oriented.width - side) ~/ 2, y: (oriented.height - side) ~/ 2, width: side, height: side);
  final resized = img.copyResize(cropped,
      width: SkinClassifier.inputSize, height: SkinClassifier.inputSize, interpolation: img.Interpolation.linear);

  return [
    List.generate(SkinClassifier.inputSize, (y) {
      return List.generate(SkinClassifier.inputSize, (x) {
        final p = resized.getPixel(x, y);
        return [p.r.toDouble(), p.g.toDouble(), p.b.toDouble()];
      });
    })
  ];
}
