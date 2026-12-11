# Meet ilovasi: xodim login'i va uchrashuv yaratish — amalga oshirish rejasi

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** macOS/Windows Meet ilovasida xodim Keycloak orqali tizim brauzerida kiradi, uchrashuv yaratadi, havolani oladi va o‘z serverimizdagi havolaga xodim sifatida kiradi.

**Architecture:** `lib/features/auth/data` da kichik OIDC client (discovery, PKCE S256, `127.0.0.1` loopback callback, token/refresh/logout). `lib/services/auth_service.dart` — yagona sessiya (refresh token secure storage'da, access token xotirada, yagona yangilash). `JoinApi` ixtiyoriy access token beruvchi oladi — faqat o‘z serverimiz uchun. `lib/features/meetings` — yaratish API/controller/dialog. `MeetPage` tepasida desktop uchun app bar.

**Tech Stack:** Flutter, Riverpod 3 (`@riverpod`), dio, appgen storage (`@LocalStorage` + `@secure`), `dart:io` `HttpServer`, `url_launcher`, `crypto` (PKCE uchun SHA-256).

**Spec:** `docs/superpowers/specs/2026-12-11-meet-app-login-design.md`

## Global Constraints

* Ilova parolni hech qachon ko‘rmaydi: faqat tizim brauzeri (`url_launcher`, `LaunchMode.externalApplication`).
* `Authorization` faqat `homeServerProvider` serveriga; boshqa `MeetServer` ga hech qachon.
* Token, `code`, `code_verifier`, refresh token logga, `toString()` ga, xato matniga tushmaydi.
* Scope `openid profile email`; PKCE `S256`; `state` — 32 tasodifiy bayt base64url.
* Login kutishi 5 daqiqa; access token muddati ≤30 s qolsa yangilanadi.
* `lib/core`, `*.g.dart`, `appgen.*` ga qo‘lda tegilmaydi. Yangi paketlar: `url_launcher` (tasdiqlangan), `crypto` (Task 2 da foydalanuvchidan so‘raladi).
* Barcha yangi matnlar `uz`, `ru`, `en` da (`lib/i18n/*.i18n.yaml`), so‘ng `dart run slang`.
* Login UI faqat desktop'da: `!kIsWeb && {macOS, windows, linux}.contains(defaultTargetPlatform)`.
* Har task oxirida: `make gen` (kerak bo‘lsa), `flutter analyze` toza, `flutter test` yashil.

## Review Focus

1. Callback'ga begona so‘rov (`/favicon.ico`, boshqa yo‘l, `state` noto‘g‘ri) — 404/400, login davom etadi, server yopilmaydi; faqat to‘g‘ri `state` oqimni yakunlaydi. (Task 3 testlari)
2. Ikki parallel API so‘rovi muddati o‘tgan token bilan — bitta refresh so‘rovi. (Task 4)
3. Havola `?server=boshqa.uz` bilan va xodim login bo‘lgan — join tokensiz, `name` so‘raladi. (Task 5)
4. Ilova refresh token bilan ochiladi, tarmoq yo‘q — chiqish holatiga o‘tmaydi (token saqlanadi), faqat `invalid_grant` da o‘chiriladi. (Task 4)
5. Foydalanuvchi login'ni boshlab ilovada “Bekor qilish” bosadi yoki 5 daqiqa o‘tadi — port yopiladi, keyingi urinish ishlaydi. (Task 3)

---

### Task 1: Keycloak — loopback redirect

**Files:**
- Modify: `backend/deploy/keycloak-realm.json` (`ecochain-meet` client)
- Modify: `backend/dev/keycloak-realm.json` (xuddi shu, dev uchun)

- [ ] **Step 1:** Ikkala realm faylida `ecochain-meet` ga `redirectUris` ga `http://127.0.0.1/*` qo‘shing; `attributes."post.logout.redirect.uris"` ga `##http://127.0.0.1/*` (Keycloak ajratgichi `##`).
- [ ] **Step 2:** Dev Keycloak'da tekshiring (`docker compose -f backend/dev/compose.yml up -d keycloak`, realm qayta import): brauzerda
  `http://localhost:8180/realms/ecochain/protocol/openid-connect/auth?client_id=ecochain-meet&response_type=code&scope=openid&redirect_uri=http://127.0.0.1:51234/callback&code_challenge=<43 belgi>&code_challenge_method=S256&state=x`
  Kutilgan: login sahifasi (“Invalid parameter: redirect_uri” emas). Port `51999` bilan ham takrorlang. Ishlamasa — to‘xtang va foydalanuvchiga ayting (dizayn taxmini buzildi).
- [ ] **Step 3:** Productionga foydalanuvchi ruxsati bilan `kcadm.sh` orqali (vaqtinchalik `docker run --network host --env-file .env` usuli, admin paroli chiqarilmaydi) shu ikki qiymatni qo‘shing; `directAccessGrants` ga hali tegmang.
- [ ] **Step 4:** Commit: `feat(keycloak): allow loopback redirect for desktop Meet login`.

### Task 2: Env, paketlar, macOS ruxsati

**Files:**
- Modify: `apps/meet/lib/config/env.dart`, `apps/meet/env/*.json`, `apps/meet/pubspec.yaml`
- Modify: `apps/meet/macos/Runner/DebugProfile.entitlements`, `apps/meet/macos/Runner/Release.entitlements`

**Interfaces:**
- Produces: `Env.oidcIssuer` (`OIDC_ISSUER`, default `http://localhost:8180/realms/ecochain`), `Env.oidcClientId` (`OIDC_CLIENT_ID`, default `ecochain-meet`).

- [ ] **Step 1:** Foydalanuvchidan `crypto` paketiga ruxsat so‘rang (SHA-256 PKCE uchun; Dart SDK'da yo‘q). Ruxsat bo‘lmasa — SHA-256 ni o‘zimiz yozish o‘rniga to‘xtab qayta kelishing.
- [ ] **Step 2:** `flutter pub add url_launcher crypto`.
- [ ] **Step 3:** `env/prod.json`: `"OIDC_ISSUER": "https://id.tauapp.uz/realms/ecochain"`, `"OIDC_CLIENT_ID": "ecochain-meet"`; boshqa env fayllarga dev qiymatlari.
- [ ] **Step 4:** Ikkala entitlements faylga `com.apple.security.network.server` = `true` (`network.client` allaqachon bor-yo‘qligini tekshiring, yo‘q bo‘lsa uni ham).
- [ ] **Step 5:** `flutter analyze`, `flutter test` → toza. Commit.

### Task 3: OIDC client

**Files:**
- Create: `apps/meet/lib/features/auth/data/oidc_client.dart`, `.../auth_tokens.dart`, `.../auth_failure.dart`, `.../loopback_receiver.dart`
- Test: `apps/meet/test/features/auth/oidc_client_test.dart`, `.../loopback_receiver_test.dart`, `.../fake_oidc_server.dart`

**Interfaces:**
- Produces:
  - `class AuthTokens { String accessToken; DateTime accessExpiresAt; String refreshToken; String? displayName; }` — `toString()` sirsiz; `displayName` ID token payload'idagi `name`, bo‘lmasa `preferred_username`.
  - `enum AuthErrorCode { cancelled, timedOut, denied, invalidGrant, unavailable, invalidResponse }`; `class AuthFailure implements Exception { AuthErrorCode code; }`.
  - `class LoopbackReceiver { static Future<LoopbackReceiver> start(); Uri get redirectUri; Future<Map<String,String>> waitForCallback({required String state, required Duration timeout}); Future<void> close(); }` — `127.0.0.1`, port 0, faqat `GET /callback`; `state` mos kelmasa 400 va kutishda davom etadi; boshqa yo‘l 404; muvaffaqiyatda brauzerga uch tilli “Kirdingiz. Ilovaga qayting.” HTML, so‘ng yopiladi.
  - `class OidcClient { OidcClient({required Uri issuer, required String clientId, required Dio dio, required Future<bool> Function(Uri) openBrowser, Future<LoopbackReceiver> Function() startReceiver}); Future<AuthTokens> signIn({Duration timeout = const Duration(minutes: 5), Future<void>? cancel}); Future<AuthTokens> refresh(String refreshToken); Future<void> signOut(String refreshToken); }`
  - `@riverpod OidcClient oidcClient(Ref)` — o‘z `Dio`'si (`followRedirects: false`, 15 s timeout, logger interceptor yo‘q).

- [ ] **Step 1: Failing tests** (`FakeOidcServer` — `HttpServer` `127.0.0.1` da discovery/token/logout beradi; `openBrowser` testda auth URL'ni ushlab, o‘zi callback'ga `http.get` qiladi):
  - `signIn sends PKCE S256 and exchanges the code` — auth URL'da `response_type=code`, `client_id`, `scope=openid profile email`, `code_challenge_method=S256`, `code_challenge == base64url(sha256(verifier))` (token so‘rovidagi `code_verifier` bilan), `redirect_uri` `http://127.0.0.1:` bilan boshlanadi va token so‘rovida aynan o‘sha.
  - `signIn rejects a discovery document with another issuer` → `AuthFailure(invalidResponse)`.
  - `callback with error=access_denied` → `denied`; `cancel` tugashi → `cancelled`; timeout → `timedOut`; har uchala holatda receiver yopilgan (port qayta ulanmaydi).
  - `refresh posts grant_type=refresh_token`; serverdan `400 {"error":"invalid_grant"}` → `invalidGrant`; ulanish xatosi/5xx → `unavailable`.
  - `signOut posts client_id and refresh_token to end_session_endpoint`.
  - `AuthTokens.toString has no secrets`.
  - Receiver: `wrong state answers 400 and keeps waiting`, `other paths answer 404`, `binds only to 127.0.0.1`.
- [ ] **Step 2:** `flutter test test/features/auth` → FAIL (classes yo‘q).
- [ ] **Step 3:** Amalga oshiring. Discovery javobi `OidcClient` ichida xotirada keshlanadi. `expires_in` dan `accessExpiresAt = now + expires_in`. Token endpoint'iga `application/x-www-form-urlencoded`.
- [ ] **Step 4:** Testlar → PASS. `flutter analyze`. Commit.

### Task 4: Auth storage va AuthService

**Files:**
- Create: `apps/meet/lib/storage/auth_storage.dart` (`appgen make storage auth` → maydon `@secure String? refreshToken;`), `apps/meet/lib/services/auth_service.dart` (`appgen make service auth`)
- Modify: `apps/meet/lib/config/startup.dart` (appgen qo‘shadi)
- Test: `apps/meet/test/services/auth_service_test.dart`

**Interfaces:**
- Consumes: `OidcClient`, `AuthTokens`, `AuthFailure` (Task 3).
- Produces:
  - `sealed class AuthState` → `SignedOut({bool expired = false})`, `SigningIn()`, `SignedIn({required String displayName})`.
  - `class AuthService extends ChangeNotifier { AuthState get state; Future<void> init(); Future<void> signIn(); void cancelSignIn(); Future<void> signOut(); Future<String?> validAccessToken(); }` + `@Riverpod(keepAlive: true) AuthService authService(Ref)`.
  - `@riverpod AuthState authState(Ref)` — `authService` ni tinglaydi (widgetlar uchun).

- [ ] **Step 1: Failing tests** (soxta `OidcClient` — oddiy subclass/fake, storage — `ProviderContainer` overrides bilan xotira):
  - `signIn stores only the refresh token and becomes SignedIn with the display name`.
  - `validAccessToken refreshes once for parallel callers when ≤30 s remain` — 2 ta parallel chaqiruv, fake `refresh` 1 marta.
  - `invalid_grant on refresh clears storage and becomes SignedOut(expired: true)`.
  - `unavailable on refresh keeps the refresh token, returns null and does not mark the session expired`.
  - `init restores from a stored refresh token`; `init without a token stays SignedOut`.
  - `signOut clears local state even if the server call fails`.
  - `cancelSignIn returns to SignedOut without error`.
- [ ] **Step 2:** FAIL ekanini ko‘ring.
- [ ] **Step 3:** Amalga oshiring. `init()` saqlangan refresh token bo‘lsa holatni `SigningIn` qiladi va yangilashni fonda boshlaydi (birinchi kadrni ushlamaydi); natijaga qarab `SignedIn`/`SignedOut`. `unavailable` bo‘lsa refresh token saqlanadi va holat `SignedOut()` (keyingi “Kirish” yoki ilova qayta ochilishi qayta urinadi). Desktop bo‘lmagan platformada `init()` hech narsa qilmaydi.
- [ ] **Step 4:** PASS, analyze. Commit.

### Task 5: Xodim sifatida join (faqat o‘z serverimiz)

**Files:**
- Modify: `apps/meet/lib/features/join/data/join_api.dart`, `.../presentation/join_link_controller.dart`, `.../presentation/widgets/guest_join.dart`
- Test: `apps/meet/test/features/join/join_api_test.dart`, `.../join_link_page_test.dart`

**Interfaces:**
- Consumes: `authServiceProvider`, `AuthState` (Task 4), `homeServerProvider`.
- Produces: `JoinApi(MeetServer, {required HttpClientAdapter adapter, Future<String?> Function()? accessToken})`; `JoinApi.join({required String code, String? name})` — token bo‘lsa `Authorization: Bearer`, `name` yuborilmaydi; `refreshToken(rejoinKey)` ham token bo‘lsa qo‘shadi. `joinApiProvider(server)` `accessToken` ni faqat `server == ref.watch(homeServerProvider)` va `AuthState is SignedIn` bo‘lsa beradi.

- [ ] **Step 1: Failing tests:**
  - `join with a token sends Authorization and no name` (FakeBackend so‘rovini tekshiradi).
  - `token refresh sends Authorization too`.
  - `joinApiProvider gives no token to another server` — `ProviderContainer`, `SignedIn` holat, `MeetServer.tryParse('boshqa.uz')` → join so‘rovida `authorization` yo‘q.
  - Widget: `signed-in staff on the home server sees no name field`; boshqa serverda ism maydoni bor.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Amalga oshiring. `JoinLinkController.join` `name` ni ixtiyoriy qiladi; `GuestJoin` — xodim holatida ism maydoni o‘rnida “<ism> sifatida kirasiz” matni.
- [ ] **Step 4:** PASS, analyze. Commit.

### Task 6: Uchrashuv yaratish (API, controller, dialog)

**Files:**
- Create: `apps/meet/lib/features/meetings/data/meetings_api.dart`, `.../data/created_meeting.dart`, `.../presentation/create_meeting_controller.dart`, `.../presentation/widgets/create_meeting_dialog.dart`
- Modify: `apps/meet/lib/i18n/{uz,ru,en}.i18n.yaml`
- Test: `apps/meet/test/features/meetings/meetings_api_test.dart`, `.../create_meeting_controller_test.dart`, `.../create_meeting_dialog_test.dart`

**Interfaces:**
- Consumes: `authServiceProvider.validAccessToken()`, `homeServerProvider`, `JoinFailure`/`JoinErrorCode` (xato kodlari uchun qayta ishlatiladi; backend `400` da `bad_request` qaytaradi — `JoinErrorCode` ga `badRequest('bad_request')` qo‘shing va testlang).
- Produces: `class CreatedMeeting { String id; MeetingLink link; }`; `MeetingsApi.create({required String title, required bool guestsAllowed, required bool lobbyEnabled})` → `POST /api/meetings` `{"title","guests_allowed","lobby_enabled"}`; `@riverpod class CreateMeetingController` — `AsyncValue<CreatedMeeting?>`, `create(...)`.

- [ ] **Step 1: Failing tests:**
  - API: `create posts title and flags with Authorization to the home server`; `201` javobdagi `url` `MeetingLink.tryParse` bilan o‘qiladi, o‘qilmasa `unknown`.
  - Controller: `403 → forbidden`, `503 auth_unavailable → unavailable` xabari, `400 → badRequest`, token `null` → `loginRequired` (so‘rov yuborilmaydi).
  - Dialog: bo‘sh nom bilan “Yaratish” o‘chiq; 200 belgidan uzun — maydon ostida xato; muvaffaqiyatda havola, “Nusxalash” `Clipboard` ga yozadi, “Hozir kirish” `JoinLinkPage` ga `goNamed` (code, server — o‘z serverimiz bo‘lsa `server` yo‘q).
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Amalga oshiring; matnlar uch tilda (`meetings.create.*`), `dart run slang`.
- [ ] **Step 4:** PASS, analyze. Commit.

### Task 7: Bosh sahifa app bar (desktop)

**Files:**
- Create: `apps/meet/lib/features/auth/presentation/widgets/account_bar.dart`
- Modify: `apps/meet/lib/features/meeting/presentation/meet_page.dart`, `lib/i18n/*.i18n.yaml`
- Test: `apps/meet/test/features/auth/account_bar_test.dart`

**Interfaces:**
- Consumes: `authStateProvider`, `authServiceProvider` (Task 4), `CreateMeetingDialog` (Task 6).
- Produces: `AccountBar` — `SignedOut` → “Kirish”; `SigningIn` → spinner + “Bekor qilish”; `SignedIn` → ism menyusi (“Chiqish”) + “Yangi uchrashuv”. `SignedOut(expired: true)` → bir marta `SnackBar` “Sessiya tugadi, qayta kiring”. Auth xatolari `AuthErrorCode` → uch tilli matn (`unavailable` → “Kirish tizimi javob bermayapti…”, `cancelled`/`denied` → xabarsiz).

- [ ] **Step 1: Failing widget tests:** uch holat uchun ko‘rinish; `debugDefaultTargetPlatformOverride = TargetPlatform.android` da `AccountBar` hech narsa ko‘rsatmaydi; `expired` da SnackBar.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** `MeetPage` `Scaffold.appBar` ga desktop'da doim `AppBar(title: 'Ecochain Meet', actions: [AccountBar(), ...mavjud _ResultsButton])`.
- [ ] **Step 4:** PASS, `flutter analyze`, to‘liq `flutter test`. Commit.

### Task 8: Productionda qo‘lda tekshirish va yakun

- [ ] **Step 1:** `make run ENV=prod DEVICE=macos`. Kirish (foydalanuvchi o‘z paroli bilan) → ism ko‘rinadi → “Yangi uchrashuv” → havola → “Nusxalash” → “Hozir kirish” → uchrashuvda `host` (backend logida join 200, bazada `user_id` bor). Ilovani yopib ochish → kirgan holat. Chiqish → `SignedOut`, Keycloak'da sessiya yo‘q (admin → Sessions).
- [ ] **Step 2:** Foydalanuvchi ruxsati bilan production va ikkala realm faylida `directAccessGrantsEnabled=false`; tekshiring: password grant `unauthorized_client` qaytaradi, ilova login'i ishlayveradi. Commit.
- [ ] **Step 3:** `docs/MEETING_LINKS.md` / `apps/meet/AGENTS.md` ga qisqa “Xodim login'i” bo‘limi (env kalitlari, token faqat o‘z serverga). Commit.
- [ ] **Step 4:** Windows'da tekshirish imkoni bo‘lmasa — buni foydalanuvchiga ochiq ayting.
