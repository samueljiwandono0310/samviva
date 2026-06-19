/// Reason why the liveness session failed.
enum SamvivaLivenessFailureReason {
  timeout,
  challengeTimeout,
  cameraPermissionDenied,
  cameraError,
  unknown,
}

/// Failure details returned when liveness detection does not pass.
class SamvivaLivenessFailure {
  final SamvivaLivenessFailureReason reason;
  final String message;

  const SamvivaLivenessFailure({
    required this.reason,
    required this.message,
  });

  factory SamvivaLivenessFailure.timeout() => const SamvivaLivenessFailure(
        reason: SamvivaLivenessFailureReason.timeout,
        message: 'Liveness session timed out',
      );

  factory SamvivaLivenessFailure.challengeTimeout(String challengeName) =>
      SamvivaLivenessFailure(
        reason: SamvivaLivenessFailureReason.challengeTimeout,
        message: 'Challenge "$challengeName" timed out',
      );

  factory SamvivaLivenessFailure.cameraPermissionDenied() =>
      const SamvivaLivenessFailure(
        reason: SamvivaLivenessFailureReason.cameraPermissionDenied,
        message: 'Camera permission denied',
      );

  factory SamvivaLivenessFailure.cameraError(Object error) =>
      SamvivaLivenessFailure(
        reason: SamvivaLivenessFailureReason.cameraError,
        message: 'Camera error: $error',
      );
}
