# Meet’ni `tauapp.uz` serveriga qo‘yish

| Manzil | Nima |
| --- | --- |
| `https://meet.tauapp.uz` | Web ilova; `/api/*` → Meet backend |
| `https://id.tauapp.uz` | Kirish tizimi (Keycloak), o‘zimizniki tayyor bo‘lguncha |
| `https://rtc.tauapp.uz:7443` | RTC server, `/opt/ecochain-rtc` (o‘zgarmaydi) |

HTTPS’ni serverdagi umumiy Caddy beradi (`/opt/discipline/backend`). U Meet’ning alohida `ecochain-meet-edge` tarmog‘iga (`172.30.53.0/24`) qat’iy `172.30.53.2` manzili bilan qo‘shiladi. Backend va Keycloak yo‘naltirilgan headerlarga faqat shu manzildan ishonadi, boshqa loyihalarning konteynerlari bu tarmoqqa kira olmaydi. Fayllar: `/opt/ecochain-meet`.

`/opt` ga faqat root yozadi, shuning uchun papkani bir marta yarating:

```bash
sudo install -d -o deploy -g deploy /opt/ecochain-meet
```

## Birinchi o‘rnatish

Serverda, `/opt/ecochain-rtc/source` dagi kerakli commitdan:

```bash
docker build -f backend/deploy/Dockerfile -t ecochain-meet-backend:$(git rev-parse --short HEAD) .
docker tag ecochain-meet-backend:$(git rev-parse --short HEAD) ecochain-meet-backend:latest
mkdir -p /opt/ecochain-meet/web
cp backend/deploy/{compose.yml,production.toml,keycloak-realm.json,init-keycloak-db.sh,web.Caddyfile} /opt/ecochain-meet/
```

`/opt/ecochain-meet/.env` (`chmod 600`): parollar `openssl rand -hex 24` bilan yaratiladi, RTC qiymatlari `/opt/ecochain-rtc/.env` dan ko‘chiriladi.

```text
POSTGRES_PASSWORD=
KEYCLOAK_DB_PASSWORD=
KEYCLOAK_ADMIN_USER=
KEYCLOAK_ADMIN_PASSWORD=
MEET_RTC_TOKEN_SECRET=   # = ECOCHAIN_RTC_TOKEN_SECRET
MEET_RTC_ADMIN_KEY=      # = ECOCHAIN_RTC_ADMIN_KEY
```

Web ilova kompyuterda yig‘iladi va ko‘chiriladi:

```bash
(cd apps/meet && flutter build web --release --no-web-resources-cdn --dart-define-from-file=env/prod.json)
rsync -a --delete apps/meet/build/web/ deploy@95.111.247.231:/opt/ecochain-meet/web/
```

Ishga tushirish:

```bash
cd /opt/ecochain-meet
docker compose up -d --wait postgres
docker compose run --rm backend ecochain-meet-backend migrate
docker compose run --rm backend ecochain-meet-backend tenant add --external-id ecochain --name Ecochain
docker compose up -d
```

Umumiy Caddy’ni Meet tarmog‘iga ulang. Hozir, qayta ishga tushirmasdan:

```bash
docker network connect --ip 172.30.53.2 ecochain-meet-edge backend-caddy-1
```

Doimiy bo‘lishi uchun `/opt/discipline/backend/docker-compose.prod.yml` da ham (avval nusxasini oling):

```yaml
  caddy:
    networks:
      default:
      notifier:
      ecochain-meet:
        ipv4_address: 172.30.53.2

networks:
  notifier:
    external: true
  ecochain-meet:
    external: true
    name: ecochain-meet-edge
```

Shundan keyin Caddy Meet tarmog‘isiz ishga tushmaydi, xuddi `notifier` dagi kabi: Meet stack undan oldin turishi kerak.

`Caddyfile.snippet` ni `/opt/discipline/backend/deploy/Caddyfile` oxiriga qo‘shing (avval nusxasini oling), keyin:

```bash
docker cp /opt/discipline/backend/deploy/Caddyfile backend-caddy-1:/etc/caddy/Caddyfile
docker exec backend-caddy-1 caddy validate --config /etc/caddy/Caddyfile
docker exec backend-caddy-1 caddy reload --config /etc/caddy/Caddyfile
```

`reload` noto‘g‘ri sozlamani qabul qilmaydi, eski sozlama ishlayveradi. Fayl `deploy/` da ham o‘zgargani uchun keyingi `docker compose build caddy` ham uni oladi.

## Xodimlar

Keycloak admin paneli internetga ochilmagan. SSH tunnel orqali kiriladi:

```bash
ssh -L 8180:127.0.0.1:8180 deploy@95.111.247.231
```

So‘ng `http://localhost:8180/admin/` ni oching (login va parol `.env` da). `ecochain` realm → Users → Add user, keyin Credentials’da parol va Role mapping’da `ecochain-meet` → `meet` ni bering. Administratorga `meet.admin` ham beriladi.

Meet ilovasida xodim logini hali yo‘q, shuning uchun uchrashuv `curl` bilan yaratiladi. Lobby’ni o‘chiring: ilovadan mezbon bo‘lib kirib, kutayotganlarni kiritib bo‘lmaydi.

```bash
read -rs PASSWORD
TOKEN=$(curl -s https://id.tauapp.uz/realms/ecochain/protocol/openid-connect/token \
  -d grant_type=password -d client_id=ecochain-meet -d username=<login> --data-urlencode "password=$PASSWORD" | jq -r .access_token)
curl https://meet.tauapp.uz/api/meetings -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' -d '{"title":"Sinov","lobby_enabled":false}'
```

Ilovada login paydo bo‘lgach, realm’da `directAccessGrantsEnabled` ni o‘chiring.

## Yangilash

Backend: yangi image yig‘ing, `latest` ga belgilang, `docker compose run --rm backend ecochain-meet-backend migrate`, `docker compose up -d backend`. Web: qayta yig‘ib, `rsync` qiling, qayta ishga tushirish kerak emas.

## Orqaga qaytarish

Avval Caddy: Caddyfile va `docker-compose.prod.yml` ning eski nusxalarini qaytaring, `docker cp` va `reload` qiling, so‘ng `docker network disconnect ecochain-meet-edge backend-caddy-1`. Keyin `docker compose down` (ma’lumot `postgres` volume’ida qoladi). Tartib muhim: Caddy ulangan tarmoqni o‘chirib bo‘lmaydi.
