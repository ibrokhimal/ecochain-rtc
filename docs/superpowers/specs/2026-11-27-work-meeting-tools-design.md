# Ish uchrashuvlari uchun instrumentlar

Sana: 2026-11-27
Holat: Foydalanuvchi tomonidan 2026-11-27 tasdiqlandi; implementatsiya boshlandi.

## Maqsad

Ecochain Meet ish uchrashuvlari uchun mo‘ljallangan. Foydalanuvchi ekran
ulashishda ma’lum oynani tanlash, marker bilan chizish va o‘chirishni so‘radi;
keyin suhbatda taklif qilingan barcha instrumentlarni qo‘shishni ma’qulladi.
Natija: taqdimot ustida birgalikda ishlash, uchrashuvni boshqarish va
kelishilgan qarorlarni mas’ul hamda muddatli vazifalarga aylantirish.

## Hozirgi holat

- Asosiy kod `ecochain-rtc`; yonidagi `meet_demo` eski LiveKit prototipi.
- `apps/meet` va `apps/messenger_demo` bitta `ecochain_meeting_ui` va
  `ecochain_rtc` SDK’dan foydalanadi. Sessiyani ekran emas, ilova saqlaydi.
- `RtcSession.startScreenShare` source ID qabul qiladi; tanlovsiz capture
  birinchi monitorni oladi. UI’da oyna/monitor preview tanlagichi yo‘q.
- Ekran asosiy sahnaga chiqadi; lokal pin va desktop/mobile joylashuv bor.
- Rust xona aktori signaling holatiga egalik qiladi. Hozirgi protokolda
  media, join/resume, host uchun remove/end bor; collaboration yo‘q.
- Recording va fayl shifrlash arxitekturada kelajak bosqichi sifatida
  yozilgan. Hozir yozuvchi worker, fayl API yoki transkript xizmati yo‘q.
- iOS Broadcast Extension va Android ekran ulashish servisi README’da
  hali bajarilmagan deb qayd etilgan. Desktop tanlagichi mobil capture
  imkoniyati deb ko‘rsatilmaydi.

## Approaches: variantlar va taklif etilgan tanlov

1. **Mavjud SDK + Rust xona aktorini kengaytirish — tavsiya.** Umumiy UI,
   server tekshiradigan ruxsatlar, join/resume snapshot va bir xil sessiya
   hayot sikli. Media forwarding tez yo‘lidan disk va tashqi xizmatlar ajratiladi.
2. **Alohida collaboration server.** Mustaqil kengayadi, ammo hozircha
   ikkinchi auth, presence va reconnect tizimini moslashtirishga olib keladi.
3. **Tayyor meeting xizmatiga ko‘chish.** Mavjud o‘z SFU/SDK yo‘nalishini
   o‘zgartiradi va bu instrumentlar uchun shart emas.

Tanlov — implementator taklifi; foydalanuvchi texnik variantni hali alohida
tasdiqlamagan. Alohida recording/processing worker 1-variant tarkibida.

## To‘liq funksiyalar doirasi

### Ekran va chizish

- Desktop: monitor/oyna ro‘yxati, thumbnail preview, tanlash, qayta
  yangilash va faol ulashish davomida manbani almashtirish.
- Yangi manba capture bo‘lmasa eski ulashish saqlanadi; native stop,
  oynaning yopilishi, permission rad etilishi UI’da tushunarli ko‘rsatiladi.
  `startScreenShare`ni qayta chaqirishning o‘zi yetmaydi: yangi capture va
  sender replace muvaffaqiyatidan keyingina presentation ID almashtiriladi.
- Qalam, yarim shaffof highlighter, strelka, to‘rtburchak, aylana, matn,
  rang/qalinlik, obyektni o‘chirish, undo/redo va hammasini tozalash.
- Lazer va ishtirokchi nomi bilan rangli kursor; ular vaqtinchalik,
  tarixga va saqlanadigan rasmga kirmaydi.
- Qatnashchi faqat o‘z obyektlarini undo/redo/o‘chira oladi; taqdimotchi
  va host barcha belgilarni tozalashi mumkin. Boshqaning ishini qaytarib
  yubormaslik uchun amallar obyekt ID’si va versiyasiga bog‘lanadi.
- Belgilar video ichidagi 0..1 koordinatalarda, letterbox chetlaridan
  tashqari hisoblanadi. Zoom/pan shu transformni qo‘llaydi.
- Har yangi manba/taqdimot uchun yangi presentation ID. Eski oynaning
  chizmalari yangisida ko‘rinmaydi. Bu ekran kontentiga yopishadigan
  annotation emas: ilova ichida scroll qilinsa chizma ekrandagi joyida qoladi.
