import 'package:in_app_purchase/in_app_purchase.dart';

/// A Google Play problem in two parts: [plain] words for everyone, and
/// [detail], Google's own reason, shown small underneath so testers and
/// support emails can tell exactly what went wrong.
class PlayProblem {
  const PlayProblem(this.plain, [this.detail]);
  final String plain;
  final String? detail;

  /// Google Play itself is missing, signed out or blocked on this phone.
  static const notAvailable = PlayProblem(
    'Google Play isn\'t available on this phone right now. Make sure the Play Store app is installed, '
    'up to date and signed in, then try again.',
    'Google Play said: billing is not available on this device.',
  );

  /// Play answered, but sent no Pro plans for this account.
  static PlayProblem noPlans(String productId) => PlayProblem(
    'Google Play didn\'t send the Pro plans. Make sure you installed OptiRender from Google Play and are '
    'signed in to the Play Store, then try again.',
    'Google Play said: product "$productId" not found for this account.',
  );

  /// Turns Google's error into plain words, keeping Google's reason as the
  /// detail. Google puts its code (e.g. "BillingResponse.networkError")
  /// in the message and its own explanation in the details.
  static PlayProblem fromError(Object? e) {
    final raw = _raw(e);
    final detail = raw.isEmpty ? null : 'Google Play said: $raw';
    return PlayProblem(_plainFor(raw), detail);
  }

  static String _raw(Object? e) {
    if (e == null) return '';
    if (e is IAPError) {
      final parts = [e.code, e.message, if (e.details != null) '${e.details}']
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty && s != 'null')
          .toSet();
      return parts.join(' · ');
    }
    return '$e'.trim();
  }

  static String _plainFor(String raw) {
    bool has(String code) => raw.contains(code);
    if (has('networkError') || has('serviceUnavailable') || has('serviceDisconnected') || has('serviceTimeout')) {
      return 'Couldn\'t reach Google Play. Check your internet and try again.';
    }
    if (has('billingUnavailable')) {
      return 'Google Play can\'t take payments on this phone or account right now. Make sure the Play Store '
          'is up to date and signed in.';
    }
    if (has('itemUnavailable')) return 'This plan isn\'t available for your account or country right now.';
    if (has('itemAlreadyOwned')) return 'This Google account already has Pro. Tap "Restore purchase".';
    if (has('featureNotSupported')) return 'Your Play Store is too old for subscriptions. Update it and try again.';
    if (has('developerError')) {
      return 'Google Play turned the request down. That\'s a problem on our side: please email us the line below.';
    }
    return 'Google Play couldn\'t finish this. Please try again.';
  }
}
