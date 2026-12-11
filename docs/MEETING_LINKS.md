# Uchrashuvga link orqali kirish

**Holat:** RTC server (§5), Meet ilovasida mehmon kirishi (§6) va backendning birinchi bosqichi ([backend/](../backend/README.md)) yozilgan. Hali yo‘q: ilovada xodim logini, deep link, litsenziya limiti, mijoz o‘rnatish paketi. Hujjat asosiy backend, Meet ilovasi va RTC server orasidagi kelishuvni belgilaydi. `meet.ecochain.uz`, `rtc2.ecochain.uz` va `meet.acme.uz` — misol domenlar.

## 1. Qarorlar

1. Linkda faqat tasodifiy **kod** bo‘ladi: `https://<meet-domen>/j/<kod>`. JWT, tenant nomi va RTC manzili linkka yozilmaydi.
2. **Linkning domeni — backend manzili.** Ilova `https://<meet-domen>/api/...` ga murojaat qiladi. SaaS va mijoz serveri uchun qoida bir xil.
3. Backend kodni tekshirib, `rtc.url` va qisqa muddatli RTC token qaytaradi. Media va signaling backend orqali o‘tmaydi.
4. Backend kodi bitta, o‘rnatish ikki xil: SaaS (ko‘p tenant) va mijoz serveri (bitta tenant, internetsiz ham ishlaydi).
5. Link hech qachon `host` rolini bermaydi. `host` faqat login qilgan uchrashuv egasiga yoki `staff_can_host` yoqilgan uchrashuvda shu tenant xodimiga beriladi.

```text
Ilova ── POST https://<meet-domen>/api/meetings/join {code} ──► Asosiy backend
                                                                 │ POST /v1/rooms (admin kalit)
                                                                 ▼
Ilova ◄── { rtc: { url, token } } ── Asosiy backend          RTC server
  │                                                              ▲
  └────────────── WSS + UDP, to‘g‘ridan-to‘g‘ri ─────────────────┘
```

## 2. Link va domen

Link backendda yasaladi:

```text
url = (tenant.public_meet_url ?? PUBLIC_MEET_URL) + "/j/" + code
```

* `PUBLIC_MEET_URL` o‘rnatish sozlamasidan olinadi. So‘rovning `Host` headeridan olinmaydi: aks holda soxta domenli link yasash mumkin.
* `code` — kriptografik tasodifiy 16 bayt, base64url, 22 belgi. Ketma-ket ID yoki xona nomi ishlatilmaydi.
* Kod bekor qilinishi va almashtirilishi mumkin. Almashtirish eski linkni yopadi, lekin xonada turganlarni chiqarmaydi.

| | SaaS | Mijoz serveri |
| --- | --- | --- |
| `PUBLIC_MEET_URL` | `https://meet.ecochain.uz` | `https://meet.acme.uz` |
| Tenant | Kod bo‘yicha bazadan topiladi | Bitta, o‘rnatishda yaratiladi |
| Baza, JWT secret, admin kalit | Ecochain’da | Har o‘rnatishda alohida |
| Litsenziya | Tarif bo‘yicha | `license-manager` (offline) |

## 3. Backend ma’lumotlari

| Jadval | Asosiy maydonlar |
| --- | --- |
| `tenants` | `id`, `external_id` (kirish tizimidagi tashkilot), `name`, `public_meet_url?`, `guests_allowed` |
| `users` | `id`, `tenant_id`, `issuer`, `subject`, `name`. Parol yo‘q: xodimni tashqi kirish tizimi tanitadi |
| `meetings` | `id`, `tenant_id`, `owner_id`, `title`, `code` (unique), `code_revoked_at?`, `expires_at?`, `recurring`, `guests_allowed`, `lobby_enabled`, `staff_can_host` |
| `meeting_sessions` | `id`, `meeting_id`, `room_id`, `rtc_server_id`, `started_at`, `active_at`, `ended_at?`, `end_reason?` |
| `session_participants` | `session_id`, `identity`, `user_id?`, `name`, `role`, `rejoin_key_hash` |