- Har tomoshabin uchun mustaqil zoom/pan va to‘liq ekran; boshqalarning
  ko‘rinishini o‘zgartirmaydi. Pointer va zoom rejimlari alohida.
- Chizish meeting ichidagi taqdimot canvas’ida ishlaydi. Boshqa ilova
  oynasi ustida bevosita chizadigan OS overlay bu dastlabki dizaynda yo‘q;
  bu implementator tanlagan chegara, foydalanuvchining alohida talabi emas.
- Pauzada server ekran forwarding’ini ham to‘xtatadi, klientlar eski
  kadrni yashirib “Taqdimot vaqtincha to‘xtatildi” ko‘rsatadi. Davom etish
  keyframe’dan; faqat klientdagi ustki yozuv bilan cheklanmaydi.
  Shu gate recording feed’da ham qo‘llanadi; pauzadagi kontent va yangi
  annotation yozuvga tushmaydi. Pauza oralig‘i playback’da placeholder.
- Joriy ko‘rinishni annotation bilan PNG sifatida saqlash, saqlash joyini
  foydalanuvchi tanlaydi. Lazer/kursor PNG’da yo‘q.

### Taqdimotchi va mezbon

- Host ekran ulashish siyosatini va faol taqdimotchini boshqaradi.
  Taqdimotni topshirish capture’ni avtomatik yoqmaydi: yangi taqdimotchi
  taklifni qabul qilib manba tanlaydi. Bir vaqtning o‘zida bitta taqdimot.
- Chizish ruxsati: faqat taqdimotchi, tanlanganlar yoki barcha qatnashchilar.
  Bekor qilish darhol serverda kuchga kiradi, yarim chiziq ham tekshiriladi.
- Kutish xonasi: media’siz pending sessiya, host qabul/rad qiladi;
  pending qatnashchi meeting snapshot, fayl yoki media olmaydi.
- Qulf yangi kiruvchilarni to‘sadi, mavjud sessiyaning grace ichidagi
  reconnect’ini to‘smaydi. Host kutish xonasi/qulf siyosatini o‘zgartiradi.
- Host bitta yoki barcha qatnashchilarni mute qiladi. Server audio
  forwarding’ini to‘xtatadi va SDK capture’ni yopadi; host remote mikrofonni
  yoqa olmaydi. Foydalanuvchi o‘zi qayta yoqadi.
- Host yo‘qolganda boshqa qatnashchi avtomatik host bo‘lmaydi. Bir nechta
  token bilan tasdiqlangan host bo‘lishi mumkin; siyosat o‘zgarishlari tartibli.

### Birgalikda ishlash

- Umumiy doska: sahifalar, chizma/shakl/matn, yopishqoq eslatma va rasm;
  rasmlar hajmi/type tekshiriladigan meeting attachment API orqali.
- Qo‘l ko‘tarish: server vaqti/tartibi bilan navbat; o‘zi tushirish,
  host navbatdan chiqarishi; qisqa reaksiyalar avtomatik yo‘qoladi.
- So‘rovlar: savol, variantlar, bir ovoz/identity, ochish/yopish va natija.
  Dastlab ochiq ovoz berish; anonimlik va’da qilinmaydi.
- “Tushundim / tushunmadim” tezkor holati va savol-javob paneli;
  savol qo‘shish, ovoz berish, javob yozish va javob berildi belgisi.
- Agenda: tartiblangan mavzular, rejalashtirilgan vaqt, faol mavzu,
  server boshlanish vaqti orqali timer. Agenda boshqaruvi hostga tegishli.
- Umumiy qaydlar: paragraf asosida tahrir, har paragraf revision’i;
  parallel tahrir to‘qnashsa jim overwrite emas, qayta yuklash/tuzatish.
- Qarorlar va vazifalar: matn, mas’ul identity, muddat va holat.
  Muddat kalendar sanasi, timerlar UTC timestamp bilan saqlanadi.
- Uchrashuv yakunida qayd/qaror/vazifa ko‘rinishi va JSON/CSV eksport;
  shu sessiya arxivi keyin qayta ochilishi mumkin.

### Recording, transkript va integratsiyalar

- Host recording boshlaydi/to‘xtatadi. Barcha klientda holat va doimiy
  yozuv indikatori, keyin kirgan qatnashchiga ham ko‘rinadi.
- Worker SFU’dan cheklangan navbat orqali yozadi; disk/encoder/STT
  kutishi xona media aktorini to‘smasligi kerak. Queue to‘lsa yozuv
  aniq xatoga o‘tadi; jonli uchrashuv davom etadi.
