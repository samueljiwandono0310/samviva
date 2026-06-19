import 'liveness_challenge.dart';

/// Real-time update emitted for every camera frame during a challenge.
class ChallengeUpdate {
  /// The challenge currently being evaluated.
  final LivenessChallenge challenge;

  /// Raw probability value returned by Google ML Kit (0.0 – 1.0).
  ///
  /// For [LivenessChallenge.blink]: average eye open probability (lower = more closed).
  /// For [LivenessChallenge.smile]: smile probability (higher = more confident smile).
  /// For head turns: absolute Euler Y angle in degrees.
  final double probability;

  /// The configured threshold this challenge is measured against.
  final double threshold;

  /// Whether [probability] crossed [threshold] — challenge passed.
  final bool isPassed;

  const ChallengeUpdate({
    required this.challenge,
    required this.probability,
    required this.threshold,
    required this.isPassed,
  });
}
