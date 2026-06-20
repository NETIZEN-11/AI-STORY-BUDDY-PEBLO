/// Domain-level failures for the story buddy feature.
sealed class StoryFailure implements Exception {
  final String message;
  const StoryFailure(this.message);

  @override
  String toString() => message;
}

/// TTS engine failed to initialize or speak.
class TtsFailure extends StoryFailure {
  const TtsFailure([super.message = 'Text-to-speech failed.']);
}

/// The device does not support TTS.
class TtsUnsupported extends StoryFailure {
  const TtsUnsupported([super.message = 'TTS is not supported on this device.']);
}

/// A network or remote-audio failure (reserved for future ElevenLabs etc.).
class NetworkFailure extends StoryFailure {
  const NetworkFailure([super.message = 'Network is unavailable.']);
}