- Amaldagi H.264 video, VP8 fallback va Opus audio hisobga olinadi; oldingi umumiy
  WebM/VP8 taxmini tayyor yechim sifatida olinmaydi. Worker natijasi:
  kamera/ekran va audio bilan ijro etiladigan sinxron yozuv, vaqtli
  presentation/annotation/doska hodisalari bilan moslashtirilgan ko‘rinish.
  Recording bosqichi rejasida negotiated codec aniqlash, mux/transcode,
  audio/video clock mapping va playback layout belgilanadi; qo‘llanmagan
  codec jim tushirib qoldirilmaydi, yozuv boshlanishi aniq xato bilan rad etiladi.
- Audio matnga aylantiriladi, vaqt va mavjud speaker ma’lumoti saqlanadi;
  taxminiy speaker yoki xulosa foydalanuvchiga tekshirish uchun ko‘rsatiladi.
  STT natijasidan subtitr va keyingi transkript; xulosa hamda vazifalar
  avval draft, tasdiqsiz rasmiy vazifa yoki tashqi Jira ticket emas.
- STT/xulosa provider’i server konfiguratsiyasi va adapter orqali.
  Aniq provider/credential hali berilmagan; mijoz ichiga kalit qo‘yilmaydi.
  Sozlanmagan xizmat UI’da mavjud emas deb ochiq ko‘rsatiladi.
- Jira uchun loyiha tanlash, vazifani preview qilish va aniq yuborish
  amali; idempotency key takroriy ticket yaratishni oldini oladi.
  Haqiqiy account ulash/yuborish uchun keyin credential kerak bo‘ladi.
  Bu loyiha ishlab chiqilishida foydalanuvchining ulangan Jira’siga
  o‘z-o‘zidan ticket yuborish vakolati sifatida talqin qilinmaydi.

## Holat, protokol va saqlash

- `room/` ichida collaboration moduli va SDK’da alohida immutable model/
  controller. `MeetingView` faqat ko‘rsatadi; ekran yopilsa holat yo‘qolmaydi.
- Server capability ro‘yxati bilan yangi amallarni e’lon qiladi. Eski server
  bilan yangi tugmalar o‘chiq; mavjud join/media protokoli ishlashda qoladi.
- Har durable amal request ID, meeting instance ID, obyekt ID/revision
  bilan keladi. Auth identity serverdan olinadi, klient yuborgan author
  maydoniga ishonilmaydi. Xona ketma-ket revision beradi.
- Join/resume’da mos snapshot, keyin undan keyingi hodisalar;
  gap aniqlansa qayta snapshot. Kutish xonasi uchun alohida cheklangan holat.
- Stroke nuqtalari batch qilinadi, laser/cursor latest-only va TTL bilan.
  Boshlang‘ich limit: 20 cursor update/s, 32 KiB collaboration amal,
  2048 nuqta/stroke va 10 MiB xona snapshot; limitlar konfiguratsiyalanadi.
  Katta snapshot chunk qilinadi, cheklangan umumiy hajm bilan yig‘iladi.
- Qayd/doska/qaror/vazifa/poll/Q&A va yozuv metama’lumotlari serverda
  saqlanadi. Boshlang‘ich saqlash: konfiguratsiyalangan lokal volume’da
  atomik snapshot + journal, bitta yozuvchi; ko‘p instance storage keyingi
  deployment qarori. Acknowledged durable amal fsync’dan so‘ng tasdiqlanadi;
  disk xatosida muvaffaqiyat ko‘rsatilmaydi, live media ishlayveradi.
  Fsync cheklangan alohida writer’da bajariladi; xona aktori uni bloklab
  kutmaydi. Bir meeting’dagi durable amallar pending ketma-ketlikda yuradi,
  tasdiqdan keyin canonical holat/hodisa chiqariladi. Restart’da journal
  dedup kalitlari bilan tiklanadi; yarim yozuv va snapshot chegarasi sinaladi.
- Barcha saqlangan meeting artefaktlari alohida kalit bilan shifrlanadi;
  master key env/KMS’dan, repository yoki loglarda yo‘q. Fayllar HTTP’da
  meeting membership + file ID bo‘yicha tekshiriladi; raw storage path berilmaydi.
- Meeting instance ID xona nomidan alohida: qayta ochilgan bir xil xona
  avvalgi arxivga avtomatik ruxsat bermaydi. Arxivga qisqa muddatli RTC token
  o‘rniga backend bergan archive-read scope’li token talab qilinadi.
  Meeting instance’ni server yaratadi; admit qilingan identity membership’i
  durable saqlanadi. Ishonchli backend alohida archive-token endpoint orqali
  instance + identity’ga token beradi; fayl va attachment endpointlari shu
  instance membership’ini ham tekshiradi. Live room JWT arxivga o‘tmaydi.
