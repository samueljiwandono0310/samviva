enum LivenessChallenge {
  blink,
  smile,
  turnLeft,
  turnRight,
}

extension LivenessChallengeX on LivenessChallenge {
  String get instruction => switch (this) {
        LivenessChallenge.blink => 'Blink your eyes',
        LivenessChallenge.smile => 'Smile',
        LivenessChallenge.turnLeft => 'Turn your head left',
        LivenessChallenge.turnRight => 'Turn your head right',
      };
}
