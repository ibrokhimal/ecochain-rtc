# RTC server: yozib olishni yoqish

Server `/opt/ecochain-rtc` da ishlaydi. Bu yo‘riqnoma ishlab turgan serverga yozib olishni qo‘shadi.

`[storage]` yoqilgach, faqat yozuvlar emas, **har bir uchrashuvning** doska, vazifa va qarorlari ham shifrlanib, 30 kun saqlanadi (`retention_days`).

## 1. Tayyorgarlik

Diskda joy borligini tekshiring. Bitta yozuvning kirish hajmi ko‘pi bilan 4 GB (`max_bytes`), tayyorlash paytida undan bir necha baravar ko‘p joy kerak bo‘lishi mumkin:

```bash
df -h /opt
```

Papkani konteyner foydalanuvchisi (`1001`, ya’ni `deploy`) nomidan yarating. Aks holda Docker uni root nomidan yaratadi va server ishga tushmaydi:

```bash
sudo install -d -o 1001 -g 1001 -m 700 /opt/ecochain-rtc/data
```

Shifrlash kalitini **bir marta** yarating:

```bash
cd /opt/ecochain-rtc
grep -q '^ECOCHAIN_ARCHIVE_MASTER_KEY=' .env || (umask 077; echo "ECOCHAIN_ARCHIVE_MASTER_KEY=$(openssl rand -base64 32)" >> .env)
```

Kalitning nusxasini serverdan tashqarida, parol menejerida saqlang. Kalit yo‘qolsa yoki o‘zgarsa, eski yozuvlar ochilmaydi. `data` nusxasi va kalitni alohida joylarda saqlang.

## 2. Yangilash

Hozirgi image va sozlamalardan nusxa oling:

```bash
docker tag ecochain-rtc:latest ecochain-rtc:before-recording
cp compose.yml compose.yml.before-recording
cp production.toml production.toml.before-recording
```

`/opt/ecochain-rtc/source` dagi kerakli commitdan image yig‘ing va fayllarni ko‘chiring:

```bash
cd /opt/ecochain-rtc/source/server
docker build -f deploy/docker/Dockerfile -t ecochain-rtc:$(git rev-parse --short HEAD) .
docker tag ecochain-rtc:$(git rev-parse --short HEAD) ecochain-rtc:latest
diff deploy/docker/production.toml /opt/ecochain-rtc/production.toml
diff deploy/docker/compose.yml /opt/ecochain-rtc/compose.yml
```

`diff` faqat yozib olish qatorlarini ko‘rsatsa, ko‘chiring. Serverda boshqa o‘zgarish bo‘lsa, uni saqlab, yangi qatorlarni qo‘lda qo‘shing.

```bash
cp deploy/docker/{compose.yml,production.toml} /opt/ecochain-rtc/
```

Qayta ishga tushirish hamma uchrashuvni uzadi va tugallanmagan yozuvlarni `failed` qiladi. Uchrashuv yo‘q paytda bajaring:

```bash
cd /opt/ecochain-rtc
docker compose up -d
docker compose logs --tail 30 rtc
curl -fsS https://rtc.tauapp.uz:7443/healthz
```

## 3. Tekshirish

macOS yoki Windows ilovasida uchrashuv yarating va host bo‘lib kiring: **Yana → Yozib oliş**. Bir daqiqadan keyin to‘xtating, tayyor bo‘lgach natijalar sahifasida yozuvni oching.

## Cheklovlar

* **Web ilova** (`meet.tauapp.uz`) yozib olishni boshlay oladi, lekin yozuvni ocholmaydi: arxiv boshqa manzilda (`rtc.tauapp.uz:7443`) va server brauzerga bunga ruxsat (CORS) bermaydi.
* FFmpeg jonli uchrashuvlarga xalaqit bermasligi uchun bitta yadroda, eng past ustuvorlikda ishlaydi (`ffmpeg-background`). Uzun yozuv shuning uchun sekin tayyor bo‘ladi: sinovda (Apple M yadrosi, to‘rtta 720p kamera) 1 soatlik uchrashuvga H.264’da taxminan 35 daqiqa, VP8’da 2 soat to‘g‘ri keldi. Serverda bundan sekinroq bo‘lishi mumkin. Xotira yetmasa, birinchi bo‘lib FFmpeg to‘xtatiladi va yozuv `failed` bo‘ladi.
* Yozuv tayyorlanayotganda `data/processing` dagi media shifrlanmagan bo‘ladi, keyin o‘chiriladi.
* Bitta yozuv ko‘pi bilan 4 soat (`max_duration_secs`).

## Orqaga qaytarish

```bash
cd /opt/ecochain-rtc
docker tag ecochain-rtc:before-recording ecochain-rtc:latest
cp compose.yml.before-recording compose.yml
cp production.toml.before-recording production.toml
docker compose up -d
```

`data` va kalitni o‘chirmang: qayta yoqilganda eski yozuvlar ochiladi.
