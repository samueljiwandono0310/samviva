import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../models/challenge_update.dart';
import '../models/liveness_challenge.dart';
import '../models/liveness_config.dart';

/// Pure logic engine that processes ML Kit [Face] frames and tracks challenge progress.
///
/// Feed camera frames via [processFrame]. The engine is stateful — call [reset] to reuse.
class SamvivaLivenessEngine {
  final List<SamvivaLivenessChallenge> challenges;
  final SamvivaLivenessConfig config;

  int _currentIndex = 0;
  final List<SamvivaLivenessChallenge> _completed = [];

  SamvivaLivenessEngine({
    required this.challenges,
    required this.config,
  }) : assert(challenges.isNotEmpty, 'At least one challenge is required');

  /// The challenge currently awaiting completion. Null when all done.
  SamvivaLivenessChallenge? get currentChallenge =>
      _currentIndex < challenges.length ? challenges[_currentIndex] : null;

  bool get isCompleted => _currentIndex >= challenges.length;

  List<SamvivaLivenessChallenge> get completedChallenges =>
      List.unmodifiable(_completed);

  int get completedCount => _completed.length;

  int get totalChallenges => challenges.length;

  /// Evaluates a single [Face] frame against the current challenge.
  ///
  /// Returns a [SamvivaLivenessChallengeUpdate] with the raw probability and whether the
  /// challenge passed. Returns null if all challenges are already completed.
  SamvivaLivenessChallengeUpdate? processFrame(Face face) {
    if (isCompleted) return null;

    final challenge = currentChallenge!;
    final double probability;
    final double threshold;
    final bool passed;

    switch (challenge) {
      case SamvivaLivenessChallenge.blink:
        final left = face.leftEyeOpenProbability ?? 1.0;
        final right = face.rightEyeOpenProbability ?? 1.0;
        // Average of both eyes; lower value = more closed
        probability = (left + right) / 2;
        threshold = config.blinkEyeClosedThreshold;
        passed = probability < threshold;

      case SamvivaLivenessChallenge.smile:
        probability = face.smilingProbability ?? 0.0;
        threshold = config.smileThreshold;
        passed = probability > threshold;

      case SamvivaLivenessChallenge.turnLeft:
        // Positive headEulerAngleY = head rotated to user's left
        final angle = face.headEulerAngleY ?? 0.0;
        probability = angle.abs();
        threshold = config.headTurnAngle;
        passed = angle > threshold;

      case SamvivaLivenessChallenge.turnRight:
        // Negative headEulerAngleY = head rotated to user's right
        final angle = face.headEulerAngleY ?? 0.0;
        probability = angle.abs();
        threshold = config.headTurnAngle;
        passed = angle < -threshold;
    }

    if (passed) {
      _completed.add(challenge);
      _currentIndex++;
    }

    return SamvivaLivenessChallengeUpdate(
      challenge: challenge,
      probability: probability,
      threshold: threshold,
      isPassed: passed,
    );
  }

  void reset() {
    _currentIndex = 0;
    _completed.clear();
  }
}
