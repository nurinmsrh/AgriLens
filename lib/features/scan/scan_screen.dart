import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/widgets/agrilens_app_bar.dart';
import 'package:image_cropper/image_cropper.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  CameraController? _controller;
  String? _error;

  bool _taking = false;

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      context.push('/preview', extra: file.path);
    } catch (_) {
      // If the photo fails, the farmer can just tap the shutter again.
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 95,
      );
      if (picked == null || !mounted) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 95,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Potong pada daun sakit',
            initAspectRatio: CropAspectRatioPreset.square, // mula dengan petak
            lockAspectRatio: true,
            hideBottomControls: false,
          ),
        ],
      );
      if (cropped == null || !mounted) return;
      context.push('/preview', extra: cropped.path);
    } catch (e) {
      debugPrint('Gallery pick failed: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'Kamera tidak dijumpai.');
        return;
      }
      final back = cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (e) {
      if (mounted) {
        setState(() => _error =
        'Kamera tidak dapat dibuka. Sila benarkan akses kamera.');
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const AgriLensAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Imbas daun',
            style: textTheme.titleLarge?.copyWith(fontSize: 28),
          ),
          const SizedBox(height: 16),
          _previewArea(scheme),
          const SizedBox(height: 20),
          Text(
            'Letakkan daun di dalam bingkai',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'Pastikan cahaya cukup. Pilih Galeri untuk menggunakan gambar sendiri.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _shutter(scheme),
              const SizedBox(width: 16),
              OutlinedButton(
                onPressed: _pickFromGallery,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(96, 56),
                  foregroundColor: scheme.primary,
                  side: BorderSide(color: scheme.outlineVariant),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Galeri'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewArea(ColorScheme scheme) {
    final controller = _controller;
    final Widget content;

    if (_error != null) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    } else if (controller == null) {
      content = const Center(child: CircularProgressIndicator());
    } else {
      final size = controller.value.previewSize;
      content = Stack(
        fit: StackFit.expand,
        children: [
          if (size != null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                // The camera reports its size in landscape, so swap it.
                width: size.height,
                height: size.width,
                child: CameraPreview(controller),
              ),
            )
          else
            CameraPreview(controller),
          // Guide frame
          Center(
            child: FractionallySizedBox(
              widthFactor: 0.7,
              heightFactor: 0.75,
              child: CustomPaint(
                painter: _DashedRRectPainter(color: Colors.white, radius: 16),
              ),
            ),
          ),
        ],
      );
    }

    return AspectRatio(
      aspectRatio: 3 / 2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(color: scheme.surfaceContainerHighest, child: content),
      ),
    );
  }

  Widget _shutter(ColorScheme scheme) {
    final enabled = _controller != null && !_taking;

    return Semantics(
      button: true,
      label: 'Ambil gambar',
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: GestureDetector(
          onTap: enabled ? _takePhoto : null,
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.primary, width: 3),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.photo_camera_outlined,
                color: scheme.onPrimary,
                size: 32,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Flutter has no built-in dashed border, so draw one.
class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 8.0;
    const gap = 6.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}