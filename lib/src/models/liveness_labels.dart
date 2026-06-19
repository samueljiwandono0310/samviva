import 'package:flutter/foundation.dart';

/// All user-visible strings shown by [SamvivaLivenessView].
///
/// Pass a [SamvivaLivenessLabels] to [SamvivaLivenessView.labels] to localise
/// or customise every piece of text without touching the widget internals.
///
/// ```dart
/// SamvivaLivenessView(
///   labels: SamvivaLivenessLabels(
///     blinkLabel: 'Kedip',
///     blinkInstruction: 'Kedipkan mata Anda',
///     noFaceText: 'Wajah tidak terdeteksi — posisikan wajah Anda',
///   ),
///   ...
/// )
/// ```
@immutable
class SamvivaLivenessLabels {
  // ── Step circle labels ─────────────────────────────────────────────────────

  /// Short label shown below the blink step circle. Default: `'Blink'`.
  final String blinkLabel;

  /// Short label shown below the smile step circle. Default: `'Smile'`.
  final String smileLabel;

  /// Short label shown below the turn-left step circle. Default: `'Left'`.
  final String turnLeftLabel;

  /// Short label shown below the turn-right step circle. Default: `'Right'`.
  final String turnRightLabel;

  // ── Challenge instruction texts ────────────────────────────────────────────

  /// Instruction shown in the bottom card during the blink challenge.
  final String blinkInstruction;

  /// Instruction shown in the bottom card during the smile challenge.
  final String smileInstruction;

  /// Instruction shown in the bottom card during the turn-left challenge.
  final String turnLeftInstruction;

  /// Instruction shown in the bottom card during the turn-right challenge.
  final String turnRightInstruction;

  // ── General UI strings ─────────────────────────────────────────────────────

  /// Shown when the camera is ready and waiting for the user to position their face.
  final String positionFaceText;

  /// Shown when no face is detected in the camera frame.
  final String noFaceText;

  /// Shown in the instruction card while the countdown is running.
  final String holdStillText;

  /// Shown after all challenges complete successfully.
  final String successText;

  /// Shown when the session fails (timeout, camera error, etc.).
  final String failureText;

  const SamvivaLivenessLabels({
    this.blinkLabel = 'Blink',
    this.smileLabel = 'Smile',
    this.turnLeftLabel = 'Left',
    this.turnRightLabel = 'Right',
    this.blinkInstruction = 'Blink your eyes',
    this.smileInstruction = 'Smile',
    this.turnLeftInstruction = 'Turn your head left',
    this.turnRightInstruction = 'Turn your head right',
    this.positionFaceText = 'Position your face in the oval',
    this.noFaceText = 'No face detected — center your face',
    this.holdStillText = 'Hold still…',
    this.successText = 'Verification complete!',
    this.failureText = 'Verification failed',
  });
}
