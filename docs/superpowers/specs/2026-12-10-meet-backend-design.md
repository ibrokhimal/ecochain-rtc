# Meet backendi: birinchi bosqich dizayni

**Holat:** 2026-12-10 da tasdiqlangan. “Tashlab ketilgan sessiya” mexanizmi tasdiqdan keyin aniqlashtirildi (§6); 12 soatlik qoida o‘zgarmadi.

Bu hujjat [MEETING_LINKS.md](../../MEETING_LINKS.md) dagi kelishuvni amalga oshiradi. API shakli, xato kodlari va RTC bilan ishlash qoidalari o‘sha yerda; bu yerda faqat qo‘shimcha va farqlar yozilgan. Belgilar: **[F]** — foydalanuvchi qarori, **[T]** — dizayn muallifining taklifi.

## 1. Maqsad

Meet ilovasi va RTC server havola orqali kirishga tayyor, lekin orada havola yaratadigan va token beradigan backend yo‘q. Birinchi bosqichdan keyin:

* xodim API orqali uchrashuv yaratib, havola oladi;
* mehmon shu havola bilan mavjud Meet ilovasidan, loginsiz, haqiqiy uchrashuvga kiradi;
* bitta kod SaaS’da ham, mijozning internetsiz LAN’ida ham ishlaydi.

### Umumiy manzara [F]

HR tizimi ishga olingan xodimga profil yaratadi. Umumiy kirish tizimi (o‘zimizning 1Password’ga muqobil mahsulot) unga ruxsat beradi. Bu ruxsat barcha ilovalarda ishlaydi, Meet shulardan biri. Meet parol saqlamaydi.

Ikkala tizim ham hali tayyor deb hisoblanmaydi. Meet ularni kutmaydi: development’da o‘rnida Keycloak turadi.

### Birinchi bosqichga kirmaydi

Meet ilovasida xodim logini; uchrashuvlar ro‘yxati va taqvim; litsenziya limiti (`license_limit` kodi band, lekin qaytarilmaydi); HR bilan sinxronlash; bir nechta RTC server orasida yuk taqsimlash; mijoz o‘rnatish paketi; production deploy.

### Yo‘l qo‘yilmaydi

* Meet’da ikkinchi parol yoki xodimlarni boshqarish paneli paydo bo‘lishi.
* Havola `host` roli berishi.
* Kod, RTC token, `rejoin_key` yoki kirish tokeni logga tushishi.
* Ishlash uchun internetdagi xizmat majburiy bo‘lishi.

## 2. Yondashuvlar

| Variant | Afzalligi | Kamchiligi |
| --- | --- | --- |
| **A. Kirish tizimining imzolangan tokeni (tanlangan) [F]** | Boshqa tizimlarni kutmaydi; provayder almashsa, asosan sozlama o‘zgaradi | Bloklangan xodim tokeni tugaguncha yangi uchrashuvga kira oladi |
| B. Xodimlar nusxasini HR’dan olish | Tez bloklash, hamkasbni ro‘yxatdan tanlash | HR API’si kerak, ish ko‘p. Keyin A ustiga qo‘shiladi |
| C. Hisoblar Meet’ning o‘zida | Mustaqil | Umumiy kirish g‘oyasiga zid, foydalanuvchi rad etgan |

Token protokoli — OpenID Connect (OIDC) [T]: kirish tizimi uni qo‘llasa, Keycloak, Entra va AD FS bilan ham bitta kod ishlaydi.

## 3. Tuzilma [T]

```text
Meet ilovasi ──► teskari proksi (TLS) ──► Meet backend ──► PostgreSQL
                 /api/*  → backend             │  └──────► OIDC provayder (faqat ochiq kalitlar)
                 /j/*, /* → web ilova          └─────────► RTC server (POST /v1/rooms)
```

* `ecochain-rtc/backend/`, alohida Rust crate: `axum`, `sqlx`, PostgreSQL. RTC server bilan bir xil uslub: TOML sozlama, maxfiy qiymatlar muhit o‘zgaruvchilarida.
* Bitta nusxada ishlaydi. Rate limit hisoblagichlari xotirada.
* TLS va web ilova fayllari teskari proksida.

| Modul | Vazifasi |
| --- | --- |
| `config` | Sozlamani o‘qish va ishga tushishda tekshirish |
| `auth` | OIDC tokenni tekshirish → `Caller` (tenant, xodim, ism, administratormi) |
| `meetings` | Yaratish, havolani almashtirish va bekor qilish |
| `join` | Kirish qarori, sessiya ochish, token yangilash |
| `rtc` | RTC admin API klienti va RTC token imzolash |
| `store` | SQL so‘rovlar va migratsiyalar |
| `http` | Marshrutlar, xato javobi, rate limit |

## 4. Xodimni tanish

