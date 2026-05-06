import 'package:flutter/foundation.dart' show kIsWeb;

/// One ingress URL for all backend services.
///
/// Traefik fronts every Django microservice on the dev host (port 80 by
/// default) and routes by path prefix (`/api/users/...`, `/api/stores/...`,
/// `/api/posts/...`, `/api/deliveries/...`, `/api/payments/...`,
/// `/api/moderation/...`). Clients see one host.
///
/// Override with:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.42
///
/// Defaults:
///   - Web / desktop                → http://localhost
///   - Android emulator (no define) → http://10.0.2.2
///   - Physical device              → pass --dart-define with host LAN IP
///
/// The five per-service getters are kept so callers don't need to change.
/// They all resolve to the same base — Traefik does the routing.
class ApiConfig {
  static const String _override =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://localhost';
    return 'http://10.0.2.2';
  }

  static String get userServiceHost     => baseUrl;
  static String get storeServiceHost    => baseUrl;
  static String get deliveryServiceHost => baseUrl;
  static String get paymentServiceHost  => baseUrl;
  static String get socialServiceHost   => baseUrl;
}
