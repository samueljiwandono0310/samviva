import 'package:flutter/material.dart';

/// Text style overrides for every piece of text shown by [SamvivaLivenessView].
///
/// All fields are optional — unset fields fall back to the widget's built-in defaults.
///
/// ```dart
/// SamvivaLivenessView(
///   textStyles: SamvivaLivenessTextStyles(
///     titleStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
///     instructionStyle: TextStyle(fontSize: 14, color: Colors.white),
///     stepLabelStyle: TextStyle(fontSize: 11, letterSpacing: 0.5),
///     countdownStyle: TextStyle(fontSize: 80, fontWeight: FontWeight.w900),
///   ),
///   ...
/// )
/// ```
@immutable
class SamvivaLivenessTextStyles {
  /// Style for the title shown at the top of the screen.
  ///
  /// Default: white, 15px, semibold, with a subtle shadow.
  final TextStyle? titleStyle;

  /// Style for the instruction text inside the bottom card.
  ///
  /// Default: white, 15px, semibold, with a subtle shadow.
  final TextStyle? instructionStyle;

  /// Style for the short label rendered below each step circle (e.g. "Blink").
  ///
  /// Color is ignored when set here — the widget applies active/done/pending
  /// colors from [SamvivaLivenessTheme] automatically. Use this for font
  /// size, weight, letter spacing, etc.
  ///
  /// Default: 10px, weight varies by step state.
  final TextStyle? stepLabelStyle;

  /// Style for the large countdown number shown after all challenges pass.
  ///
  /// Default: 96px, black, weight 900.
  final TextStyle? countdownStyle;

  const SamvivaLivenessTextStyles({
    this.titleStyle,
    this.instructionStyle,
    this.stepLabelStyle,
    this.countdownStyle,
  });
}
