import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:detection_app/services/db_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  CameraController? _cameraController;
  bool _isDetecting = false;
  bool _isProcessingImage = false;
  double _linePos = 0.5;
  int _todayCount = 0;

  late final PoseDetector _poseDetector;
  DateTime? _lastCountTime;

  /// posisi terakhir: 'above', 'below', atau null
  String? _lastPoseZone;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _loadTodayCount();

    // MODE STREAM untuk realtime
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  Future<void> _loadTodayCount() async {
    final t = await DbService.getTodayCount();
    if (!mounted) return;
    setState(() => _todayCount = t);
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final backCam = cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        backCam,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      debugPrint('Error init camera: $e');
    }
  }

  // ---------------- DETEKSI + CROSSING ----------------

  Future<void> _startDetection() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isDetecting) return;

    setState(() => _isDetecting = true);

    await _cameraController!.startImageStream((CameraImage img) async {
      if (!_isDetecting || _isProcessingImage) return;
      _isProcessingImage = true;

      try {
        final inputImage = _convertToInputImage(img, _cameraController!);
        final poses = await _poseDetector.processImage(inputImage);

        final frameHeight = img.height.toDouble();
        final lineY = frameHeight * _linePos;

        debugPrint('Detected poses: ${poses.length}');

        if (poses.isEmpty) {
          // tidak ada orang -> reset zona
          _lastPoseZone = null;
        } else {
          // untuk pintu sempit: pakai 1 orang terdepan (pose pertama)
          final pose = poses.first;

          // hitung bounding box dari semua landmark
          final landmarks = pose.landmarks.values;
          double minY = double.infinity;
          double maxY = -double.infinity;

          for (final lm in landmarks) {
            final double y = lm.y;

            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }


          final centerY = (minY + maxY) / 2;

          final isAbove = centerY < lineY;
          final isBelow = centerY >= lineY;

          // inisialisasi zona pertama kali
          if (_lastPoseZone == null) {
            _lastPoseZone = isAbove ? 'above' : 'below';
          } else {
            // MASUK: dari atas → bawah
            if (_lastPoseZone == 'above' && isBelow) {
              await _onLineCrossed();
              _lastPoseZone = 'below';
            }
            // KELUAR (bawah → atas): cuma update zona, tidak dihitung
            else if (_lastPoseZone == 'below' && isAbove) {
              _lastPoseZone = 'above';
            }
          }
        }
      } catch (e) {
        debugPrint('Error pose detection: $e');
      } finally {
        _isProcessingImage = false;
      }
    });
  }

  Future<void> _stopDetection() async {
    if (!_isDetecting) return;
    setState(() => _isDetecting = false);
    _lastPoseZone = null;
    try {
      await _cameraController?.stopImageStream();
    } catch (e) {
      debugPrint('Error stop stream: $e');
    }
  }

  Future<void> _onLineCrossed() async {
    final now = DateTime.now();

    // cooldown biar gak double hit dalam beberapa frame
    if (_lastCountTime != null &&
        now.difference(_lastCountTime!).inMilliseconds < 600) {
      return;
    }
    _lastCountTime = now;

    await DbService.insertVisitLog(
      time: now,
      direction: "in",
    );

    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    await FirebaseFirestore.instance.collection('visits').add({
      'timestamp': now,
      'date': dateStr,
      'direction': 'in',
    });

    await _loadTodayCount();
  }

  // ---------------- KONVERSI GAMBAR ----------------

  InputImage _convertToInputImage(
      CameraImage image, CameraController controller) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final Size imageSize =
    Size(image.width.toDouble(), image.height.toDouble());

    final camera = controller.description;
    InputImageRotation rotation;
    switch (camera.sensorOrientation) {
      case 0:
        rotation = InputImageRotation.rotation0deg;
        break;
      case 90:
        rotation = InputImageRotation.rotation90deg;
        break;
      case 180:
        rotation = InputImageRotation.rotation180deg;
        break;
      case 270:
        rotation = InputImageRotation.rotation270deg;
        break;
      default:
        rotation = InputImageRotation.rotation0deg;
    }

    const inputImageFormat = InputImageFormat.yuv420;

    final metadata = InputImageMetadata(
      size: imageSize,
      rotation: rotation,
      format: inputImageFormat,
      bytesPerRow: image.planes.first.bytesPerRow,
    );

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: metadata,
    );
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final primary = Colors.deepPurple;
    final isCameraReady =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: primary,
        title: const Text("Monitoring Real-Time"),
      ),
      body: Column(
        children: [
          Expanded(
            child: !isCameraReady
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
              builder: (context, constraints) {
                final previewHeight = constraints.maxHeight;
                final lineY = previewHeight * _linePos;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: CameraPreview(_cameraController!),
                    ),
                    Positioned(
                      top: lineY,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 3,
                        color: Colors.red,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Pengunjung hari ini: $_todayCount",
            style: TextStyle(fontSize: 18, color: primary),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _isDetecting ? null : _startDetection,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isDetecting ? Colors.grey : primary,
                ),
                child: const Text("Mulai Deteksi"),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _isDetecting ? _stopDetection : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isDetecting ? primary : Colors.grey,
                ),
                child: const Text("Stop"),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
