import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../core/liveness_engine.dart';
import '../mlkit/mlkit_face_analyzer.dart';
import '../models/challenge_update.dart';
import '../models/liveness_challenge.dart';
import '../models/liveness_config.dart';
import '../models/liveness_failure.dart';
import '../models/liveness_result.dart';
import 'face_overlay_painter.dart';

enum _ViewState {
  initializing,
  ready,
  noFace,
  detecting,
  success,
  failure,
}

/// A plug-and-play widget that shows a live camera preview with face overlay
/// and runs liveness challenges powered by Google ML Kit.
///
/// Drop this widget into any [Scaffold] body. It handles camera initialization,
/// ML Kit processing, and challenge sequencing automatically.
///
/// ```dart
/// LivenessView(
///   challenges: [LivenessChallenge.blink, LivenessChallenge.smile],
///   onSuccess: (result) => print('Passed! Image: ${result.capturedImage}'),
///   onFailure: (failure) => print('Failed: ${failure.message}'),
/// )
/// ```
class LivenessView extends StatefulWidget {
  /// Ordered list of challenges the user must complete.
  final List<LivenessChallenge> challenges;

  /// Probability thresholds and timeout configuration.
  final LivenessConfig config;

  /// Called once when all challenges are completed successfully.
  final void Function(LivenessResult result) onSuccess;

  /// Called if the session fails (timeout, camera error, etc.).
  final void Function(LivenessFailure failure) onFailure;

  /// Optional callback fired on every camera frame with raw probability data.
  /// Useful for custom progress UI or debugging thresholds.
  final void Function(ChallengeUpdate update)? onChallengeUpdate;

  /// Style for the instruction text shown below the face oval.
  final TextStyle? instructionStyle;

  /// Color of the overlay surrounding the face oval. Defaults to 80% black.
  final Color overlayColor;

  const LivenessView({
    super.key,
    required this.challenges,
    required this.onSuccess,
    required this.onFailure,
    this.config = const LivenessConfig(),
    this.onChallengeUpdate,
    this.instructionStyle,
    this.overlayColor = const Color(0xCC000000),
  }) : assert(challenges.length > 0, 'Provide at least one challenge');

  @override
  State<LivenessView> createState() => _LivenessViewState();
}

class _LivenessViewState extends State<LivenessView> {
  CameraController? _controller;
  CameraDescription? _camera;
  late LivenessEngine _engine;
  late MlKitFaceAnalyzer _analyzer;

  bool _isProcessing = false;
  _ViewState _viewState = _ViewState.initializing;
  Timer? _challengeTimer;
  Timer? _totalTimer;

  @override
  void initState() {
    super.initState();
    _engine = LivenessEngine(
      challenges: widget.challenges,
      config: widget.config,
    );
    _analyzer = MlKitFaceAnalyzer();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      _camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        _camera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await _controller!.initialize();
      if (!mounted) return;

      setState(() => _viewState = _ViewState.ready);
      _startSession();
    } catch (e) {
      _handleFailure(
        e.toString().contains('permission')
            ? LivenessFailure.cameraPermissionDenied()
            : LivenessFailure.cameraError(e),
      );
    }
  }

  void _startSession() {
    _totalTimer = Timer(widget.config.totalTimeout, () {
      _handleFailure(LivenessFailure.timeout());
    });
    _resetChallengeTimer();
    _controller!.startImageStream(_onFrame);
  }

  void _resetChallengeTimer() {
    _challengeTimer?.cancel();
    _challengeTimer = Timer(widget.config.challengeTimeout, () {
      final current = _engine.currentChallenge;
      if (current != null) {
        _handleFailure(LivenessFailure.challengeTimeout(current.instruction));
      }
    });
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_isProcessing ||
        _viewState == _ViewState.success ||
        _viewState == _ViewState.failure) return;

    _isProcessing = true;

    try {
      final inputImage = _analyzer.buildInputImage(
        image: image,
        camera: _camera!,
        deviceOrientation: _controller!.value.deviceOrientation,
      );
      if (inputImage == null) return;

      final faces = await _analyzer.processImage(inputImage);
      if (!mounted) return;

      if (faces.isEmpty) {
        if (_viewState != _ViewState.noFace) {
          setState(() => _viewState = _ViewState.noFace);
        }
        return;
      }

      if (_viewState != _ViewState.detecting) {
        setState(() => _viewState = _ViewState.detecting);
      }

      final update = _engine.processFrame(faces.first);
      if (update != null) {
        widget.onChallengeUpdate?.call(update);
        if (update.isPassed) {
          _resetChallengeTimer();
          setState(() {}); // refresh progress dots
        }
      }

      if (_engine.isCompleted) {
        await _onSuccess();
      }
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _onSuccess() async {
    _cancelTimers();
    await _controller?.stopImageStream();

    Uint8List? capturedImage;
    try {
      final xFile = await _controller?.takePicture();
      if (xFile != null) capturedImage = await xFile.readAsBytes();
    } catch (_) {}

    if (!mounted) return;
    setState(() => _viewState = _ViewState.success);

    widget.onSuccess(LivenessResult(
      completedChallenges: _engine.completedChallenges,
      capturedImage: capturedImage,
      timestamp: DateTime.now(),
    ));
  }

  void _handleFailure(LivenessFailure failure) {
    if (_viewState == _ViewState.success ||
        _viewState == _ViewState.failure) return;
    _cancelTimers();
    _controller?.stopImageStream();
    if (mounted) setState(() => _viewState = _ViewState.failure);
    widget.onFailure(failure);
  }

  void _cancelTimers() {
    _challengeTimer?.cancel();
    _totalTimer?.cancel();
  }

  @override
  void dispose() {
    _cancelTimers();
    _controller?.dispose();
    _analyzer.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_viewState == _ViewState.initializing ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return _buildLoading();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(_controller!),
        CustomPaint(
          painter: FaceOverlayPainter(
            overlayColor: widget.overlayColor,
            borderColor: _borderColor,
          ),
        ),
        _buildUI(),
      ],
    );
  }

  Color get _borderColor => switch (_viewState) {
        _ViewState.detecting => Colors.green,
        _ViewState.success => Colors.green,
        _ViewState.noFace => Colors.redAccent,
        _ViewState.failure => Colors.redAccent,
        _ => Colors.white,
      };

  Widget _buildLoading() {
    return const ColoredBox(
      color: Colors.black,
      child: Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }

  Widget _buildUI() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            _buildProgressDots(),
            const Spacer(),
            _buildInstruction(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.challenges.length, (i) {
        final done = i < _engine.completedCount;
        final active = i == _engine.completedCount && !_engine.isCompleted;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: active ? 14 : 10,
          height: active ? 14 : 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? Colors.green
                : active
                    ? Colors.white
                    : Colors.white38,
          ),
        );
      }),
    );
  }

  Widget _buildInstruction() {
    final text = switch (_viewState) {
      _ViewState.initializing => 'Initializing camera…',
      _ViewState.ready => 'Position your face in the oval',
      _ViewState.noFace => 'No face detected — center your face',
      _ViewState.detecting => _engine.currentChallenge?.instruction ??
          'Hold still…',
      _ViewState.success => 'Verification complete!',
      _ViewState.failure => 'Verification failed. Please try again.',
    };

    return Text(
      text,
      style: widget.instructionStyle ??
          const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            shadows: [Shadow(blurRadius: 8, color: Colors.black54)],
          ),
      textAlign: TextAlign.center,
    );
  }
}
