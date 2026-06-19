import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Wraps [FaceDetector] from Google ML Kit and converts [CameraImage] frames
/// into [InputImage] for processing.
class MlKitFaceAnalyzer {
  final FaceDetector _detector;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  MlKitFaceAnalyzer()
      : _detector = FaceDetector(
          options: FaceDetectorOptions(
            enableClassification:
                true, // enables smilingProbability + eyeOpenProbability
            performanceMode: FaceDetectorMode.fast,
            minFaceSize: 0.15,
          ),
        );

  /// Runs face detection on the given [InputImage].
  Future<List<Face>> processImage(InputImage inputImage) {
    return _detector.processImage(inputImage);
  }

  /// Converts a raw [CameraImage] from the camera stream into an [InputImage]
  /// suitable for ML Kit.
  ///
  /// Returns null if the platform or format is unsupported.
  InputImage? buildInputImage({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) {
    final rotation = _getRotation(camera, deviceOrientation);
    if (rotation == null) return null;

    if (Platform.isAndroid) {
      // Camera plugin configured with ImageFormatGroup.nv21 — single plane
      if (image.planes.isEmpty) return null;
      return InputImage.fromBytes(
        bytes: image.planes[0].bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );
    } else if (Platform.isIOS) {
      // Camera plugin configured with ImageFormatGroup.bgra8888 — single plane
      if (image.planes.isEmpty) return null;
      return InputImage.fromBytes(
        bytes: image.planes[0].bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.bgra8888,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );
    }

    return null;
  }

  InputImageRotation? _getRotation(
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    final sensorOrientation = camera.sensorOrientation;

    if (Platform.isIOS) {
      return InputImageRotationValue.fromRawValue(sensorOrientation);
    }

    var compensation = _orientations[deviceOrientation];
    if (compensation == null) return null;

    if (camera.lensDirection == CameraLensDirection.front) {
      compensation = (sensorOrientation + compensation) % 360;
    } else {
      compensation = (sensorOrientation - compensation + 360) % 360;
    }

    return InputImageRotationValue.fromRawValue(compensation);
  }

  void dispose() => _detector.close();
}
