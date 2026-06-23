import 'package:flutter/foundation.dart';
import '../domain/entities/tts_status.dart';

/// Base interface for TTS services
abstract class BaseTtsService {
  ValueListenable<TtsStatus> get status;
  bool get isConfigured;
  Future<void> get ready;
  
  Future<void> speak(String text);
  Future<void> stop();
  Future<bool> setLocale(String? locale);
  Future<void> dispose();
}
