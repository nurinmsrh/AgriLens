import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

/// Returns the path of the cropped photo, or null if the user goes back.
class CropScreen extends StatefulWidget {
  const CropScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  final _controller = CropController();
  Uint8List? _bytes;
  bool _ready = false;
  bool _cropping = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final path = widget.imagePath;
    // Fix rotation first so the photo shows the right way up
    final bytes = await Isolate.run(() {
      final decoded = img.decodeImage(File(path).readAsBytesSync())!;
      return img.encodeJpg(img.bakeOrientation(decoded), quality: 95);
    });
    if (mounted) setState(() => _bytes = bytes);
  }

  Future<void> _onCropped(CropResult result) async {
    switch (result) {
      case CropSuccess(:final croppedImage):
        final name = 'crop_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final file = File('${Directory.systemTemp.path}/$name');
        await file.writeAsBytes(croppedImage);
        if (mounted) Navigator.of(context).pop(file.path);
      case CropFailure():
        if (!mounted) return;
        setState(() => _cropping = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal potong gambar. Cuba lagi.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Potong Gambar')),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Besarkan gambar supaya bahagian daun yang sakit penuh dalam kotak.',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
            Expanded(
              child: _bytes == null
                  ? const Center(child: CircularProgressIndicator())
                  : Crop(
                image: _bytes!,
                controller: _controller,
                aspectRatio: 1,
                interactive: true,
                fixCropRect: true,
                onStatusChanged: (status) {
                  if (status == CropStatus.ready && mounted) {
                    setState(() => _ready = true);
                  }
                },
                onCropped: _onCropped,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: !_ready || _cropping
                    ? null
                    : () {
                  setState(() => _cropping = true);
                  _controller.crop();
                },
                child: const Text('Siap', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
