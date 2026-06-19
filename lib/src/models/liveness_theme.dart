import 'package:flutter/material.dart';

/// Controls all visual colors of [SamvivaLivenessView].
///
/// Pass a [SamvivaLivenessTheme] to [SamvivaLivenessView.theme] to match your brand.
///
/// ```dart
/// SamvivaLivenessView(
///   theme: SamvivaLivenessTheme(
///     activeColor: Color(0xFF6366F1),   // indigo arc + done steps
///     stepActiveColor: Colors.white,
///     overlayColor: Color(0xCC000000),
///   ),
///   ...
/// )
/// ```
@immutable
class SamvivaLivenessTheme {
  /// Primary accent color applied to:
  /// - Progress arc around the oval
  /// - Done step circle fill + border
  /// - Filled connector line between steps
  /// - Countdown number color
  final Color activeColor;

  /// Color used when a problem is detected (no face, session failure).
  final Color errorColor;

  /// Semi-transparent overlay color covering the area outside the face oval.
  final Color overlayColor;

  /// Fill + border color of the currently active (in-progress) step circle.
  /// Also used for active step label and glow effect.
  final Color stepActiveColor;

  /// Base color for pending (not yet reached) step circles.
  /// Applied at reduced opacity for fill and border.
  final Color stepPendingColor;

  /// Connector line color between steps that are not yet completed.
  final Color connectorIdleColor;

  const SamvivaLivenessTheme({
    this.activeColor = const Color(0xFF4ADE80),
    this.errorColor = const Color(0xFFF87171),
    this.overlayColor = const Color(0xBB000000),
    this.stepActiveColor = Colors.white,
    this.stepPendingColor = Colors.white,
    this.connectorIdleColor = Colors.white24,
  });
}