* **RTC serverlar** jadvalda emas, backend sozlamasida: `id`, `public_url` (ilova uchun), `admin_url` (backend uchun), secret va admin kalit.
* **`room_id`** = `<tenant_id>:<session_id>`. RTC server tenantni bilmaydi, shuning uchun ID global noyob bo‘lishi shart. Ruxsat etilgan belgilar: `[A-Za-z0-9_.:@-]{1,128}`.
* **Bitta ochiq sessiya.** Bir uchrashuvda bir vaqtda bitta tugamagan sessiya bo‘ladi (`ended_at IS NULL` bo‘yicha unique indeks). Bir vaqtda kirgan ikki kishi ikki xonaga tushib qolmaydi.
* **RTC server sessiya ochilganda bir marta tanlanadi.** Xona bitta RTC jarayoni xotirasida yashaydi, shuning uchun hamma ishtirokchi o‘sha serverga yuboriladi.
* **Doimiy link** (`recurring`): oldingi sessiya tugagach, yangisini faqat xodim ochadi. Mehmon ungacha `not_started` oladi.

## 4. API

Faqat HTTPS. Xato ko‘rinishi: `{"error":{"code":"link_not_found","message":"..."}}`. Ilova faqat `code` bo‘yicha qaror qiladi.

### 4.1. `POST /api/meetings` — uchrashuv va link yaratish

Login talab qilinadi.

```json
{"title": "Haftalik yig‘ilish", "recurring": false, "expires_at": null, "guests_allowed": true, "lobby_enabled": true, "staff_can_host": false}
```

Faqat `title` majburiy; qolganlarining standart qiymati yuqoridagidek. `expires_at` — Unix soniya. `staff_can_host` yoqilsa, shu tenantning har bir xodimi `host` bo‘ladi.

`201`:

```json
{"id": "mt_81", "url": "https://meet.ecochain.uz/j/k7Qm2xV9pR4tLw8sZn3bYc"}
```

`POST /api/meetings/{id}/link/rotate` yangi `url` qaytaradi. `DELETE /api/meetings/{id}/link` linkni bekor qiladi. Ikkalasi faqat uchrashuv egasi yoki tenant administratoriga ochiq.

### 4.2. `POST /api/meetings/join` — link bilan kirish

Login ixtiyoriy. `Authorization` bo‘lsa — xodim, bo‘lmasa — mehmon. `name` mehmon uchun majburiy; xodimning ismi profilidan olinadi.

```json
{"code": "k7Qm2xV9pR4tLw8sZn3bYc", "name": "Aziz"}
```

`200`:

```json
{
  "meeting": {"id": "mt_81", "title": "Haftalik yig‘ilish"},
  "participant": {"identity": "guest:5f0c2a9e-1c1b-4a57-9d0e-0d6a3f1b7c22", "role": "participant"},
  "rtc": {"url": "wss://rtc2.ecochain.uz/v1/rtc", "token": "eyJ...", "expires_at": 1796900000},
  "rejoin_key": "..."
}
```

Backend tartibi:

1. Kodni topadi; bekor qilingani va muddatini tekshiradi.
2. Kirish huquqini tekshiradi: xodim shu tenantdanmi yoki mehmonga ruxsat bormi. Boshqa tenant xodimi mehmon hisoblanadi. Mehmon uchun tenant va uchrashuvdagi `guests_allowed` ikkalasi ham yoqilgan bo‘lishi kerak.
3. Litsenziya limitini tekshiradi.
4. Ochiq sessiyani topadi yoki yaratadi, RTC serverda xona borligini ta’minlaydi (§5).
5. RTC token imzolaydi va `rejoin_key` beradi.

| HTTP | `code` | Ilova nima qiladi |
| --- | --- | --- |
| 400 | `name_required` | Ism so‘raydi |
| 401 | `login_required` | Mehmonga ruxsat yo‘q: login oynasi |
| 403 | `forbidden` | Login bor, lekin kirish huquqi yo‘q |
| 403 | `license_limit` | Limit tugaganini ko‘rsatadi |
| 404 | `link_not_found` | Link noto‘g‘ri |
| 409 | `not_started` | “Uchrashuv hali boshlanmagan”, qayta urinish tugmasi |
| 410 | `link_expired` | Muddati o‘tgan yoki bekor qilingan |
| 410 | `meeting_ended` | Uchrashuv tugagan |
| 429 | `rate_limited` | `Retry-After` dan keyin urinadi |
| 503 | `rtc_unavailable` | Backoff bilan qayta urinadi |
| 503 | `auth_unavailable` | Kirish tizimi javob bermayapti (faqat `Authorization` bilan): qayta urinadi |

