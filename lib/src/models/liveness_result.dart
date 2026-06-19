import 'dart:typed_data';
import 'liveness_challenge.dart';

/// Result returned when liveness detection succeeds.
class LivenessResult {
  /// All challenges that were completed in order.
  final List<LivenessChallenge> completedChallenges;

  /// Captured image of the user's face at the moment of completion (JPEG bytes).
  /// May be null if capturing failed.
  final Uint8List? capturedImage;

  /// UTC timestamp of when liveness was confirmed.
  final DateTime timestamp;

  const LivenessResult({
    required this.completedChallenges,
    this.capturedImage,
    required this.timestamp,
  });
}