`Authorization: Bearer <access token>`. Tekshiriladi: imzo (faqat RS256 yoki ES256), `iss`, `aud`, `exp`, `nbf`; soat farqi ±30 s.

| Ma’no | Standart claim (sozlanadi) |
| --- | --- |
| Xodim | `sub` |
| Ism | `name` |
| Tashkilot | `org_id` → `tenants.external_id` |
| Ruxsatlar | `access` ro‘yxati: `meet` — foydalanish, `meet.admin` — tenant administratori |

* Provayder ochiq kalitlari keshlanadi. Notanish `kid` kelsa, ro‘yxat ko‘pi bilan daqiqada bir marta yangilanadi. Provayder vaqtincha o‘chsa, keshdagi kalitlar ishlayveradi.
* Token muddatini provayder belgilaydi; tavsiya — 5–10 daqiqa. Bu bloklangan xodim yana kira oladigan eng uzoq vaqt.
* Yaroqsiz yoki muddati o‘tgan token `401 login_required`. Yuborgan odam jimgina mehmonga aylantirilmaydi.
* Kalitlarni umuman olib bo‘lmasa, `503 auth_unavailable` (yangi kod). Mehmonlarga ta’sir qilmaydi.
* Mijoz serverida (`single_tenant = true`) tashkilot claim’i shart emas.
* Boshqa tenant xodimi yoki `meet` ruxsati yo‘q xodim mehmon qoidalari bilan kiradi. Mehmonga ruxsat bo‘lmasa, `403 forbidden`.

## 5. Ma’lumotlar

[MEETING_LINKS.md §3](../../MEETING_LINKS.md) ga nisbatan farqlar:

| Jadval | Farq |
| --- | --- |
| `tenants` | `external_id` (unique), `name` qo‘shiladi. CLI bilan yaratiladi |
| `users` | Yangi: `id` (uuid), `tenant_id`, `issuer`, `subject`, `name`; (`issuer`, `subject`) unique. Birinchi so‘rovda paydo bo‘ladi. Parol yo‘q |
| `meetings` | `staff_can_host` (standart `false`) qo‘shiladi |
| `meeting_sessions` | `active_at`; `end_reason`: `ended` (mezbon yakunlagan) yoki `stale` (tashlab ketilgan) |
| `rtc_servers` | Jadval emas, sozlama fayli. Sessiya `rtc_server_id` ni saqlaydi |

* RTC `identity`: xodim uchun `user:<users.id>`. Provayderning `sub` qiymati ishlatilmaydi, chunki unda RTC ruxsat bermagan belgi bo‘lishi mumkin.
* `rejoin_key` faqat SHA-256 hash ko‘rinishida saqlanadi.
* Tugagan sessiya ishtirokchilari (ism, identity) 30 kundan keyin o‘chiriladi. Muddat sozlanadi.

## 6. Xatti-harakat

### Kim mezbon

Uchrashuv egasi doim `host`. `staff_can_host = true` bo‘lsa, shu tenantning `meet` ruxsatli har bir xodimi ham `host`. Bu nomma-nom hammezbon tanlash o‘rnini vaqtincha bosadi: A variantda xodimlar ro‘yxati yo‘q. Ega kelmasa va bu belgi o‘chiq bo‘lsa, lobby’dagilar ichkariga kira olmaydi.

### Kirish

1. Rate limit, kod, bekor qilingani va muddati tekshiriladi.
2. Chaqiruvchi xodimmi yoki mehmonmi aniqlanadi (§4). Mehmon ismi: bo‘sh joylar kesiladi, 1–64 belgi, boshqaruv belgilari rad etiladi; aks holda `400 name_required`.
3. Ochiq sessiya topiladi yoki yaratiladi. Bir vaqtda kelganlar unique indeks tufayli bitta sessiyaga tushadi.
4. RTC’da `POST /v1/rooms` (`reopen: false`). Tarmoq chaqiruvi baza tranzaksiyasi ichida bajarilmaydi.
5. Ishtirokchi yoziladi, 15 daqiqalik RTC token va `rejoin_key` qaytariladi.

| Holat | Bir martalik | Doimiy (`recurring`) |
| --- | --- | --- |
| Ochiq sessiya yo‘q, hali yakunlanmagan | Birinchi kelgan, mehmon ham, sessiyani ochadi | Xodim ochadi; mehmonga `not_started` |
| RTC `room_ended` dedi | `meeting_ended` | Sessiya yopiladi. Xodimga yangisi ochiladi, mehmonga `not_started` |

**Tashlab ketilgan sessiya.** Hamma “yakunlash”ni bosmasdan chiqib ketsa, RTC xonani yopadi, backend esa buni bilmaydi. Fon jarayoni har 5 daqiqada RTC’dagi ishlayotgan xonalarni ko‘radi va sessiyaning oxirgi faol vaqtini yozadi. 12 soat faol bo‘lmagan sessiya `POST /v1/rooms` (`reopen: false`) bilan tekshiriladi: `room_ended` bo‘lsa `ended`, aks holda `stale` deb yopiladi va sinov xonasi o‘chiriladi. `stale` bir martalik uchrashuvni tugatmaydi.

