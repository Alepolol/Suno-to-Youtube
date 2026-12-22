/// Firebase keys for the usage counter (see services/usage.dart).
///
/// Empty means the counter is switched off and the app sends nothing.
/// Fill these in from Firebase console > Project settings > Your apps
/// (the Android app). They are not secret: they only identify the project.
class AnalyticsKeys {
  static const apiKey = '';
  static const appId = '';
  static const senderId = '';
  static const projectId = '';

  static bool get ready => apiKey.isNotEmpty && appId.isNotEmpty && senderId.isNotEmpty && projectId.isNotEmpty;
}
