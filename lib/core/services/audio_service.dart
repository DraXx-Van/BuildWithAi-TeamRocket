import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class AudioService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  
  // Callback for when transcription is updated
  final Function(String) onResult;
  // Callback for when recognition status changes
  final Function(bool) onStatusChanged;

  AudioService({
    required this.onResult,
    required this.onStatusChanged,
  });

  Future<bool> initialize() async {
    try {
      _isAvailable = await _speech.initialize(
        onStatus: (status) {
          if (status == 'listening') onStatusChanged(true);
          if (status == 'notListening' || status == 'done') onStatusChanged(false);
        },
        onError: (error) => debugPrint('Error: $error'),
      );
      return _isAvailable;
    } catch (e) {
      debugPrint('Speech initialization failed: $e');
      return false;
    }
  }

  /// Starts listening for speech.
  /// Should be called when the PTT button is pressed.
  Future<void> startListening() async {
    if (_speech.isListening) return;
    if (_isAvailable) {
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords);
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
      );
    }
  }

  /// Stops listening for speech.
  /// Should be called when the PTT button is released.
  Future<void> stopListening() async {
    await _speech.stop();
  }

  bool get isListening => _speech.isListening;
}
