import 'dart:io';

import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  SpeechService._();

  static final SpeechService instance = SpeechService._();
  final SpeechToText _speechToText = SpeechToText();
  String? _lastInitError;

  bool get isListening => _speechToText.isListening;
  bool get isSupportedPlatform => !Platform.isWindows;
  String? get lastInitError => _lastInitError;

  String? get unsupportedReason {
    if (Platform.isWindows) {
      return 'El reconocimiento de voz en Windows presenta un fallo conocido del plugin. Usa Android/iOS para dictado o escribe manualmente.';
    }
    return null;
  }

  Future<bool> init() async {
    if (!isSupportedPlatform) {
      _lastInitError = unsupportedReason;
      return false;
    }

    try {
      final available = await _speechToText.initialize();
      if (!available) {
        _lastInitError =
            'No se pudo iniciar el reconocimiento de voz. Revisa el permiso de micrófono y que el motor de voz del dispositivo esté disponible.';
        return false;
      }
      _lastInitError = null;
      return true;
    } catch (e) {
      _lastInitError = e.toString();
      return false;
    }
  }

  Future<String> resolveBestSpanishLocale() async {
    final locales = await _speechToText.locales();
    if (locales.isEmpty) return 'es_ES';

    const preferred = ['es_ES', 'es_MX', 'es_US', 'es_AR'];

    for (final localeId in preferred) {
      if (locales.any((locale) => locale.localeId == localeId)) {
        return localeId;
      }
    }

    final genericSpanish = locales.where((locale) => locale.localeId.startsWith('es_')).toList();
    if (genericSpanish.isNotEmpty) {
      return genericSpanish.first.localeId;
    }

    return 'es_ES';
  }

  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    required void Function(bool isListening) onListeningStateChanged,
    required void Function(String message) onError,
    String? localeId,
  }) async {
    if (!isSupportedPlatform) {
      onListeningStateChanged(false);
      onError(unsupportedReason ?? 'Reconocimiento de voz no disponible en esta plataforma.');
      return;
    }

    final selectedLocale = localeId ?? await resolveBestSpanishLocale();
    onListeningStateChanged(true);

    try {
      await _speechToText.listen(
        localeId: selectedLocale,
        listenFor: const Duration(minutes: 30),
        pauseFor: const Duration(seconds: 30),
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
        ),
        onResult: (SpeechRecognitionResult result) {
          if (!result.finalResult) {
            onListeningStateChanged(true);
          }
          onResult(result.recognizedWords, result.finalResult);
        },
      );
    } catch (e) {
      onListeningStateChanged(false);
      onError(e.toString());
    }
  }

  Future<void> stopListening() {
    return _speechToText.stop();
  }
}
