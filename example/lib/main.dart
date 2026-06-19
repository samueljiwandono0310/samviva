import 'package:flutter/material.dart';
import 'package:samviva/samviva.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Samviva Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Samviva Demo')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LivenessScreen()),
          ),
          child: const Text('Start Liveness Check'),
        ),
      ),
    );
  }
}

class LivenessScreen extends StatelessWidget {
  const LivenessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LivenessView(
        challenges: const [
          LivenessChallenge.blink,
          LivenessChallenge.smile,
          LivenessChallenge.turnLeft,
        ],
        // --- Threshold configuration ---
        // Lower blinkEyeClosedThreshold = eyes must close more = stricter
        // Higher smileThreshold         = must smile more clearly = stricter
        // Higher headTurnAngle          = must turn head further = stricter
        config: const LivenessConfig(
          blinkEyeClosedThreshold: 0.3,
          smileThreshold: 0.75,
          headTurnAngle: 20.0,
          challengeTimeout: Duration(seconds: 5),
          totalTimeout: Duration(seconds: 30),
        ),
        onSuccess: (LivenessResult result) {
          Navigator.pop(context);
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Liveness Passed ✓'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Completed: ${result.completedChallenges.map((c) => c.name).join(', ')}',
                  ),
                  Text('Time: ${result.timestamp}'),
                  if (result.capturedImage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Image.memory(result.capturedImage!, height: 160),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        },
        onFailure: (LivenessFailure failure) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed: ${failure.message}'),
              backgroundColor: Colors.red,
            ),
          );
        },
        // Optional: monitor raw probabilities per frame
        onChallengeUpdate: (ChallengeUpdate update) {
          debugPrint(
            '[samviva] ${update.challenge.name} '
            '— prob: ${update.probability.toStringAsFixed(2)} '
            '/ threshold: ${update.threshold} '
            '— passed: ${update.isPassed}',
          );
        },
      ),
    );
  }
}
