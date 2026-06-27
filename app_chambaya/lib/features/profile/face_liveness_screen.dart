import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceLivenessResult {
  const FaceLivenessResult({
    required this.photo,
    required this.smileProbability,
  });

  final XFile photo;
  final double smileProbability;
}

enum _LivenessStep { findingFace, smile, complete }

class FaceLivenessScreen extends StatefulWidget {
  const FaceLivenessScreen({super.key});

  @override
  State<FaceLivenessScreen> createState() => _FaceLivenessScreenState();
}

class _FaceLivenessScreenState extends State<FaceLivenessScreen>
    with WidgetsBindingObserver {
  static const _primary = Color(0xFF14A6D9);
  static const _success = Color(0xFF159A73);

  CameraController? _camera;
  late final FaceDetector _faceDetector;
  Timer? _scanTimer;
  _LivenessStep _step = _LivenessStep.findingFace;
  bool _initializing = true;
  bool _processing = false;
  String? _error;
  int _faceFrames = 0;
  int _smileFrames = 0;
  double _smileProbability = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.18,
      ),
    );
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('No se encontro una camara disponible.');
      }

      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _camera = controller;
        _initializing = false;
        _error = null;
      });
      _startScanning();
    } on CameraException catch (error) {
      _showCameraError(
        error.code == 'CameraAccessDenied'
            ? 'Permite el acceso a la camara para verificar tu identidad.'
            : 'No se pudo iniciar la camara: ${error.description ?? error.code}',
      );
    } catch (error) {
      _showCameraError(error.toString());
    }
  }

  void _showCameraError(String message) {
    if (!mounted) return;
    setState(() {
      _initializing = false;
      _error = message;
    });
  }

  void _startScanning() {
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(
      const Duration(milliseconds: 850),
      (_) => _analyzeFrame(),
    );
  }

  Future<void> _analyzeFrame() async {
    final camera = _camera;
    if (_processing ||
        camera == null ||
        !camera.value.isInitialized ||
        _step == _LivenessStep.complete) {
      return;
    }

    _processing = true;
    XFile? photo;
    try {
      photo = await camera.takePicture();
      final faces = await _faceDetector.processImage(
        InputImage.fromFilePath(photo.path),
      );

      if (!mounted) return;
      if (faces.length != 1) {
        setState(() {
          _faceFrames = 0;
          _smileFrames = 0;
          _smileProbability = 0;
        });
        return;
      }

      final face = faces.single;
      final probability = face.smilingProbability ?? 0;
      final faceIsLargeEnough =
          face.boundingBox.width >= 140 && face.boundingBox.height >= 140;

      if (!faceIsLargeEnough) {
        setState(() {
          _faceFrames = 0;
          _smileFrames = 0;
          _smileProbability = probability;
        });
        return;
      }

      if (_step == _LivenessStep.findingFace) {
        _faceFrames += 1;
        setState(() => _smileProbability = probability);
        if (_faceFrames >= 2) {
          setState(() {
            _step = _LivenessStep.smile;
            _smileFrames = 0;
          });
        }
        return;
      }

      setState(() => _smileProbability = probability);
      if (probability >= 0.65) {
        _smileFrames += 1;
      } else {
        _smileFrames = 0;
      }

      if (_smileFrames >= 2) {
        _scanTimer?.cancel();
        setState(() => _step = _LivenessStep.complete);
        await Future<void>.delayed(const Duration(milliseconds: 650));
        if (mounted) {
          Navigator.of(context).pop(
            FaceLivenessResult(photo: photo, smileProbability: probability),
          );
        }
      }
    } catch (error) {
      debugPrint('Face liveness scan failed: $error');
    } finally {
      _processing = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _scanTimer?.cancel();
    } else if (state == AppLifecycleState.resumed &&
        _camera?.value.isInitialized == true) {
      _startScanning();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanTimer?.cancel();
    _camera?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  String get _title => switch (_step) {
    _LivenessStep.findingFace => 'Ubica tu rostro',
    _LivenessStep.smile => 'Ahora sonrie',
    _LivenessStep.complete => 'Identidad capturada',
  };

  String get _message => switch (_step) {
    _LivenessStep.findingFace =>
      'Mira de frente y acerca el rostro al marco. Debe aparecer una sola persona.',
    _LivenessStep.smile =>
      'Mantente mirando a la camara y sonrie durante un momento.',
    _LivenessStep.complete => 'Prueba de presencia completada correctamente.',
  };

  Color get _statusColor =>
      _step == _LivenessStep.complete ? _success : _primary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07171D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07171D),
        foregroundColor: Colors.white,
        title: const Text('Verificacion facial'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            children: [
              _ProgressHeader(step: _step),
              const SizedBox(height: 22),
              Expanded(child: _buildCamera()),
              const SizedBox(height: 22),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Column(
                  key: ValueKey(_step),
                  children: [
                    Icon(
                      _step == _LivenessStep.complete
                          ? Icons.verified_user_outlined
                          : _step == _LivenessStep.smile
                          ? Icons.sentiment_satisfied_alt
                          : Icons.face_outlined,
                      color: _statusColor,
                      size: 34,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFB8CBD2),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (_step == _LivenessStep.smile) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _smileProbability.clamp(0.0, 1.0),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: const Color(0xFF243A42),
                  color: _success,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCamera() {
    if (_initializing) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white70,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _initializing = true;
                  _error = null;
                });
                _initializeCamera();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    return Center(
      child: AspectRatio(
        aspectRatio: 0.76,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(_camera!),
              Container(color: Colors.black.withValues(alpha: 0.08)),
              CustomPaint(painter: _FaceFramePainter(color: _statusColor)),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xCC07171D),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _faceFrames > 0
                            ? Icons.check_circle
                            : Icons.center_focus_strong,
                        color: _faceFrames > 0 ? _success : Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _faceFrames > 0
                              ? 'Rostro detectado'
                              : 'Buscando un rostro',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.step});

  final _LivenessStep step;

  @override
  Widget build(BuildContext context) {
    final active = step.index;
    const labels = ['Rostro', 'Sonrisa', 'Listo'];
    return Row(
      children: List.generate(labels.length, (index) {
        final completed = index <= active;
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 4,
                      decoration: BoxDecoration(
                        color: completed
                            ? const Color(0xFF14A6D9)
                            : const Color(0xFF294048),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      labels[index],
                      style: TextStyle(
                        color: completed
                            ? Colors.white
                            : const Color(0xFF78909A),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (index < labels.length - 1) const SizedBox(width: 8),
            ],
          ),
        );
      }),
    );
  }
}

class _FaceFramePainter extends CustomPainter {
  const _FaceFramePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Paint()..color = const Color(0x70000000);
    final faceRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.43),
      width: size.width * 0.68,
      height: size.height * 0.57,
    );
    final facePath = Path()..addOval(faceRect);
    final overlayPath = Path()
      ..addRect(Offset.zero & size)
      ..addPath(facePath, Offset.zero)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(overlayPath, overlay);

    final border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawOval(faceRect, border);
  }

  @override
  bool shouldRepaint(covariant _FaceFramePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
