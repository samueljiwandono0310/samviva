/// Reason why the liveness session failed.
enum LivenessFailureReason {
  timeout,
  challengeTimeout,
  cameraPermissionDenied,
  cameraError,
  unknown,
}

/// Failure details returned when liveness detection does not pass.
class LivenessFailure {
  final LivenessFailureReason reason;
  final String message;

  const LivenessFailure({
    required this.reason,
    required this.message,
  });

  factory LivenessFailure.timeout() => const LivenessFailure(
        reason: LivenessFailureReason.timeout,
        message: 'Liveness session timed out',
      );

  factory LivenessFailure.challengeTimeout(String challengeName) =>
      LivenessFailure(
        reason: LivenessFailureReason.challengeTimeout,
        message: 'Challenge "$challengeName" timed out',
      );

  factory LivenessFailure.cameraPermissionDenied() => const LivenessFailure(
        reason: LivenessFailureReason.cameraPermissionDenied,
        message: 'Camera permission denied',
      );

  factory LivenessFailure.cameraError(Object error) => LivenessFailure(
        reason: LivenessFailureReason.cameraError,
        message: 'Camera error: $error',
      );
}
