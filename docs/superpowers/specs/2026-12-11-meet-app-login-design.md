# Meet ilovasi: xodim login'i va uchrashuv yaratish — dizayn

Sana: 2026-12-11. Holat: tasdiqlandi (foydalanuvchi, 2026-12-11).

## Maqsad va sabab

Hozir uchrashuv havolasini faqat terminaldagi `curl` buyrug‘i bilan yaratish mumkin. Xodim buni Meet ilovasining o‘zida qilishi kerak: kirish → “Yangi uchrashuv” → havolani nusxalab yuborish. Havola orqali kirganda xodim mehmon emas, o‘z ismi bilan va (egasi bo‘lsa) `host` sifatida kiradi.

Login Ecochain'ning umumiy kirish tizimi rejasiga mos bo‘lishi kerak: parolni faqat kirish tizimi (hozir Keycloak, `id.tauapp.uz`) ko‘radi, ilova va backend hech qachon ko‘rmaydi.

## Maqsadlar

* macOS va Windows ilovasida “Kirish”: tizim brauzerida Keycloak sahifasi, ilovaga token qaytadi.
* Ilova qayta ochilganda ham kirgan holat saqlanadi; “Chiqish” bor.
* “Yangi uchrashuv” dialogi: nom, mehmonlarga ruxsat, kutish zali → havola, “Nusxalash”, “Hozir kirish”.
* Login bo‘lgan xodim o‘z serverimizdagi havola orqali xodim sifatida kiradi.

## Maqsad emas (bu versiyada)

* Telefon (Android/iOS) va web'da login — u yerda “Kirish” tugmasi ko‘rinmaydi, hammasi avvalgidek.
* “Mening uchrashuvlarim” ro‘yxati, takrorlanuvchi/muddatli uchrashuv, havolani ilovadan yangilash/bekor qilish.
* Backend o‘zgarishlari — kerak emas, API tayyor (`docs/MEETING_LINKS.md`).

## Anti-maqsadlar

* Ilova parolni ko‘rsa (o‘z formasi yoki WebView) — bu muvaffaqiyatsizlik.
* Xodim tokeni boshqa serverga ketsa (havoladagi `server` boshqa bo‘lsa) — muvaffaqiyatsizlik.
* Token diskka ochiq holda yozilsa yoki logga tushsa — muvaffaqiyatsizlik.

## Yondashuvlar

| | Tavsif | Natija |
|---|---|---|
| **A — o‘z OIDC kodimiz** | Tizim brauzeri + `http://127.0.0.1:<port>` ga qaytish (RFC 8252), PKCE S256, `state`; ~200 qator Dart, yangi paket faqat `url_launcher` | **Tanlandi.** Asosiy foydalanish desktop'da; kod kichik, to‘liq testlanadi |
| B — `oidc` paketi | Hamma platforma birdan | Katta qaramlik (`flutter_appauth` va b.), o‘z holat/saqlash mantiqi appgen arxitekturasiga mos emas |
| Ilova ichidagi parol formasi (appgen `auth_jwt`, password grant) | | Rad: ilova parolni ko‘radi, umumiy kirish tizimi rejasiga zid |
| WebView | | Rad: parol ilova ichida, Windows'da murakkab |

Telefon/web keyinroq qo‘shilsa, faqat “qaytishni qabul qilish” qismi almashadi (custom scheme / sahifa redirect), qolgan kod o‘sha.

## Foydalanuvchi ko‘radigan oqim

Bosh sahifa (`MeetPage`) tepasida:

```
login yo‘q:   Ecochain Meet                         [Kirish]
login bor:    Ecochain Meet      Aziza K. ▾   [+ Yangi uchrashuv]
                                 └ Chiqish
```

