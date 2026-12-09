# Ecochain Meet

Alohida Meet ilovasi. Arxitekturasi Messenger bilan bir xil: **appgen** (Riverpod · go_router · slang · dio/retrofit), feature-first tuzilma, `env/*.json`, `Makefile`. Agentlar va dasturchilar uchun qoidalar: [AGENTS.md](AGENTS.md).

## Tuzilma

```text
lib/
  main.dart                 bootstrap(() => App())
  app.dart                  MaterialApp.router, meetingTheme(), tillar
  routes.dart               go_router marshrutlari (appgen shu yerga qo‘shadi)
  config/                   env.dart (RTC URL, xona…), http, logger, startup, redirect
  core/                     appgen generatori kodi — QO‘LDA O‘ZGARTIRILMAYDI
  services/
    meeting_service.dart    yagona RtcSession (ilova yashaguncha yashaydi)
  features/meeting/presentation/
    meet_page.dart          "/"        qo‘shilish formasi ↔ uchrashuv ekrani
    meeting_results_page.dart "/results" oxirgi uchrashuv natijalari
  i18n/                     uz / ru / en (slang)
env/dev.json, env/prod.json server manzillari va development sozlamalari
```

Ekranlarning o‘zi (`MeetingView`, `JoinPanel`, `MeetingResults`) `packages/ecochain_meeting_ui` paketida — Messenger ham shuni ishlatadi. Media va signaling — `packages/ecochain_rtc`.

## Birinchi ishga tushirish

1. Serverni ishga tushiring (ildizdagi [README](../../README.md), 1-bo‘lim):

   ```bash
   cd ../../server && cargo run --release -- serve --config config/development.toml
   ```

2. Ilovani tayyorlang va ishga tushiring:

   ```bash
   make get
   make gen
   make run DEVICE=macos
   ```

3. Ochilgan formada xona (`demo`) va ID ni kiriting, **Development token olish** → **Qo‘shilish**. Ikkinchi ishtirokchi uchun boshqa qurilmada (yoki Messenger demosida) shu xonaga **boshqa** ID bilan kiring.

`make` — barcha buyruqlar ro‘yxati.

| Vazifa | Buyruq |
|---|---|
| Paketlar | `make get` |
| Tarjima + kod generatsiyasi | `make gen` |
| Tekshirish (analyze + test) | `make check` |
| Ishga tushirish | `make run DEVICE=<id>` (`ENV=prod` — prod sozlamalar) |
| Release | `make macos` · `make windows` · `make apk` · `make aab` · `make ipa` · `make web` |

Qurilma ID si: `flutter devices`.

## Sozlamalar (`env/*.json`)

`make run` `env/$(ENV).json` faylini `--dart-define-from-file` orqali beradi. Kalitlar:

| Kalit | Ma’nosi | Default |
|---|---|---|
| `ECOCHAIN_RTC_URL` | Signaling manzili | `ws://127.0.0.1:7880/v1/rtc` |
| `API_BASE_URL` | Serverning HTTP API manzili | `http://127.0.0.1:7880/` |
| `ECOCHAIN_ROOM` | Formadagi xona | `demo` |
| `ECOCHAIN_IDENTITY` | Formadagi ID | `meet-user` |
| `ECOCHAIN_NAME` | Ko‘rinadigan ism | tarjimadagi “Meet foydalanuvchisi” |
| `ECOCHAIN_MIC` / `ECOCHAIN_CAMERA` | Mikrofon / kamera yoqilgan holda kirish | `true` |
| `ECOCHAIN_AUTOJOIN` | Forma ochilishi bilan avtomatik kirish | `false` |

Telefon yoki emulyatorda `127.0.0.1` ishlamaydi — `env/dev.json` dagi `ECOCHAIN_RTC_URL` ga Mac’ning LAN IP sini yozing (`ws://192.168.1.10:7880/v1/rtc`). Bir martalik o‘zgartirish uchun bitta flag ham yetadi:

```bash
flutter run -d <device-id> --dart-define-from-file=env/dev.json --dart-define=ECOCHAIN_IDENTITY=alice --dart-define=ECOCHAIN_AUTOJOIN=true
```

`env/prod.json` — Ecochain RTC serveri: `wss://rtc.tauapp.uz:7443/v1/rtc` (port **7443** majburiy: 443-portdagi Caddy bu domen uchun sertifikat bermaydi). Prod rejimida (`FLAVOR=prod`) shifrlanmagan `ws://localhost` qabul qilinmaydi.

## Yangi narsa qo‘shish

| Nima | Qanday |
|---|---|
| Yangi ekran (tarix, kalendar, sozlamalar…) | `appgen make feature <nom> --api` (yoki `--no-api`) → `lib/features/<nom>/` va `routes.dart` ga marshrut |
| Server HTTP endpointi | o‘sha feature’ning `data/<nom>_api.dart` ga `@GET/@POST` metod, `Future<Result<T>>` qaytaradi |
| Ilova bo‘ylab obyekt | `appgen make service <nom>` → `lib/services/` |
| Saqlanadigan qiymat | `appgen make storage <nom>` → maydonlar → `appgen storage` |
| Matn | `lib/i18n/{uz,ru,en}.i18n.yaml` ga kalit → `make gen` → `context.t.<bo‘lim>.<kalit>` |
| Uchrashuv ekranini o‘zgartirish | `packages/ecochain_meeting_ui` (Messenger ham o‘zgaradi) |

Qo‘ng‘iroqqa kerak bo‘lgan joyda `ref.watch(meetingServiceProvider)`: `.session` — holat (`ChangeNotifier`), `.join(request)` — ulanish. Sahifada yangi `RtcSession` yaratmang.

`@riverpod`, `@freezed`, `@RestApi` yoki tarjima o‘zgarsa — `make gen`. Tugatishdan oldin — `make check`.

## Sinovlar

```bash
make check                                   # analyze + unit/widget testlar
flutter test integration_test/resume_test.dart -d macos   # server ishlab turishi kerak
```
