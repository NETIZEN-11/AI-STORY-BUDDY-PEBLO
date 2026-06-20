/// Lifecycle states the TTS engine reports back to the UI.
///
/// Lives in the domain layer so widgets depend on the concept, not on the
/// concrete service module. This makes swapping `TtsService` for a remote
/// audio service a non-event at the widget layer.
enum TtsStatus { idle, loading, playing, completed, error }