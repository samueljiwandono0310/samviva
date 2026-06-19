/// Samviva — a Flutter liveness detection library powered by Google ML Kit.
///
/// Drop [SamvivaLivenessView] into any [Scaffold] body to instantly add
/// active liveness challenges (blink, smile, head turn) with configurable
/// probability thresholds, full UI customization, and built-in localisation
/// support.
library samviva;

export 'src/models/liveness_challenge.dart';
export 'src/models/liveness_config.dart';
export 'src/models/liveness_result.dart';
export 'src/models/challenge_update.dart';
export 'src/models/liveness_failure.dart';
export 'src/models/liveness_labels.dart';
export 'src/models/liveness_text_styles.dart';
export 'src/models/liveness_theme.dart';
export 'src/core/liveness_engine.dart';
export 'src/ui/liveness_view.dart';
