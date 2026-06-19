## 0.2.0

### Breaking changes

* All public class names now carry the `SamvivaLiveness` prefix for consistency with the package name:
  * `LivenessView` → `SamvivaLivenessView`
  * `LivenessConfig` → `SamvivaLivenessConfig`
  * `LivenessChallenge` → `SamvivaLivenessChallenge`
  * `LivenessResult` → `SamvivaLivenessResult`
  * `LivenessFailure` → `SamvivaLivenessFailure`
  * `LivenessFailureReason` → `SamvivaLivenessFailureReason`
  * `ChallengeUpdate` → `SamvivaLivenessChallengeUpdate`
  * `LivenessEngine` → `SamvivaLivenessEngine`
* `SamvivaLivenessView`: replaced separate `activeColor`, `overlayColor`, `titleStyle`, and `instructionStyle` parameters with `theme` (`SamvivaLivenessTheme`) and `textStyles` (`SamvivaLivenessTextStyles`)

### New features

* **`SamvivaLivenessTheme`** — group all color customization in one place:
  * `activeColor` — progress arc, done step circles, filled connectors, countdown number
  * `errorColor` — no-face detected and failure state
  * `overlayColor` — semi-transparent overlay outside the face oval
  * `stepActiveColor` — active step circle fill, border, glow, and label
  * `stepPendingColor` — pending step circle base color
  * `connectorIdleColor` — unfilled connector line between steps

* **`SamvivaLivenessLabels`** — override every user-visible string for localisation or custom copy:
  * Step circle labels: `blinkLabel`, `smileLabel`, `turnLeftLabel`, `turnRightLabel`
  * Bottom card instructions: `blinkInstruction`, `smileInstruction`, `turnLeftInstruction`, `turnRightInstruction`
  * State messages: `positionFaceText`, `noFaceText`, `holdStillText`, `successText`, `failureText`

* **`SamvivaLivenessTextStyles`** — override text styles for each text element:
  * `titleStyle` — title at the top of the screen
  * `instructionStyle` — instruction text in the bottom card
  * `stepLabelStyle` — label below each step circle (color still controlled by theme)
  * `countdownStyle` — large countdown number (color still controlled by theme)

* **`successCountdown`** — optional countdown (in seconds) shown after all challenges pass before `onSuccess` fires

* Polished UI: glassmorphism instruction card, progress arc, animated step indicator with connector lines, pulse animation, smooth color transitions

## 0.1.0

* Initial release
* Active liveness detection powered by Google ML Kit Face Detection
* Supported challenges: blink, smile, turn left, turn right
* Configurable probability thresholds per challenge
* Plug-and-play `LivenessView` widget with built-in camera preview and face overlay
