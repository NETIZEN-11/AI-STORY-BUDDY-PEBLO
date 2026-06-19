# Peblo Story Buddy — Android Gradle module

This folder is a placeholder for the generated `android/` directory that
`flutter create .` produces. Run the following to generate it after cloning:

```bash
flutter create --org com.peblo --platforms android .
```

Key adjustments once generated:
- Set `minSdkVersion 21` (covers the bulk of mid-range Android devices in India).
- Enable `multiDexEnabled true` in `app/build.gradle` for older 3 GB devices.
- Add TTS intent query (already in `AndroidManifest.xml` shipped with this repo).