- Retention konfiguratsiyada aniq; boshlang‘ich taklif 30 kun. O‘chirish
  worker’i fayl va metama’lumotlarni birga tozalaydi. Bu implementator taklifi.

## Foydalanuvchi ko‘rinishi

Mavjud qoramtir tema va o‘zbekcha matnlar saqlanadi. Desktop’da yon panel,
mobil’da bottom sheet. Asosiy audio/video tugmalari doim yetib boradigan joyda.

```text
[Ecochain Meet]   [Yozilmoqda]                   [Ishtirokchilar]
┌────────────────────────────────┬────────────────────────────┐
│ Taqdimot / umumiy doska         │ Agenda | Qaydlar | Vazifalar│
│                                │ Savollar | So‘rovlar        │
│ [Qalam][Marker][Shakl][Matn]    │ Tanlangan panel mazmuni     │
│ [O‘chirish][Undo][Redo][Lazer]  │                            │
└────────────────────────────────┴────────────────────────────┘
[Mikrofon][Kamera][Ulashish ▾][Qo‘l][Doska][Vositalar][Chiqish]
```

Ko‘p instrumentlar kontekstga qarab ochiladi; barcha tugmalar bir qatorda
siqilmaydi. Klaviatura yorliqlari inputga yozish bilan to‘qnashmaydi,
tooltip va semantik label bo‘ladi. Rangdan tashqari ism/ikon ham ishlatiladi.

## Yetkazish ketma-ketligi va tekshirish

Bu bitta kichik o‘zgarish emas, bir necha bog‘liq ish paketidir.
Barcha doira saqlanadi; har bosqich ishlaydigan va tekshiriladigan holatga keladi.

1. Capability/snapshot/ruxsat poydevori, desktop source picker, manba
   almashtirish, annotation/lazer/zoom/pauza/PNG va taqdimotchi boshqaruvi.
2. Durable state va arxiv, doska/rasmlar, qo‘l/reaksiya, so‘rov va Q&A.
3. Agenda/timer, qaydlar/qarorlar/vazifalar, yakuniy ko‘rinish va eksport.
4. Kutish xonasi, qulf va server-enforced mute; reconnect va legacy testlar.
5. Recording worker, shifrlangan fayllar, ijro/yuklab olish va retention.
6. STT/subtitr/transkript/xulosa adapterlari, Jira preview/yuborish oqimi.

Har bosqichda tegishli Rust/Flutter unit va integratsion testlar,
`cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`,
o‘zgargan paket/ilovalarda `flutter analyze` va `flutter test` bajariladi.
Ikki klientli test annotation, ruxsatni bekor qilish, late join, reconnect,
dedup, to‘qnashuv va unauthorized mutation’ni tekshiradi. Rate-limit test
collaboration yuklamasi media’ni siqib chiqarmasligini o‘lchaydi.

Desktop qurilmada oyna tanlash/almashtirish, HiDPI/letterbox chizmalar,
native capture stop va pauzada haqiqiy forwarding to‘xtashi tekshiriladi.
Recording audio-video sinxronligi, ijro etilishi, codec mosligi, worker/disk
xatosi va boshqa xona fayliga ruxsat yo‘qligi alohida tekshiriladi.
Provider adapter mock testi haqiqiy xizmat bilan ishladi degan xulosa emas;
haqiqiy STT/Jira sinovi faqat sozlangan test hisoblari bilan qayd etiladi.

## Chegaralar va ochiq konfiguratsiya

Bu dizayn production deploy, tashqi pullik hisob ochish yoki mavjud
uchrashuvlarni yozishni avtomatik boshlashni o‘z ichiga olmaydi.
Mobil tizim ekran capture integratsiyasi alohida platforma implementatsiyasi
va haqiqiy qurilma testi bilan yopiladi; desktop bilan teng deb da’vo qilinmaydi.
STT/xulosa provider’i, Jira hisobi va deployment storage/key sozlamalari
real ulash bosqichida kerak; ularga bog‘liq bo‘lmagan ishlarni to‘xtatmaydi.

Ushbu dizayn tasdiqlangach, batafsil implementatsiya rejasi yoziladi va
1-bosqichdan kodlash boshlanadi. Tasdiq barcha kelishilgan funksiyalar
doirasini qamrab oladi; keyingi bosqichlar uchun bir xil ruxsat qayta so‘ralmaydi.

## Dizayn ko‘rigi

Mustaqil builder ko‘rigi dizaynni rejalashtirishga to‘sqinlik qiladigan savol
topmadi. Codec fallback, pauzaning recording’ga ta’siri, canvas chegarasi,
bloklamaydigan durability, archive vakolati va manba almashtirish tranzaksiyasi
bo‘yicha aniqliklar hujjatga kiritildi. Bu implementatsiya yoki qurilma testi emas.
