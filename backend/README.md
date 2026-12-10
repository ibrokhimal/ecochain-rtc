# Ecochain Meet backend

Uchrashuv va havola yaratadi, havola orqali kirganlarga RTC token beradi. Kelishuv: [MEETING_LINKS.md](../docs/MEETING_LINKS.md). Dizayn: [2026-12-10-meet-backend-design.md](../docs/superpowers/specs/2026-12-10-meet-backend-design.md).

Parollar bu yerda saqlanmaydi: xodimni tashqi kirish tizimining (OIDC) imzolangan tokeni tanitadi.

## Development

Docker, Rust va Flutter kerak. Buyruqlar `backend/` papkasidan beriladi; RTC server, backend va web har biri alohida terminalda turadi.

```bash
docker compose -f dev/compose.yml up -d --wait postgres
docker compose -f dev/compose.yml up -d keycloak
cargo run -- --config dev/meet.toml migrate
cargo run -- --config dev/meet.toml tenant add --external-id ecochain --name Ecochain
```

```bash
cargo run --manifest-path ../server/Cargo.toml -- serve --config ../server/config/development.toml
```

```bash
cargo run -- --config dev/meet.toml serve
```

```bash
(cd ../apps/meet && flutter build web --dart-define-from-file=env/dev.json)
python3 dev/web.py ../apps/meet/build/web
```

Keycloak’dagi sinov xodimlari: `aziza` (`meet`), `admin` (`meet`, `meet.admin`), `noaccess`; parollari [keycloak-realm.json](dev/keycloak-realm.json) da. Ilovada xodim logini hali yo‘q, shuning uchun uchrashuv `curl` bilan yaratiladi:

```bash
TOKEN=$(curl -s localhost:8180/realms/ecochain/protocol/openid-connect/token \
  -d grant_type=password -d client_id=ecochain-meet -d username=aziza -d password=dev | jq -r .access_token)
curl localhost:8095/api/meetings -H "Authorization: Bearer $TOKEN" -d '{"title":"Sinov","lobby_enabled":false}'
```

Javobdagi `url` ni brauzerda oching.

## Testlar

Har bir test o‘ziga alohida baza yaratadi, development ma’lumotiga tegmaydi.

```bash
DATABASE_URL=postgres://meet:meet@127.0.0.1:5434/meet cargo test
```

## Production

* Sozlama namunasi — [production.example.toml](production.example.toml). Maxfiy qiymatlar faqat muhit o‘zgaruvchilarida.
* Faqat bitta nusxada ishlating: rate limit hisoblagichlari xotirada.
* Yangi versiyadan oldin `migrate` ni bajaring.
* Teskari proksi: `/api/*` → backend, qolgan yo‘llar → web ilova (`/j/*` uchun ham `index.html`). Proksi `X-Forwarded-For` ga klient manzilini yozsin, uning IP’si `trusted_proxies` da bo‘lsin. `/j/<kod>` logga tushmasin, sahifalar `Referrer-Policy: no-referrer` bilan berilsin.
* `/healthz` — jarayon tirik, `/readyz` — baza va sxema tayyor.

### Kirish tizimidan talab

OIDC discovery; RS256 yoki ES256 bilan imzolangan access token, muddati 5–10 daqiqa.

| Claim | Qiymat |
| --- | --- |
| `aud` | `oidc.audience` |
| `sub` | Xodimning o‘zgarmas ID’si |
| `name` | To‘liq ism |
| `org_id` | `tenant add --external-id` dagi qiymat (`single_tenant` da kerak emas) |
| `access` | `["meet"]`; administrator uchun `["meet", "meet.admin"]` |
