import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../core/liveness_engine.dart';
import '../mlkit/mlkit_face_analyzer.dart';
import '../models/challenge_update.dart';
import '../models/liveness_challenge.dart';
import '../models/liveness_config.dart';
import '../models/liveness_failure.dart';
import '../models/liveness_labels.dart';
import '../models/liveness_result.dart';
import '../models/liveness_text_styles.dart';
import '../models/liveness_theme.dart';
import 'face_overlay_painter.dart';

enum _ViewState {
  initializing,
  ready,
  noFace,
  detecting,
  countdown,
  success,
  failure
}

/// A plug-and-play widget that shows a live camera preview with face overlay
/// and runs liveness challenges powered by Google ML Kit.
///
/// Drop this widget into any [Scaffold] body. It handles camera initialization,
/// ML Kit processing, and challenge sequencing automatically.
class SamvivaLivenessView extends StatefulWidget {
  final List<SamvivaLivenessChallenge> challenges;
  final SamvivaLivenessConfig config;
  final void Function(SamvivaLivenessResult result) onSuccess;
  final void Function(SamvivaLivenessFailure failure) onFailure;
  final void Function(SamvivaLivenessChallengeUpdate update)? onChallengeUpdate;

  /// Text shown at the top of the screen. Default: `'Face Verification'`.
  final String title;

  /// Text style overrides for the title, instruction card, step labels, and
  /// countdown number. Unset fields fall back to built-in defaults.
  final SamvivaLivenessTextStyles textStyles;

  /// Visual color customization for the overlay, step indicator, and arc.
  /// Defaults to a green accent theme if not provided.
  final SamvivaLivenessTheme theme;

  /// All user-visible strings shown by this widget.
  /// Override to localise or customise any label or instruction text.
  final SamvivaLivenessLabels labels;

  /// Optional countdown (in seconds) shown after all challenges pass,
  /// before [onSuccess] is fired. Set to null to skip countdown entirely.
  ///
  /// Example: `successCountdown: 3` → shows "3 … 2 … 1" then fires onSuccess.
  final int? successCountdown;

  const SamvivaLivenessView({
    super.key,
    required this.challenges,
    required this.onSuccess,
    required this.onFailure,
    this.config = const SamvivaLivenessConfig(),
    this.onChallengeUpdate,
    this.title = 'Face Verification',
    this.textStyles = const SamvivaLivenessTextStyles(),
    this.theme = const SamvivaLivenessTheme(),
    this.labels = const SamvivaLivenessLabels(),
    this.successCountdown,
  }) : assert(challenges.length > 0, 'Provide at least one challenge');

  @override
  State<SamvivaLivenessView> createState() => _SamvivaLivenessViewState();
}