### 4.3. `POST /api/meetings/token` — tokenni yangilash

```json
{"rejoin_key": "..."}
```

`200`: `{"token": "eyJ...", "expires_at": 1796900900}`

Yangi token **o‘sha xona va o‘sha `identity`** uchun beriladi. Aks holda mehmon qayta ulanganda ikkinchi ishtirokchi bo‘lib ko‘rinadi. `rejoin_key` — tasodifiy 32 bayt; bazada faqat hash saqlanadi va sessiya tugashi bilan yaroqsiz bo‘ladi. Tugagan sessiyaga `410 meeting_ended` qaytadi. Backend bu yerda ham ruxsatni qayta tekshiradi: xodim bloklangan bo‘lsa, `403 forbidden`. Shuning uchun **xodim bu so‘rovga `Authorization` ham qo‘shadi**; usiz `401 login_required`. Mehmonga `rejoin_key` yetadi.

### 4.4. RTC token

Claim’lar [PROTOCOL.md §4](PROTOCOL.md#4-token) bo‘yicha:

| Claim | Xodim | Mehmon |
| --- | --- | --- |
| `sub` | `user:<user_id>` | `guest:<uuid>` |
| `role` | Egasi — `host`; `staff_can_host` yoqilgan bo‘lsa, hamma xodim `host`; qolganlar — `participant` | `participant` |
| `room` | Sessiyaning `room_id`si | Xuddi shunday |
| `exp` | 15 daqiqa | 15 daqiqa |

15 daqiqa tanlanishining sababi: lobby’da kutayotgan odam 10 daqiqadan keyin **yoki tokeni tugaganda** chiqariladi. Qisqaroq token kutish vaqtini ham qisqartiradi. Token muddati tugashi ulangan ishtirokchini uzmaydi; u faqat qayta ulanishda tekshiriladi.

## 5. RTC server bilan ishlash

Backend token berishdan oldin `POST /v1/rooms` ni chaqiradi. Production’da `rooms.auto_create = false` qoladi.

```json
{"room_id": "t1:s9", "max_participants": 50, "lobby_enabled": true, "reopen": false}
```

* `lobby_enabled` (standart `false`) — lobby xona yaratilishi bilan yoqiladi, shuning uchun hostdan oldin kelgan mehmon ham kutadi. Host uni keyin o‘zgartira oladi.
* `reopen` (standart `true`) — yaqinda tugagan `room_id`ni qayta ochish. Link orqali kirishda backend **doim `false`** yuboradi, aks holda eski link tugagan uchrashuvni tiriltiradi.

Rad javobi: `{"error": "room has ended", "code": "room_ended"}`. Backend faqat `code` bo‘yicha qaror qiladi.

| Javob | Backend |
| --- | --- |
| `201` | Davom etadi |
| `409`, `code: room_exists` | Xona ishlayapti, davom etadi |
| `409`, `code: room_ended` | Sessiyaga `ended_at` yozadi. Bir martalik uchrashuv — `meeting_ended`; doimiy link — xodimga yangi sessiya, mehmonga `not_started` |
| `409`, `code: invalid_max_participants`, yoki `400` | Sozlama xatosi: logga yozadi, `rtc_unavailable` |

**Qolgan cheklov:** archive API’da CORS yo‘q. Web ilova va RTC server turli domenda bo‘lsa, brauzer yozuv va natijalarni o‘qiy olmaydi. WebSocket’ga ta’sir qilmaydi. Yechim: ruxsat etilgan originlar ro‘yxati yoki bitta domen ortidagi reverse proxy.

Xona umri:

* API orqali yaratilgan, hali hech kim kirmagan xona 15 daqiqadan keyin yopiladi. Shuning uchun xona uchrashuv rejalashtirilganda emas, birinchi `join`da yaratiladi.
* Hamma chiqib ketgan xona `empty_room_ttl_secs` (standart 60 s) dan keyin yopiladi. Bu “tugagan” hisoblanmaydi: keyingi `join` uni shu `room_id` bilan qayta yaratadi.
* Lobby’da kutayotganlar xonani ochiq ushlab turmaydi: ichkarida hech kim bo‘lmasa, yuqoridagi muddatlar ishlayveradi. Ilova lobby’dan uzilsa, `join`ni qaytadan chaqiradi.
* Tugagan xonalar ro‘yxati RTC server xotirasida 24 soat turadi va restartda yo‘qoladi. Restartdan keyin tugagan sessiya qayta ochilishi mumkin. Bu muammo bo‘lsa, keyingi bosqichda RTC’dan backendga imzolangan `room.ended` webhook qo‘shiladi.

## 6. Meet ilovasi

1. `/j/:code` marshruti. Web’da sahifa manzili hash’siz bo‘lishi va server `/j/*` uchun `index.html` qaytarishi kerak.
2. Link ochilganda: mehmonga ism va qurilma tanlash oynasi, keyin `join`, keyin `RtcSession.connect`.
3. `RtcConnectOptions.url` va `token` join javobidan olinadi. `API_BASE_URL` faqat standart SaaS manzili bo‘lib qoladi; `ECOCHAIN_RTC_URL` faqat development formasi uchun.
4. **`tokenProvider` majburiy.** U §4.3 ni chaqiradi. Hozir `MeetingService.join` uni bermaydi, shuning uchun token tugagach tarmoq uzilsa, sessiya `unauthorized` bilan yakunlanadi.
5. Linkni qo‘lda joylash maydoni. Bu deep link ishlamagan har qanday holat uchun zaxira.

### Ilovani linkdan ochish

| | SaaS domeni | Mijoz domeni |
| --- | --- | --- |
| Usul | Universal Links (iOS), App Links (Android) | Brauzerdagi sahifa → “Ilovada ochish” tugmasi |
| Manzil | `https://meet.ecochain.uz/j/<kod>` | `ecochain-meet://join?server=meet.acme.uz&code=<kod>` |
| Sabab | Domen ilova buildida yozilgan | Mijoz domenlari build vaqtida noma’lum |

`server` — faqat `host` yoki `host:port`. Ilova doim `https://` ishlatadi; sxema, yo‘l yoki login qismi bo‘lgan qiymat rad etiladi.

### Bir nechta server bilan ishlash

* Notanish domen birinchi marta ochilganda ilova so‘raydi: “`meet.acme.uz` serveriga ulanasizmi?” Tasdiqlashdan oldin serverga so‘rov yuborilmaydi.
* Login sessiyasi har domen uchun alohida saqlanadi. Bir serverning tokeni boshqasiga yuborilmaydi, redirect orqali ham.

### Xodim login'i (kompyuter ilovasi)

* macOS va Windows ilovasida yuqori o‘ngda **Kirish** tugmasi bor. U tizim brauzerida Keycloak sahifasini ochadi (OIDC + PKCE, RFC 8252), javob `http://127.0.0.1:<port>/callback` orqali qaytadi. Parolni ilova ko‘rmaydi.
* Sozlama: `env/*.json` dagi `OIDC_ISSUER` (prod: `https://id.tauapp.uz/realms/ecochain`) va `OIDC_CLIENT_ID` (`ecochain-meet`). Realm’da client’ning `redirectUris` ro‘yxatida `http://127.0.0.1/*` bo‘lishi shart.
* Refresh token secure storage’da (macOS: login Keychain), access token faqat xotirada.
* Kirgandan keyin **Yangi uchrashuv** tugmasi `POST /api/meetings` bilan link yaratadi. Kirgan xodim linkdan ism so‘ralmasdan o‘z nomi bilan kiradi.
* Token faqat ilovaning o‘z serveriga (`API_BASE_URL`) yuboriladi; boshqa server linklari mehmon sifatida ochiladi.
* Bosh sahifadagi RTC dasturchi formasi faqat dev build’da ko‘rinadi.

## 7. Mijoz serveri (internetsiz LAN)

* **TLS majburiy.** Brauzer HTTPS bo‘lmagan sahifaga kamera va mikrofonni bermaydi, SDK esa production’da faqat `wss://` ni qabul qiladi. Tavsiya: mijozning haqiqiy domeni (`meet.acme.uz`) ichki DNS’da LAN IP’ga qaraydi, sertifikat DNS-01 orqali olinadi. Tarmoq butunlay yopiq bo‘lsa, sertifikat tashqarida olinib, muddati tugashidan oldin ko‘chiriladi. Muqobil: ichki CA, lekin uni har qurilmaga o‘rnatish kerak.
* **RTC manzili.** `media.listen.advertise_ip` — serverning LAN IP’si. Oddiy LAN’da STUN/TURN kerak emas. Production rejimi klientning xususiy ICE kandidatlarini rad etadi, lekin server haqiqiy manzilni klientning STUN so‘rovidan biladi.
* **TURN.** Segmentlar orasida UDP yopiq bo‘lsa, coturn LAN ichida turadi. `turnserver.conf.example` xususiy tarmoqlarni taqiqlaydi, shuning uchun `allowed-peer-ip` ga RTC serverning LAN IP’si yoziladi.
* **Web ilova** to‘liq mijoz serveridan beriladi. Flutter web CanvasKit va shriftlarni standart holatda Google CDN’dan oladi: `--no-web-resources-cdn` bilan yig‘ing, shriftlarni assetga qo‘shing va internetsiz brauzerda tekshiring.
* **Mehmonlar.** LAN linki tashqaridan ochilmaydi. Tashqi mehmon uchun mijoz VPN beradi yoki serverni internetga ochadi.

## 8. Xavfsizlik

* Admin kalit va `auth.token_secret` faqat backend va RTC serverda turadi. Har RTC serverning secreti alohida.
* `join` uchun IP va kod bo‘yicha rate limit. Bitta ofis bitta IP’dan chiqishini hisobga oling.
* Backend va proxy loglarida `/j/<kod>`, `code`, `token` va `rejoin_key` yashiriladi. Link sahifasi `Referrer-Policy: no-referrer` yuboradi.
* Linkni olgan odam uni boshqaga yuborishi mumkin. Himoya: lobby, `guests_allowed = false`, linkni almashtirish yoki xonani qulflash.
* Host chiqargan odam o‘sha `identity` bilan kira olmaydi, lekin mehmon linkni qayta ochib yangi `identity` oladi. Buni lobby yoki xonani qulflash to‘xtatadi.
* Mehmon ismi tekshirilmagan matn. UI uni xodimdan ajratib, “mehmon” belgisi bilan ko‘rsatsin (`identity` `guest:` bilan boshlanadi).

## 9. Ish tartibi

1. **RTC server (tayyor):** `POST /v1/rooms` ga `lobby_enabled`, `reopen` va xato `code`lari; testlar.
2. **Backend:** jadvallar, §4 API, RTC server tanlash. Boshlanishiga bitta RTC server yetadi.
3. **Meet ilovasi:** `/j/:code`, `join`, `tokenProvider`, linkni qo‘lda kiritish.
4. **Deep link:** SaaS domeni uchun Universal/App Links, `ecochain-meet://`, notanish serverni tasdiqlash.
5. **Mijoz serveri:** o‘rnatish paketi, TLS yo‘riqnomasi, internetsiz sinov.

### Qabul mezonlari

* Mehmon linkni ochib, ism yozib, login’siz uchrashuvga kiradi.
* Lobby yoqilgan uchrashuvga hostdan oldin kelgan mehmon lobby’da kutadi.
* Host yakunlagan bir martalik uchrashuv linki `meeting_ended` qaytaradi va xona qayta ochilmaydi.
* Token muddati tugagandan keyin tarmoq uzilib tiklansa, ishtirokchi o‘sha `identity` bilan qaytadi.
* Bir vaqtda kirgan 20 kishi bitta xonaga tushadi.
* Bekor qilingan link yangi kirishni rad etadi.
* Bitta ilova buildi SaaS linki bilan ham, mijoz serveri linki bilan ham ishlaydi.
* Mijoz serveri internet uzilgan holatda web va mobil ilovadan qo‘ng‘iroqni o‘tkazadi.
