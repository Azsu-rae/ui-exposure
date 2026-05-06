# ui_exposure

Flutter client for the Exposure marketplace backend.

## Backend ingress

The Django microservices (user, store, social, delivery, payment, moderation)
sit behind **Traefik**, which routes by URL path on **port 80**. The client
sees one host. Per-service base URLs were collapsed to a single
`API_BASE_URL`; the per-service getters in `lib/services/api_config.dart` all
resolve to the same value.

### Choosing a base URL

| Target                          | URL                       |
|---------------------------------|---------------------------|
| Web / desktop                   | `http://localhost`        |
| Android emulator (default)      | `http://10.0.2.2`         |
| iOS simulator                   | `http://localhost`        |
| Physical device on the same LAN | `http://<host-LAN-IP>`    |

Override with `--dart-define`:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.42
```

For a physical device, also add the device's resolved host to
`android/app/src/main/res/xml/network_security_config.xml` so cleartext is
permitted, and add a matching `NSExceptionDomains` entry in
`ios/Runner/Info.plist`. Cleartext is enabled **only** for the listed dev
hosts; production hosts must use TLS.

## Auth

JWT (RS256), issued by user_service. Lifetimes:

- access token: 5 min — kept in process memory only (`TokenStore.access`).
- refresh token: 1 day — encrypted on-device via `flutter_secure_storage`.

`ApiClient` (in `lib/services/api_client.dart`) attaches the bearer token to
every request except `/api/users/login/`, `/api/users/register/`, and
`/api/users/refresh/`. On a `401` it does a single-flight refresh and retries
the original request once. If refresh itself fails, tokens are cleared and
`ApiClient.onForcedLogout` fires (wired to `AuthProvider.logout` in
`main.dart`).

## Eventual-consistency UX

A few flows tolerate the async pipeline behind the backend:

- **Order → Delivery** is async. `OrderService.fetchDeliveryByOrder` retries
  for up to ~16s before surfacing an error; the tracking screen shows
  "Awaiting delivery dispatch" during that window.
- **Delivery updates** stream over SSE (`/api/deliveries/{id}/stream/`).
  On two consecutive transport failures the tracking screen falls back to
  `/status/` polling every 5s.
- **Post image moderation** is async. `Product.moderationStatus` carries
  `pending` / `approved` / `rejected` from the backend; the public feed only
  contains approved posts. Sellers should pull-to-refresh a few seconds
  after creating a post to pick up the verdict.
- **BUYER → SELLER** promotion is async — after activation the screen
  re-fetches `/api/profile/` (via `AuthProvider.restoreSession`) before
  revealing merchant UI.

## Run

```bash
flutter pub get
flutter run                                       # Android emulator → 10.0.2.2
flutter run -d chrome                             # Web → localhost
flutter run --dart-define=API_BASE_URL=http://192.168.1.42  # device on LAN
```