1. **Kirish.** Tugma → tizim brauzerida `id.tauapp.uz` login sahifasi. Login qilgach brauzerda oddiy sahifa: “Kirdingiz. Ilovaga qayting.” Ilova o‘zi kirgan holatga o‘tadi. Foydalanuvchi brauzerni yopib qo‘ysa yoki 5 daqiqa ichida login qilmasa, kutish bekor bo‘ladi va tugma qayta faol bo‘ladi.
2. **Yangi uchrashuv** (dialog): Nom (1–200 belgi, majburiy), Mehmonlarga ruxsat (yoqiq), Kutish zali (o‘chiq) → “Yaratish”. Natija: havola matni, **Nusxalash**, **Hozir kirish** (o‘sha havola bo‘yicha xodim sifatida kirish).
3. **Chiqish.** Tokenlar o‘chiriladi, Keycloak sessiyasi yopiladi (`/logout` ga refresh token bilan POST; brauzer ochilmaydi). Tarmoq xatosi bo‘lsa ham lokal holat baribir tozalanadi.
4. **Xodim sifatida kirish.** Login bo‘lgan odam o‘z serverimizdagi havolani ochsa, join so‘rovi `Authorization` bilan ketadi; ism profildan olinadi, ism maydoni ko‘rsatilmaydi (yoki faqat o‘qish uchun).

Xatolar (foydalanuvchiga matn, uch tilda):

| Holat | Matn mazmuni |
|---|---|
| `403 forbidden` (yaratishda) | Uchrashuv yaratish huquqingiz yo‘q |
| Keycloak/tarmoq ishlamaydi, `503 auth_unavailable` | Kirish tizimi javob bermayapti, keyinroq urinib ko‘ring |
| Refresh token yaroqsiz (sessiya tugagan) | Holat “login yo‘q” ga o‘tadi; “Qayta kiring” xabari |
| Brauzerda login bekor qilindi / `error=access_denied` | Xabarsiz, tugma qayta faol |
| `400` (nom noto‘g‘ri) | Maydon ostida xato |

## Texnik qarorlar

### OIDC (desktop, `dart:io`)

