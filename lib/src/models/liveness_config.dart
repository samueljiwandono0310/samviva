import 'package:flutter/foundation.dart';

/// Configuration for liveness detection thresholds and timeouts.
///
/// Each threshold maps directly to a Google ML Kit Face Detection probability.
/// Lower [blinkEyeClosedThreshold] or higher [smileThreshold] = stricter detection.
@immutable
class SamvivaLivenessConfig {
  /// Eye open probability must be **below** this value to count as a blink.
  ///
  /// ML Kit returns a value from 0.0 (fully closed) to 1.0 (fully open).
  /// Lowering this means the user must close their eyes more — harder to spoof.
  ///
  /// Range: 0.0 – 1.0 | Default: `0.3`
  final double blinkEyeClosedThreshold;

  /// Smile probability must be **above** this value to count as a smile.
  ///
  /// ML Kit returns a value from 0.0 (not smiling) to 1.0 (definitely smiling).
  /// Raising this means the user must smile more clearly.
  ///
  /// Range: 0.0 – 1.0 | Default: `0.75`
  final double smileThreshold;

  /// Head Euler Y angle (degrees) must **exceed** this value for a head turn.
  ///
  /// ML Kit returns the rotation angle of the head around the Y axis.
  /// Higher value = must turn head further.
  ///
  /// Default: `20.0`
  final double headTurnAngle;

  /// Maximum time allowed per challenge before the session fails.
  ///
  /// Default: `5 seconds`
  final Duration challengeTimeout;

  /// Maximum total time for the entire liveness session.
  ///
  /// Default: `30 seconds`
  final Duration totalTimeout;

  const SamvivaLivenessConfig({
    this.blinkEyeClosedThreshold = 0.3,
    this.smileThreshold = 0.75,
    this.headTurnAngle = 20.0,
    this.challengeTimeout = const Duration(seconds: 5),
    this.totalTimeout = const Duration(seconds: 30),
  })  : assert(
          blinkEyeClosedThreshold > 0 && blinkEyeClosedThreshold < 1,
          'blinkEyeClosedThreshold must be between 0.0 and 1.0',
        ),
        assert(
          smileThreshold > 0 && smileThreshold < 1,
          'smileThreshold must be between 0.0 and 1.0',
        ),
        assert(headTurnAngle > 0, 'headTurnAngle must be positive');
}