class _SamvivaLivenessViewState extends State<SamvivaLivenessView>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  CameraDescription? _camera;
  late SamvivaLivenessEngine _engine;
  late MlKitFaceAnalyzer _analyzer;

  bool _isProcessing = false;
  _ViewState _viewState = _ViewState.initializing;
  Timer? _challengeTimer;
  Timer? _totalTimer;
  Timer? _countdownTimer;
  int _countdownValue = 0;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _engine = SamvivaLivenessEngine(
      challenges: widget.challenges,
      config: widget.config,
    );
    _analyzer = MlKitFaceAnalyzer();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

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
            ? SamvivaLivenessFailure.cameraPermissionDenied()
            : SamvivaLivenessFailure.cameraError(e),
      );
    }
  }

  void _startSession() {
    _totalTimer = Timer(widget.config.totalTimeout, () {
      _handleFailure(SamvivaLivenessFailure.timeout());
    });
    _resetChallengeTimer();
    _controller!.startImageStream(_onFrame);
  }

  void _resetChallengeTimer() {
    _challengeTimer?.cancel();
    _challengeTimer = Timer(widget.config.challengeTimeout, () {
      final current = _engine.currentChallenge;
      if (current != null) {
        _handleFailure(
            SamvivaLivenessFailure.challengeTimeout(current.instruction));
      }
    });
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_isProcessing ||
        _viewState == _ViewState.success ||
        _viewState == _ViewState.failure ||
        _viewState == _ViewState.countdown) {
      return;
    }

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
          setState(() {});
        }
      }

      if (_engine.isCompleted) await _onSuccess();
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _onSuccess() async {
    _cancelTimers();
    await _controller?.stopImageStream();

    final seconds = widget.successCountdown;
    if (seconds != null && seconds > 0) {
      if (!mounted) return;
      setState(() {
        _viewState = _ViewState.countdown;
        _countdownValue = seconds;
      });
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => _countdownValue--);
        if (_countdownValue <= 0) {
          t.cancel();
          _fireSuccess();
        }
      });
      return;
    }

    await _fireSuccess();
  }

  Future<void> _fireSuccess() async {
    Uint8List? capturedImage;
    try {
      final xFile = await _controller?.takePicture();
      if (xFile != null) capturedImage = await xFile.readAsBytes();
    } catch (_) {}

    if (!mounted) return;
    setState(() => _viewState = _ViewState.success);

    widget.onSuccess(SamvivaLivenessResult(
      completedChallenges: _engine.completedChallenges,
      capturedImage: capturedImage,
      timestamp: DateTime.now(),
    ));
  }

  void _handleFailure(SamvivaLivenessFailure failure) {
    if (_viewState == _ViewState.success || _viewState == _ViewState.failure) {
      return;
    }
    _cancelTimers();
    _controller?.stopImageStream();
    if (mounted) setState(() => _viewState = _ViewState.failure);
    widget.onFailure(failure);
  }

  void _cancelTimers() {
    _challengeTimer?.cancel();
    _totalTimer?.cancel();
    _countdownTimer?.cancel();
  }

  @override
  void dispose() {
    _cancelTimers();
    _pulseController.dispose();
    _controller?.dispose();
    _analyzer.dispose();
    super.dispose();
  }

  // ── Colors ─────────────────────────────────────────────────────────────────

  Color get _borderColor => switch (_viewState) {
        _ViewState.detecting ||
        _ViewState.countdown ||
        _ViewState.success =>
          widget.theme.activeColor,
        _ViewState.noFace || _ViewState.failure => widget.theme.errorColor,
        _ => Colors.white,
      };

  Color get _accentColor => switch (_viewState) {
        _ViewState.detecting ||
        _ViewState.countdown ||
        _ViewState.success =>
          widget.theme.activeColor,
        _ViewState.noFace || _ViewState.failure => widget.theme.errorColor,
        _ => Colors.white,
      };

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_viewState == _ViewState.initializing ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return _buildLoadingScreen();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        _buildCameraPreview(),
        _buildOverlay(),
        // Header pinned to top
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: _buildHeader(),
          ),
        ),
        // Bottom panel pinned to bottom — avoids Column+Spacer unbounded constraint
        Positioned(
          left: 20,
          right: 20,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _buildBottomPanel(),
            ),
          ),
        ),
        // Countdown overlay — only shown when successCountdown is active
        if (_viewState == _ViewState.countdown) _buildCountdownOverlay(),
      ],
    );
  }

  Widget _buildCameraPreview() {
    final previewSize = _controller!.value.previewSize!;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewSize.height,
          height: previewSize.width,
          child: CameraPreview(_controller!),
        ),
      ),
    );
  }

  Widget _buildOverlay() {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: _borderColor),
      duration: const Duration(milliseconds: 400),
      builder: (_, color, __) {
        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (_, __) => CustomPaint(
            painter: FaceOverlayPainter(
              overlayColor: widget.theme.overlayColor,
              borderColor: color ?? _borderColor,
              progress: _engine.totalChallenges > 0
                  ? _engine.completedCount / _engine.totalChallenges
                  : 0,
              pulseValue: _viewState == _ViewState.detecting
                  ? _pulseAnimation.value
                  : 1.0,
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Text(
        widget.title,
        textAlign: TextAlign.center,
        style: widget.textStyles.titleStyle ??
            TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              shadows: const [Shadow(blurRadius: 12, color: Colors.black54)],
            ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStepIndicator(),
        const SizedBox(height: 16),
        _buildInstructionCard(),
      ],
    );
  }

  // ── Step indicator ─────────────────────────────────────────────────────────

  Widget _buildStepIndicator() {
    final steps = widget.challenges;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) return _buildConnector(i ~/ 2);
        return _buildStepCircle(i ~/ 2);
      }),
    );
  }

  Widget _buildConnector(int afterIndex) {
    final filled = afterIndex < _engine.completedCount;
    return Container(
      width: 36,
      height: 1.5,
      margin: const EdgeInsets.only(bottom: 20),
      color:
          filled ? widget.theme.activeColor : widget.theme.connectorIdleColor,
    );
  }

  Widget _buildStepCircle(int idx) {
    final challenge = widget.challenges[idx];
    final done = idx < _engine.completedCount;
    final active = idx == _engine.completedCount && !_engine.isCompleted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          width: active ? 48 : 40,
          height: active ? 48 : 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? widget.theme.activeColor
                : active
                    ? widget.theme.stepActiveColor
                    : widget.theme.stepPendingColor.withValues(alpha: 0.12),
            border: Border.all(
              color: done
                  ? widget.theme.activeColor
                  : active
                      ? widget.theme.stepActiveColor
                      : widget.theme.stepPendingColor.withValues(alpha: 0.3),
              width: 1.5,
            ),
            // Always include BoxShadow so AnimatedContainer never interpolates
            // from null→value (which can produce negative blurRadius mid-animation)
            boxShadow: [
              BoxShadow(
                color: active
                    ? widget.theme.stepActiveColor.withValues(alpha: 0.3)
                    : Colors.transparent,
                blurRadius: active ? 12.0 : 0.0,
                spreadRadius: active ? 2.0 : 0.0,
              ),
            ],
          ),
          child: done
              ? const Text(
                  '✓',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 6),
        Text(
          _labelFor(challenge),
          style: (widget.textStyles.stepLabelStyle ??
                  const TextStyle(fontSize: 10, letterSpacing: 0.3))
              .copyWith(
            color: done
                ? widget.theme.activeColor
                : active
                    ? widget.theme.stepActiveColor
                    : widget.theme.stepPendingColor.withValues(alpha: 0.38),
            fontWeight: widget.textStyles.stepLabelStyle?.fontWeight ??
                (active ? FontWeight.w700 : FontWeight.w500),
          ),
        ),
      ],
    );
  }

  // ── Instruction card ───────────────────────────────────────────────────────

  Widget _buildInstructionCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          decoration: BoxDecoration(
            color: _accentColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _accentColor.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: _accentColor),
                duration: const Duration(milliseconds: 350),
                builder: (_, color, __) => Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color ?? _accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  _instructionText,
                  key: ValueKey(_instructionText),
                  style: widget.textStyles.instructionStyle ??
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        shadows: [Shadow(blurRadius: 8, color: Colors.black38)],
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _instructionText {
    final l = widget.labels;
    return switch (_viewState) {
      _ViewState.initializing => l.positionFaceText,
      _ViewState.ready => l.positionFaceText,
      _ViewState.noFace => l.noFaceText,
      _ViewState.detecting => _challengeInstruction(_engine.currentChallenge),
      _ViewState.countdown => l.holdStillText,
      _ViewState.success => l.successText,
      _ViewState.failure => l.failureText,
    };
  }

  String _challengeInstruction(SamvivaLivenessChallenge? challenge) {
    final l = widget.labels;
    return switch (challenge) {
      SamvivaLivenessChallenge.blink => l.blinkInstruction,
      SamvivaLivenessChallenge.smile => l.smileInstruction,
      SamvivaLivenessChallenge.turnLeft => l.turnLeftInstruction,
      SamvivaLivenessChallenge.turnRight => l.turnRightInstruction,
      null => l.holdStillText,
    };
  }

  // ── Loading screen ─────────────────────────────────────────────────────────

  Widget _buildCountdownOverlay() {
    return Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: Tween<double>(begin: 1.6, end: 1.0).animate(
            CurvedAnimation(parent: anim, curve: Curves.easeOut),
          ),
          child: FadeTransition(opacity: anim, child: child),
        ),
        child: Text(
          '$_countdownValue',
          key: ValueKey(_countdownValue),
          style: (widget.textStyles.countdownStyle ??
                  const TextStyle(
                    fontSize: 96,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    shadows: [Shadow(blurRadius: 24, color: Colors.black87)],
                  ))
              .copyWith(color: widget.theme.activeColor),
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return const ColoredBox(color: Colors.black);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _labelFor(SamvivaLivenessChallenge c) {
    final l = widget.labels;
    return switch (c) {
      SamvivaLivenessChallenge.blink => l.blinkLabel,
      SamvivaLivenessChallenge.smile => l.smileLabel,
      SamvivaLivenessChallenge.turnLeft => l.turnLeftLabel,
      SamvivaLivenessChallenge.turnRight => l.turnRightLabel,
    };
  }
}