* Sozlamalar `env/*.json`: `OIDC_ISSUER` (`https://id.tauapp.uz/realms/ecochain`), `OIDC_CLIENT_ID` (`ecochain-meet`). Endpoint'lar discovery'dan (`/.well-known/openid-configuration`) olinadi; discovery javobidagi `issuer` `OIDC_ISSUER` ga aynan teng bo‘lishi shart.
* Oqim: `127.0.0.1` da tasodifiy portda bir martalik `HttpServer` → `redirect_uri=http://127.0.0.1:<port>/callback` → `url_launcher` bilan tizim brauzeri → callback'da `state` tekshiriladi (mos kelmasa rad) → `code` + PKCE `code_verifier` bilan token endpoint'iga POST → server darhol yopiladi.
* Scope: `openid profile email`. `offline_access` so‘ralmaydi: oddiy refresh token, Keycloak SSO sessiyasi tugasa qayta login.
* Callback serveri faqat `GET /callback` ni qabul qiladi, bitta muvaffaqiyatli javobdan keyin yopiladi, faqat `127.0.0.1` ga bog‘lanadi.
* Ilova ID tokenni faqat ism ko‘rsatish uchun o‘qiydi (imzoni tekshirmaydi — u to‘g‘ridan-to‘g‘ri token endpoint'idan TLS orqali kelgan); ruxsatni backend tekshiradi.
* Access token (Keycloak: 10 daqiqa) faqat xotirada; so‘rovdan oldin muddati ≤30 s qolgan bo‘lsa yangilanadi. Bir vaqtda bir nechta yangilash so‘rovi bo‘lsa — bitta umumiy `Future`.
* Refresh token `flutter_secure_storage` (Keychain / Credential Manager) da, appgen storage orqali: `@LocalStorage('auth')` + `@secure String? refreshToken`. Ilova ishga tushganda bor bo‘lsa, fonda yangilanadi; xato `invalid_grant` bo‘lsa o‘chiriladi.
* Tokenlar, `code`, `code_verifier` hech qachon logga yozilmaydi.

### Tokenni qayerga yuborish

* `Authorization: Bearer` faqat `Env.apiBaseUrl` serveriga (o‘z serverimiz) ketadi. Havoladagi server boshqa bo‘lsa, join mehmon sifatida, tokensiz.
* `JoinApi` (o‘z `Dio`'si bor) ga ixtiyoriy “access token beruvchi” funksiya qo‘shiladi; u faqat `server == o‘z serverimiz` bo‘lganda beriladi. `/api/meetings/join` va `/api/meetings/token` ikkalasi ham shu bilan `Authorization` qo‘shadi (backend xodim uchun ikkinchisida ham talab qiladi).
* Xodim join'ida `name` yuborilmaydi.
* Uchrashuv yaratish: `POST /api/meetings` — `JoinApi` bilan bir xil uslubdagi kichik API (o‘z serverimizga, xatolar `error.code` bo‘yicha).

### Kod joylashuvi

* `lib/features/auth/` — `data/` (OIDC client, discovery, loopback receiver, token javoblari), `presentation/` (auth controller, kirish/chiqish tugmasi, foydalanuvchi menyusi).
* `lib/services/auth_service.dart` — keepAlive: joriy sessiya (tokenlar, ism), `validAccessToken()`, `signIn()`, `signOut()`; `startup.dart` da refresh token'dan tiklash.
* `lib/features/meetings/` — yaratish API'si, controller, dialog.
* `MeetPage` tepasiga app bar: kirish tugmasi yoki ism menyusi + “Yangi uchrashuv”. Platforma desktop bo‘lmasa (`kIsWeb` yoki Android/iOS) — app bar'da bu elementlar yo‘q.
* `lib/core` ga tegilmaydi; appgen `auth_jwt` moduli o‘rnatilmaydi.

### Platforma sozlamalari

* Yangi paket: `url_launcher` (foydalanuvchi tasdiqladi).
* `macos/Runner/*.entitlements` (Debug va Release): `com.apple.security.network.server` = true (loopback server uchun). Windows'ga o‘zgarish kerak emas.

### Server (Keycloak)

* `ecochain-meet` mijoziga redirect URI `http://127.0.0.1/*` qo‘shiladi (Keycloak loopback manzil uchun portni e'tiborsiz qoldiradi — amalga oshirishda tekshiriladi) va post-logout uchun ham. Deploy'dagi `keycloak-realm.json` ham yangilanadi.
* Ilova login'i productionda ishlagach: `directAccessGrantsEnabled=false` (realm fayli va jonli server).

## Testlar (kutilayotgan)

* OIDC client: soxta discovery/token server bilan — to‘g‘ri PKCE, `state` mos kelmasa rad, `error=` callback, issuer mos kelmasa rad, vaqt tugashi.
* Auth service: yangilash yagona so‘rovga birlashadi; `invalid_grant` da chiqish holatiga o‘tadi; ishga tushishda tiklash.
* Token boshqa serverga ketmasligi: `JoinApi` boshqa server uchun `Authorization` qo‘shmaydi.
* Yaratish controller: 201 → havola; 403/503/400 → mos xato.
* Widget: login yo‘q/bor holatdagi app bar; mobil/web'da tugmalar yo‘q.
* Qo‘lda: macOS'da production `id.tauapp.uz` bilan kirish → yaratish → nusxalash → hozir kirish (`host`), chiqish, qayta ochilganda tiklash.

## Quruvchiga qoldirilgan

* Callback sahifasining aniq matni/ko‘rinishi (uch tilda, oddiy HTML).
* Dialog va menyuning aniq vidjet tuzilishi (`MeetColors`/`MeetText`, `AppSpacing`).
* Discovery javobini kesh qilish muddati.

## Qarorlar (mening tanlovim, foydalanuvchi bilan kelishilgan dizaynga qo‘shimcha)

* `offline_access` ishlatilmaydi — Keycloak sessiyasi tugasa qayta login.
* Login kutishi 5 daqiqa.
* Xodim join'ida ism maydoni yashiriladi.
