/// Sentinel used inside [StoryFlowState.errorMessage] so we don't bake
/// UI strings into the controller. The screen resolves it to a real
/// [AppLocalizations] string in the build method.
///
/// BUG-042 fix: lives in its own module so consumers don't have to
/// import the controller to read the sentinel.
const String kFriendlyErrorKey = '__friendly_error__';

/// Sentinel for a slow / timed-out story load (BUG-006 fix).
const String kStoryTimeoutKey = '__story_timeout__';
