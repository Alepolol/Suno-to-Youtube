import 'package:in_app_purchase/in_app_purchase.dart';

/// Reads Google Play's list of what this account owns.
///
/// true  = Play answered and the account has an active [productId] (a subscription,
///         or a one-time product like lifetime Pro).
/// false = Play answered clearly and it doesn't.
/// null  = no clear answer (offline, Play busy, an error). Callers must then
///         keep the last known Pro status, so a paying user never loses Pro
///         just because Play was slow or unreachable.
bool? ownsProduct({required IAPError? error, required Iterable<PurchaseDetails> owned, required String productId}) {
  if (error != null) return null;
  return owned.any((p) => p.productID == productId && p.status == PurchaseStatus.purchased);
}
