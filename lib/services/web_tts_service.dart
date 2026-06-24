import 'dart:async';
import 'dart:js' as js;
import 'package:flutter/foundation.dart';

import '../core/logging/app_logger.dart';
import '../domain/entities/tts_status.dart';
import 'base_tts_service.dart';

/// Web-specific TTS service using browser's Web Speech API directly.
/// This bypasses flutter_tts which has limited web support.
class WebTtsService implements BaseTtsService {
  WebTtsService();

  ValueNotifier<TtsStatus>? _status;
  bool _disposed = false;
  bool _isSpeaking = false;

  @override
  ValueListenable<TtsStatus> get status {
    _status ??= ValueNotifier<TtsStatus>(TtsStatus.idle);
    return _status!;
  }

  @override
  bool get isConfigured => kIsWeb;

  @override
  Future<void> get ready async {
    if (!kIsWeb) {
      throw Exception('WebTtsService is only for web platform');
    }
    // Check if Web Speech API is available
    if (!_isWebSpeechAvailable()) {
      AppLogger.warn('WebTtsService', 'Web Speech API not available');
      throw Exception('Web Speech API not supported in this browser');
    }
    AppLogger.info('WebTtsService', 'Web Speech API initialized');
  }

  bool _isWebSpeechAvailable() {
    try {
      return js.context.hasProperty('speechSynthesis');
    } catch (e) {
      return false;
    }
  }

  @override
  Future<void> speak(String text) async {
    if (_disposed) return;
    if (!_isWebSpeechAvailable()) {
      _updateStatus(TtsStatus.error);
      throw Exception('Web Speech API not available');
    }

    try {
      // Stop any ongoing speech
      await stop();

      _updateStatus(TtsStatus.loading);
      
      // Wait a bit for the status to update
      await Future.delayed(const Duration(milliseconds: 100));

      // Create speech synthesis utterance
      _isSpeaking = true;
      _updateStatus(TtsStatus.playing);

      // Clear previous flags
      js.context['ttsCompleted'] = false;
      js.context['ttsError'] = null;

      // Use JS interop to call Web Speech API with proper voice loading
      js.context.callMethod('eval', ['''
        (function() {
          // Ensure voices are loaded
          function speakWithVoices() {
            var utterance = new SpeechSynthesisUtterance("${_escapeJs(text)}");
            utterance.rate = 0.8;
            utterance.pitch = 1.0;
            utterance.volume = 1.0;
            
            // Get available voices
            var voices = window.speechSynthesis.getVoices();
            console.log('Available voices:', voices.length);
            
            // Try to find appropriate voice based on current language
            // For now, let browser choose default voice
            
            utterance.onstart = function() {
              console.log('Speech started');
              window.ttsCompleted = false;
            };
            
            utterance.onend = function() {
              console.log('Speech ended normally');
              window.ttsCompleted = true;
            };
            
            utterance.onerror = function(event) {
              console.error('Speech error:', event.error);
              window.ttsError = event.error;
              // If error is not 'interrupted', consider it completed
              if (event.error !== 'interrupted') {
                window.ttsCompleted = true;
              }
            };
            
            console.log('Calling speechSynthesis.speak()');
            window.speechSynthesis.speak(utterance);
          }
          
          // Check if voices are already loaded
          var voices = window.speechSynthesis.getVoices();
          if (voices.length > 0) {
            speakWithVoices();
          } else {
            // Wait for voices to load
            window.speechSynthesis.onvoiceschanged = function() {
              console.log('Voices loaded');
              speakWithVoices();
            };
            // Trigger voice loading
            window.speechSynthesis.getVoices();
          }
        })();
      ''']);

      AppLogger.info('WebTtsService', 'Started speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...');

      // Poll for completion
      var attempts = 0;
      const maxAttempts = 600; // 60 seconds max (increased for longer stories)
      while (attempts < maxAttempts && !_disposed) {
        await Future.delayed(const Duration(milliseconds: 100));
        
        try {
          final completed = js.context['ttsCompleted'];
          final error = js.context['ttsError'];
          
          if (error != null && error.toString() != 'interrupted') {
            AppLogger.error('WebTtsService', 'Speech error: $error');
            _updateStatus(TtsStatus.error);
            _isSpeaking = false;
            return;
          }
          
          if (completed == true) {
            AppLogger.info('WebTtsService', 'Speech completed after ${attempts * 100}ms');
            _updateStatus(TtsStatus.completed);
            _isSpeaking = false;
            return;
          }
        } catch (e) {
          AppLogger.warn('WebTtsService', 'Error checking status: $e');
        }
        
        attempts++;
      }

      // Timeout
      if (attempts >= maxAttempts) {
        AppLogger.warn('WebTtsService', 'Speech timeout after 60s');
        _updateStatus(TtsStatus.completed);
      }
      
      _isSpeaking = false;
    } catch (e, st) {
      AppLogger.error('WebTtsService', 'Speak failed', e, st);
      _updateStatus(TtsStatus.error);
      _isSpeaking = false;
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    
    try {
      if (_isWebSpeechAvailable()) {
        js.context.callMethod('eval', ['''
          window.speechSynthesis.cancel();
        ''']);
        _isSpeaking = false;
        _updateStatus(TtsStatus.idle);
        AppLogger.info('WebTtsService', 'Speech stopped');
      }
    } catch (e) {
      AppLogger.warn('WebTtsService', 'Stop failed: $e');
    }
  }

  @override
  Future<bool> setLocale(String? locale) async {
    // Web Speech API will use browser's default voice
    // We can't reliably set locale, but we'll try to find a matching voice
    AppLogger.info('WebTtsService', 'Locale change requested: $locale');
    return true;
  }

  void _updateStatus(TtsStatus newStatus) {
    if (_disposed) return;
    
    final statusNotifier = _status;
    if (statusNotifier != null) {
      scheduleMicrotask(() {
        if (!_disposed) {
          statusNotifier.value = newStatus;
        }
      });
    }
  }

  String _escapeJs(String text) {
    return text
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll("'", "\\'")
        .replaceAll('\n', '\\n')
        .replaceAll('\r', '\\r');
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    
    await stop();
    
    final statusNotifier = _status;
    _status = null;
    statusNotifier?.dispose();
  }
}
