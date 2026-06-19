enum SamvivaLivenessChallenge {
  blink,
  smile,
  turnLeft,
  turnRight,
}

extension SamvivaLivenessChallengeX on SamvivaLivenessChallenge {
  String get instruction => switch (this) {
        SamvivaLivenessChallenge.blink => 'Blink your eyes',
        SamvivaLivenessChallenge.smile => 'Smile',
        SamvivaLivenessChallenge.turnLeft => 'Turn your head left',
        SamvivaLivenessChallenge.turnRight => 'Turn your head right',
      };
}
