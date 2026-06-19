import 'liveness_challenge.dart';

/// Real-time update emitted for every camera frame during a challenge.
class SamvivaLivenessChallengeUpdate {
  /// The challenge currently being evaluated.
  final SamvivaLivenessChallenge challenge;

  /// Raw probability value returned by Google ML Kit (0.0 – 1.0).
  ///
  /// For [SamvivaLivenessChallenge.blink]: average eye open probability (lower = more closed).
  /// For [SamvivaLivenessChallenge.smile]: smile probability (higher = more confident smile).
  /// For head turns: absolute Euler Y angle in degrees.
  final double probability;

  /// The configured threshold this challenge is measured against.
  final double threshold;

  /// Whether [probability] crossed [threshold] — challenge passed.
  final bool isPassed;

  const SamvivaLivenessChallengeUpdate({
    required this.challenge,
    required this.probability,
    required this.threshold,
    required this.isPassed,
  });
}
