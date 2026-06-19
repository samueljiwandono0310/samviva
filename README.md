# samviva

A Flutter liveness detection library powered by **Google ML Kit Face Detection**. Verify that a user is physically present — not a photo, video, or mask — through configurable active face challenges.

---

## How It Works

Samviva uses [Google ML Kit Face Detection](https://developers.google.com/ml-kit/vision/face-detection) to analyze every camera frame in real-time. ML Kit returns **probability values** (0.0–1.0) for facial expressions and head pose. Samviva compares those values against your configured thresholds to determine whether a challenge is completed.

```
Camera frame → ML Kit Face Detection → Probability values → Threshold comparison → Challenge result
```

All processing happens **on-device** — no server, no network call.

---

## Supported Challenges

| Challenge | ML Kit Signal | Default Threshold |
|---|---|---|
| `blink` | Average of `leftEyeOpenProbability` + `rightEyeOpenProbability` | `< 0.3` (eyes must be 70%+ closed) |
| `smile` | `smilingProbability` | `> 0.75` (75%+ confident smile) |
| `turnLeft` | `headEulerAngleY` (positive = left) | `> 20.0°` |
| `turnRight` | `headEulerAngleY` (negative = right) | `< -20.0°` |

---

## Probability Thresholds Explained

This is the core concept behind samviva's accuracy. Each ML Kit signal is a float between **0.0** and **1.0**.

### Blink — `blinkEyeClosedThreshold`

ML Kit reports `eyeOpenProbability`: `1.0` means fully open, `0.0` means fully closed.

Samviva detects a blink when the **average eye open probability drops below** `blinkEyeClosedThreshold`.

```dart
// Eye open probability: 0.12 → average < 0.3 → blink detected ✓
blinkEyeClosedThreshold: 0.3  // default — eyes must close ~70%
blinkEyeClosedThreshold: 0.1  // strict   — eyes must close ~90% (harder to spoof)
blinkEyeClosedThreshold: 0.5  // relaxed  — any half-blink counts
```

**Lower = stricter.** A lower threshold requires a more definitive eye closure.

### Smile — `smileThreshold`

ML Kit reports `smilingProbability`: `1.0` means definitely smiling, `0.0` means not smiling.

Samviva detects a smile when this value **rises above** `smileThreshold`.

```dart
smileThreshold: 0.75  // default — must be clearly smiling
smileThreshold: 0.90  // strict  — must be broadly smiling
smileThreshold: 0.50  // relaxed — any hint of a smile counts
```

**Higher = stricter.**

### Head Turn — `headTurnAngle`

ML Kit reports `headEulerAngleY`: the rotation of the head around the vertical axis in degrees.
- Positive values → head turned to the **left**
- Negative values → head turned to the **right**

Samviva detects a turn when the absolute angle **exceeds** `headTurnAngle`.

```dart
headTurnAngle: 20.0  // default — 20° rotation required
headTurnAngle: 30.0  // strict  — must turn head further
headTurnAngle: 10.0  // relaxed — slight turn counts
```

**Higher = stricter.**

---

## Installation

### 1. Add dependency

```yaml
# pubspec.yaml
dependencies:
  samviva: ^0.1.0
```

Then run:

```bash
flutter pub get
```

### 2. Android setup

In `android/app/build.gradle`, set minimum SDK to 21:

```gradle
android {
    defaultConfig {
        minSdkVersion 21
    }
}
```

In `android/app/src/main/AndroidManifest.xml`, add camera permission:

```xml
<manifest>
    <uses-permission android:name="android.permission.CAMERA" />
    ...
</manifest>
```

### 3. iOS setup

In `ios/Runner/Info.plist`, add camera usage description:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera is required for liveness verification.</string>
```

In `ios/Podfile`, ensure the minimum iOS version is 13.0:

```ruby
platform :ios, '13.0'
```

---

## Quick Start

```dart
import 'package:samviva/samviva.dart';

Scaffold(
  body: LivenessView(
    challenges: const [
      LivenessChallenge.blink,
      LivenessChallenge.smile,
    ],
    onSuccess: (LivenessResult result) {
      print('Liveness passed!');
      print('Captured image bytes: ${result.capturedImage?.length}');
    },
    onFailure: (LivenessFailure failure) {
      print('Failed: ${failure.message}');
    },
  ),
);
```

---

## Full Configuration

```dart
LivenessView(
  // Challenge sequence — completed in order
  challenges: const [
    LivenessChallenge.blink,
    LivenessChallenge.smile,
    LivenessChallenge.turnLeft,
    LivenessChallenge.turnRight,
  ],

  // Probability threshold and timeout configuration
  config: const LivenessConfig(
    blinkEyeClosedThreshold: 0.3,           // lower = stricter blink
    smileThreshold: 0.75,                   // higher = stricter smile
    headTurnAngle: 20.0,                    // higher = must turn further
    challengeTimeout: Duration(seconds: 5), // per-challenge timeout
    totalTimeout: Duration(seconds: 30),    // whole session timeout
  ),

  // Called once when all challenges pass
  onSuccess: (LivenessResult result) {
    result.completedChallenges; // List<LivenessChallenge>
    result.capturedImage;       // Uint8List? (JPEG of face at completion)
    result.timestamp;           // DateTime (UTC)
  },

  // Called if session fails for any reason
  onFailure: (LivenessFailure failure) {
    failure.reason;   // LivenessFailureReason enum
    failure.message;  // Human-readable description
  },

  // Optional: receive raw ML Kit probability every frame
  onChallengeUpdate: (ChallengeUpdate update) {
    update.challenge;    // current LivenessChallenge
    update.probability;  // raw value from ML Kit
    update.threshold;    // configured threshold
    update.isPassed;     // whether threshold was crossed
  },

  // Visual customization
  overlayColor: const Color(0xCC000000), // overlay around face oval
  instructionStyle: const TextStyle(     // challenge instruction text
    color: Colors.white,
    fontSize: 18,
    fontWeight: FontWeight.bold,
  ),
)
```

---

## API Reference

### `LivenessView`

The main widget. Place it anywhere — typically as the full `Scaffold` body.

| Parameter | Type | Required | Description |
|---|---|---|---|
| `challenges` | `List<LivenessChallenge>` | ✓ | Ordered list of challenges to complete |
| `onSuccess` | `void Function(LivenessResult)` | ✓ | Fires when all challenges pass |
| `onFailure` | `void Function(LivenessFailure)` | ✓ | Fires on timeout or camera error |
| `config` | `LivenessConfig` | | Thresholds and timeouts (see below) |
| `onChallengeUpdate` | `void Function(ChallengeUpdate)?` | | Per-frame probability data |
| `overlayColor` | `Color` | | Overlay color (default: 80% black) |
| `instructionStyle` | `TextStyle?` | | Custom instruction text style |

### `LivenessConfig`

| Parameter | Type | Default | Description |
|---|---|---|---|
| `blinkEyeClosedThreshold` | `double` | `0.3` | Eye open prob must be below this for blink |
| `smileThreshold` | `double` | `0.75` | Smile prob must be above this for smile |
| `headTurnAngle` | `double` | `20.0` | Euler Y degrees required for head turn |
| `challengeTimeout` | `Duration` | `5s` | Max time per challenge |
| `totalTimeout` | `Duration` | `30s` | Max time for entire session |

### `LivenessResult`

| Field | Type | Description |
|---|---|---|
| `completedChallenges` | `List<LivenessChallenge>` | All challenges completed |
| `capturedImage` | `Uint8List?` | JPEG face image at completion |
| `timestamp` | `DateTime` | UTC time of completion |

### `LivenessFailure`

| Field | Type | Description |
|---|---|---|
| `reason` | `LivenessFailureReason` | Enum: `timeout`, `challengeTimeout`, `cameraPermissionDenied`, `cameraError`, `unknown` |
| `message` | `String` | Human-readable description |

### `ChallengeUpdate`

| Field | Type | Description |
|---|---|---|
| `challenge` | `LivenessChallenge` | Challenge being evaluated |
| `probability` | `double` | Raw ML Kit value (0.0–1.0, or degrees for head turn) |
| `threshold` | `double` | Configured threshold |
| `isPassed` | `bool` | Whether threshold was crossed |

---

## Tuning Thresholds

Use `onChallengeUpdate` to log raw probabilities during development:

```dart
onChallengeUpdate: (update) {
  debugPrint(
    '${update.challenge.name}: '
    'prob=${update.probability.toStringAsFixed(2)} '
    'threshold=${update.threshold}',
  );
},
```

**Sample output:**
```
blink: prob=0.08 threshold=0.3    ← passed (0.08 < 0.3)
smile: prob=0.82 threshold=0.75   ← passed (0.82 > 0.75)
turnLeft: prob=23.4 threshold=20.0 ← passed (23.4° > 20°)
```

Adjust thresholds based on your real-world data:
- **High-security KYC**: `blinkEyeClosedThreshold: 0.1`, `smileThreshold: 0.9`, `headTurnAngle: 30`
- **Standard app login**: `blinkEyeClosedThreshold: 0.3`, `smileThreshold: 0.75`, `headTurnAngle: 20`
- **Accessibility-friendly**: `blinkEyeClosedThreshold: 0.5`, `smileThreshold: 0.6`, `headTurnAngle: 15`

---

## Powered By

- [Google ML Kit Face Detection](https://developers.google.com/ml-kit/vision/face-detection) — on-device face classification and head pose estimation
- [camera](https://pub.dev/packages/camera) — Flutter camera access and image streaming

---

## License

MIT
