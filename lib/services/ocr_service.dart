import 'dart:typed_data';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart' show InputImage;

import 'dart:io';

import 'package:flutter/foundation.dart';

import '../screens/scan_page.dart';
import 'api_service.dart';

class OcrService {
  // bytes: image bytes; path: temporary path (may be used when available)
  static Future<Map<String, dynamic>> processImage({
    required Uint8List bytes,
    required String path,
    required ScanMode mode,
    String countryCode = 'ES',
  }) async {
    // Create InputImage from file path (image_picker provides a file path)
    final inputImage = InputImage.fromFilePath(path);
    // Debug
    // ignore: avoid_print
    print(
      'OcrService: processImage path=$path mode=$mode bytes=${bytes.length}',
    );

    if (mode == ScanMode.id) {
      final textRecognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      try {
        final RecognizedText recognised = await textRecognizer.processImage(
          inputImage,
        );
        final fullText = recognised.text;
        // ignore: avoid_print
        print('OcrService: recognized text length=${fullText.length}');
        // ignore: avoid_print
        print(
          'OcrService: recognized text="${fullText.replaceAll('\n', '\\n')}"',
        );
        // Try to fetch remote parsing rules for country
        Map<String, dynamic>? rules;
        try {
          rules = await ApiService.fetchParsingRules(countryCode);
        } catch (_) {
          rules = null;
        }

        // If remote rules present, apply them; otherwise use built-in ES parser
        if (rules != null && rules.isNotEmpty) {
          final Map<String, dynamic> out = {
            'type': 'id',
            'rawText': fullText,
            'parser': 'remote',
            'country': countryCode,
          };
          // Apply regex rules if provided
          if (rules.containsKey('id_regex')) {
            try {
              final reg = RegExp(rules['id_regex']);
              final m = reg.firstMatch(fullText);
              if (m != null) {
                out['number'] = m.groupCount >= 1 ? m.group(0) : m.group(0);
              }
            } catch (_) {}
          }
          if (rules.containsKey('name_regex')) {
            try {
              final reg = RegExp(rules['name_regex']);
              final m = reg.firstMatch(fullText);
              if (m != null) {
                out['name'] = m.groupCount >= 1
                    ? m.group(1) ?? m.group(0)
                    : m.group(0);
              }
            } catch (_) {}
          }
          if (rules.containsKey('dob_regex')) {
            try {
              final reg = RegExp(rules['dob_regex']);
              final m = reg.firstMatch(fullText);
              if (m != null) out['dob'] = m.group(0);
            } catch (_) {}
          }
          return out;
        }

        // Built-in Spain parser
        final lines = fullText
            .split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
        String? number;
        String? name;
        String? dob;

        // DNI: 7-8 digits + letter, NIE: [XYZ] + 7-8 digits + letter
        final dniReg = RegExp(r"\b(\d{7,8}[A-Z])\b", caseSensitive: false);
        final nieReg = RegExp(r"\b[XYZ]\d{7,8}[A-Z]\b", caseSensitive: false);
        for (final l in lines) {
          final m1 = dniReg.firstMatch(l.replaceAll(' ', ''));
          final m2 = nieReg.firstMatch(l.replaceAll(' ', ''));
          if (m1 != null && number == null) number = m1.group(0);
          if (m2 != null && number == null) number = m2.group(0);

          if (dob == null) {
            final dobReg = RegExp(r"\b(\d{2}[\./-]\d{2}[\./-]\d{2,4})\b");
            final md = dobReg.firstMatch(l);
            if (md != null) dob = md.group(0);
          }
        }

        // Name heuristics: look for lines with letters and (two words) and not numeric
        for (final l in lines.reversed) {
          if (!RegExp(r"\d").hasMatch(l) &&
              RegExp(r"[A-Za-zÀ-ÖØ-öø-ÿ]+\s+[A-Za-zÀ-ÖØ-öø-ÿ]+").hasMatch(l)) {
            name = l;
            break;
          }
        }

        return {
          'type': 'id',
          'rawText': fullText,
          'parser': 'builtin_ES',
          'country': countryCode,
          'name': name,
          'number': number,
          'dob': dob,
        };
      } catch (e, st) {
        await textRecognizer.close();
        // ignore: avoid_print
        print('OcrService: error during text recognition: $e\n$st');
        return {'error': 'text_recognition_failed', 'message': e.toString()};
      } finally {
        try {
          await textRecognizer.close();
        } catch (_) {}
      }
    } else {
      final options = FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
      );
      final detector = FaceDetector(options: options);
      try {
        final List<Face> faces = await detector.processImage(inputImage);
        final faceCount = faces.length;
        final boxes = faces.map((f) => f.boundingBox.toString()).toList();
        // ignore: avoid_print
        print('OcrService: faces detected=$faceCount');
        return {'type': 'face', 'faceCount': faceCount, 'boxes': boxes};
      } catch (e, st) {
        // ignore: avoid_print
        print('OcrService: face detection error: $e\n$st');
        return {'error': 'face_detection_failed', 'message': e.toString()};
      } finally {
        try {
          await detector.close();
        } catch (_) {}
      }
    }
  }
}