Tekshiruv keyingi kirishga qoldirilmaydi: RTC yakunlangan xonani faqat 24 soat eslaydi. Kechiksa, mezbon yakunlagan bir martalik uchrashuv qayta ochilib qolardi.

### Token yangilash

* `POST /v1/rooms` bu yerda ham chaqiriladi: bo‘shab qolib yopilgan xona qayta ochiladi, yakunlangani `410 meeting_ended` beradi.
* **Xodim `Authorization` ham yuboradi**, u `rejoin_key` egasiga mos bo‘lishi shart. Aks holda bloklangan xodim eski kalit bilan cheksiz token olaverardi. Mehmonga faqat `rejoin_key` yetadi.
* Notanish `rejoin_key` — `410 meeting_ended`.
* Havola almashtirilsa yoki bekor qilinsa, ichkaridagilar tokenini yangilay oladi.

### Uchrashuv va havola

`POST /api/meetings` uchun `meet` ruxsati kerak. `title` 1–200 belgi; `expires_at` Unix soniya yoki `null`. Almashtirish va bekor qilish ega yoki `meet.admin` ga ochiq; boshqa tenant uchrashuvi `404 not_found`.

### Rate limit (sozlanadi, standart qiymatlar)

| Nima | Daqiqasiga |
| --- | --- |
| Bitta IP, barcha `join` va `token` | 120 |
| Bitta IP, topilmagan kodlar | 20 |
| Bitta kod, faqat mehmonlar | 300 |

Oshsa, `429 rate_limited` va `Retry-After`. Klient IP’si `X-Forwarded-For` dan faqat ishonchli proksi orqali kelganda olinadi.

### RTC nosozligi

Ulanib bo‘lmasa, 5 soniyada javob kelmasa yoki kutilmagan javob kelsa, `503 rtc_unavailable`. Ilova qayta urinishni biladi.

## 7. Operatsiya

* `serve`, `migrate`, `tenant add` buyruqlari. Production’da `http://` provayder yoki `ws://` RTC manzili bilan ishga tushmaydi.
* `/healthz` — jarayon tirik, `/readyz` — baza javob beradi.
* Logda so‘rov yo‘li shabloni, holat va xato kodi bo‘ladi; so‘rov tanasi va `Authorization` bo‘lmaydi.
* Development: Docker Compose’da PostgreSQL va sinov foydalanuvchilari bor Keycloak.

## 8. Tekshiruv

* Testlar haqiqiy PostgreSQL, soxta OIDC kalitlari va soxta RTC bilan: §6 dagi har bir qator, [MEETING_LINKS.md §4.2](../../MEETING_LINKS.md) dagi `license_limit` dan boshqa har bir kod, 20 ta parallel kirish, boshqa tenant, soxta imzo, `alg` almashtirish, muddati o‘tgan token.
* Haqiqiy RTC server bilan: backend bergan token xonaga kiritadi; lobby mehmonni ushlab turadi; yakunlangan uchrashuv qayta ochilmaydi.
* Qo‘lda: mavjud Meet web ilovasi development muhitida havola orqali haqiqiy xonaga kiradi.

Birinchi bosqich shu uchtasi o‘tganda tugaydi.

## 9. Boshqa joylardagi o‘zgarishlar

* `MEETING_LINKS.md`: §4.3 ga xodim uchun `Authorization`, §4.2 ga `auth_unavailable`, §3 ga yuqoridagi farqlar.
* Meet ilovasi: bu bosqichda o‘zgarmaydi. Xodim logini qo‘shilganda token yangilashga `Authorization` qo‘shiladi.
* Kirish tizimi jamoasiga talab: OIDC, `access` va `org_id` claim’lari, 5–10 daqiqalik access token, internetsiz mijoz uchun LAN’ga o‘rnatish imkoni.

## 10. Ma’lum cheklovlar

* Bloklangan xodim joriy qo‘ng‘iroqdan uzilmaydi; faqat yangi kirish va token yangilash to‘xtaydi.
* RTC server qayta ishga tushsa, yakunlangan xonalar ro‘yxati yo‘qoladi. Backend hali bilmagan yakunlangan sessiya qayta ochilishi mumkin. Backendning o‘zi 12 soatdan ko‘p o‘chiq tursa ham shunday. Yechim — keyingi bosqichda `room.ended` xabari.

## 11. Quruvchiga qoldirilgan

Kutubxona versiyalari, SQL sxema tafsilotlari, modul ichidagi tuzilma, kesh va rate limit algoritmi.
