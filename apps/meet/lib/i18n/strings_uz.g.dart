///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsUz = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.uz,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <uz>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$common$uz common = Translations$common$uz.internal(_root);
	late final Translations$errors$uz errors = Translations$errors$uz.internal(_root);
	late final Translations$meet$uz meet = Translations$meet$uz.internal(_root);
	late final Translations$join$uz join = Translations$join$uz.internal(_root);
	late final Translations$notFound$uz notFound = Translations$notFound$uz.internal(_root);
	late final Translations$meetings$uz meetings = Translations$meetings$uz.internal(_root);
	late final Translations$auth$uz auth = Translations$auth$uz.internal(_root);
}

// Path: common
class Translations$common$uz {
	Translations$common$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'OK'
	String get ok => 'OK';

	/// uz: 'Bekor qiliş'
	String get cancel => 'Bekor qiliş';

	/// uz: 'Saqlaş'
	String get save => 'Saqlaş';

	/// uz: 'Qayta uriniş'
	String get retry => 'Qayta uriniş';

	/// uz: 'Ha'
	String get yes => 'Ha';

	/// uz: 'Yöq'
	String get no => 'Yöq';

	/// uz: 'Yopiş'
	String get close => 'Yopiş';

	/// uz: 'Tayyor'
	String get done => 'Tayyor';

	/// uz: 'Hozirça heç narsa yöq'
	String get empty => 'Hozirça heç narsa yöq';
}

// Path: errors
class Translations$errors$uz {
	Translations$errors$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Nimadir xato ketdi. Qaytadan urinib köring.'
	String get unknown => 'Nimadir xato ketdi. Qaytadan urinib köring.';

	/// uz: 'Internet aloqasi yöq'
	String get noInternet => 'Internet aloqasi yöq';

	/// uz: 'Server javob bermayapti. Qaytadan urinib köring.'
	String get timeout => 'Server javob bermayapti. Qaytadan urinib köring.';

	/// uz: 'Server xatosi. Birozdan söng urinib köring.'
	String get server => 'Server xatosi. Birozdan söng urinib köring.';

	/// uz: 'Sessiya muddati tugadi. Qaytadan kiring.'
	String get unauthorized => 'Sessiya muddati tugadi. Qaytadan kiring.';

	/// uz: 'Majburiy maydon'
	String get required => 'Majburiy maydon';
}

// Path: meet
class Translations$meet$uz {
	Translations$meet$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Ecochain Meet'
	String get title => 'Ecochain Meet';

	/// uz: 'Meet foydalanuvçisi'
	String get defaultName => 'Meet foydalanuvçisi';

	/// uz: 'Uçraşuv natijalari'
	String get results => 'Uçraşuv natijalari';

	/// uz: 'Jamoangiz uçun video uçraşuvlar'
	String get headline => 'Jamoangiz uçun video uçraşuvlar';

	/// uz: 'Yangi uçraşuv boşlang yoki havola orqali qöşiling.'
	String get subtitle => 'Yangi uçraşuv boşlang yoki havola orqali qöşiling.';

	/// uz: 'Havola orqali qöşiliş'
	String get orJoin => 'Havola orqali qöşiliş';

	/// uz: 'Uçraşuv yaratiş uçun taşkilot hisobingiz bilan kiring.'
	String get signInHint => 'Uçraşuv yaratiş uçun taşkilot hisobingiz bilan kiring.';

	/// uz: 'Til'
	String get language => 'Til';

	late final Translations$meet$rejoin$uz rejoin = Translations$meet$rejoin$uz.internal(_root);
}

// Path: join
class Translations$join$uz {
	Translations$join$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Uçraşuvga kiriş'
	String get title => 'Uçraşuvga kiriş';

	/// uz: 'Server: {server}'
	String subtitle({required Object server}) => 'Server: ${server}';

	/// uz: 'Ismingiz'
	String get name => 'Ismingiz';

	/// uz: 'Mikrofon'
	String get microphone => 'Mikrofon';

	/// uz: 'Kamera'
	String get camera => 'Kamera';

	/// uz: 'Kiriş'
	String get submit => 'Kiriş';

	/// uz: '{seconds} soniyadan söng uriniş'
	String retryIn({required Object seconds}) => '${seconds} soniyadan söng uriniş';

	/// uz: 'Boş sahifa'
	String get home => 'Boş sahifa';

	/// uz: 'Uçraşuv havolasi yoki kodi'
	String get link => 'Uçraşuv havolasi yoki kodi';

	/// uz: 'Qöşiliş'
	String get openLink => 'Qöşiliş';

	/// uz: 'Havola notöğri. Namuna: https://meet.ecochain.uz/j/…'
	String get linkInvalid => 'Havola notöğri. Namuna: https://meet.ecochain.uz/j/…';

	/// uz: 'Havola https:// bilan boşlanişi kerak'
	String get linkInsecure => 'Havola https:// bilan boşlanişi kerak';

	/// uz: '“{server}” serveriga ulanasizmi?'
	String unknownServer({required Object server}) => '“${server}” serveriga ulanasizmi?';

	/// uz: 'Bu serverga hali ulanmagansiz. Faqat havolani yuborgan odamga işonsangiz, davom eting.'
	String get unknownServerHint => 'Bu serverga hali ulanmagansiz. Faqat havolani yuborgan odamga işonsangiz, davom eting.';

	/// uz: 'Ulaniş'
	String get connect => 'Ulaniş';

	/// uz: 'Siz {name} sifatida kirasiz'
	String asStaff({required Object name}) => 'Siz ${name} sifatida kirasiz';

	/// uz: 'Taşkilot hisobingiz bilan kirasiz'
	String get asStaffNoName => 'Taşkilot hisobingiz bilan kirasiz';

	/// uz: 'Nusxalangan havolaga qöşiliş: {link}'
	String copiedLink({required Object link}) => 'Nusxalangan havolaga qöşiliş: ${link}';

	/// uz: 'Kamera öçiq'
	String get cameraOff => 'Kamera öçiq';

	/// uz: 'Kamerani oçib bölmadi'
	String get cameraFailed => 'Kamerani oçib bölmadi';

	/// uz: 'Karnay'
	String get speaker => 'Karnay';

	/// uz: 'Standart qurilma'
	String get systemDefault => 'Standart qurilma';

	/// uz: 'Qurilmalar'
	String get devices => 'Qurilmalar';

	late final Translations$join$errors$uz errors = Translations$join$errors$uz.internal(_root);
	late final Translations$join$ended$uz ended = Translations$join$ended$uz.internal(_root);
}

// Path: notFound
class Translations$notFound$uz {
	Translations$notFound$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Sahifa topilmadi'
	String get title => 'Sahifa topilmadi';

	/// uz: 'Boş sahifaga'
	String get back => 'Boş sahifaga';
}

// Path: meetings
class Translations$meetings$uz {
	Translations$meetings$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Yangi uçraşuv'
	String get newMeeting => 'Yangi uçraşuv';

	/// uz: 'Uçraşuv nomi'
	String get titleLabel => 'Uçraşuv nomi';

	/// uz: 'Mehmonlar kira oladi'
	String get guestsAllowed => 'Mehmonlar kira oladi';

	/// uz: 'Kutiş zali'
	String get lobby => 'Kutiş zali';

	/// uz: 'Yaratiş'
	String get create => 'Yaratiş';

	/// uz: 'Uçraşuv tayyor. Bu havolani qatnaşçilarga yuboring.'
	String get created => 'Uçraşuv tayyor. Bu havolani qatnaşçilarga yuboring.';

	/// uz: 'Nusxalaş'
	String get copy => 'Nusxalaş';

	/// uz: 'Havola nusxalandi'
	String get copied => 'Havola nusxalandi';

	/// uz: 'Hozir kiriş'
	String get joinNow => 'Hozir kiriş';

	/// uz: 'Yopiş'
	String get close => 'Yopiş';

	late final Translations$meetings$errors$uz errors = Translations$meetings$errors$uz.internal(_root);
}

// Path: auth
class Translations$auth$uz {
	Translations$auth$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Kiriş'
	String get signIn => 'Kiriş';

	/// uz: 'Bekor qiliş'
	String get cancel => 'Bekor qiliş';

	/// uz: 'Çiqiş'
	String get signOut => 'Çiqiş';

	/// uz: 'Xodim'
	String get staff => 'Xodim';

	/// uz: 'Brauzerda kirişni yakunlang'
	String get waiting => 'Brauzerda kirişni yakunlang';

	/// uz: 'Sessiya tugadi. Qaytadan kiring.'
	String get sessionExpired => 'Sessiya tugadi. Qaytadan kiring.';

	late final Translations$auth$errors$uz errors = Translations$auth$errors$uz.internal(_root);
}

// Path: meet.rejoin
class Translations$meet$rejoin$uz {
	Translations$meet$rejoin$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Oxirgi uçraşuvingiz'
	String get title => 'Oxirgi uçraşuvingiz';

	/// uz: 'Siz bu uçraşuvdan çiqdingiz. U hali davom etayotgan bölişi mumkin.'
	String get left => 'Siz bu uçraşuvdan çiqdingiz. U hali davom etayotgan bölişi mumkin.';

	/// uz: 'Aloqa uzildi. Uçraşuv hali davom etayotgan bölişi mumkin.'
	String get lost => 'Aloqa uzildi. Uçraşuv hali davom etayotgan bölişi mumkin.';

	/// uz: 'Uçraşuv paytida ilova yopilgan edi.'
	String get closed => 'Uçraşuv paytida ilova yopilgan edi.';

	/// uz: 'Qaytadan kiriş'
	String get go => 'Qaytadan kiriş';

	/// uz: 'Yaşiriş'
	String get hide => 'Yaşiriş';
}

// Path: join.errors
class Translations$join$errors$uz {
	Translations$join$errors$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Ismingizni kiriting.'
	String get nameRequired => 'Ismingizni kiriting.';

	/// uz: 'Bu uçraşuvga mehmonlar kira olmaydi. Taşkilot hisobi kerak.'
	String get loginRequired => 'Bu uçraşuvga mehmonlar kira olmaydi. Taşkilot hisobi kerak.';

	/// uz: 'Bu uçraşuvga kiriş huquqingiz yöq.'
	String get forbidden => 'Bu uçraşuvga kiriş huquqingiz yöq.';

	/// uz: 'Taşkilotning litsenziya limiti tugagan. Taşkilotçiga murojaat qiling.'
	String get licenseLimit => 'Taşkilotning litsenziya limiti tugagan. Taşkilotçiga murojaat qiling.';

	/// uz: 'Havola notöğri. Uni tekşiring yoki yangisini sörang.'
	String get linkNotFound => 'Havola notöğri. Uni tekşiring yoki yangisini sörang.';

	/// uz: 'Uçraşuv hali boşlanmagan.'
	String get notStarted => 'Uçraşuv hali boşlanmagan.';

	/// uz: 'Havola muddati ötgan yoki bekor qilingan. Yangisini sörang.'
	String get linkExpired => 'Havola muddati ötgan yoki bekor qilingan. Yangisini sörang.';

	/// uz: 'Uçraşuv tugagan.'
	String get meetingEnded => 'Uçraşuv tugagan.';

	/// uz: 'Urinişlar juda köp. Biroz kuting.'
	String get rateLimited => 'Urinişlar juda köp. Biroz kuting.';

	/// uz: 'Uçraşuv serveri vaqtinça işlamayapti. Keyinroq urinib köring.'
	String get rtcUnavailable => 'Uçraşuv serveri vaqtinça işlamayapti. Keyinroq urinib köring.';

	/// uz: 'Kiriş tizimi javob bermayapti. Keyinroq urinib köring.'
	String get authUnavailable => 'Kiriş tizimi javob bermayapti. Keyinroq urinib köring.';

	/// uz: 'Sörov qabul qilinmadi. Qaytadan urinib köring.'
	String get badRequest => 'Sörov qabul qilinmadi. Qaytadan urinib köring.';

	/// uz: 'Serverga ulanib bölmadi. Tarmoq va havolani tekşiring.'
	String get connectionFailed => 'Serverga ulanib bölmadi. Tarmoq va havolani tekşiring.';

	/// uz: 'Server javob bermayapti. Qaytadan urinib köring.'
	String get timeout => 'Server javob bermayapti. Qaytadan urinib köring.';

	/// uz: 'Server kutilmagan javob berdi. Qaytadan urinib köring.'
	String get unknown => 'Server kutilmagan javob berdi. Qaytadan urinib köring.';

	/// uz: 'Uçraşuvda böş joy yöq.'
	String get roomFull => 'Uçraşuvda böş joy yöq.';

	/// uz: 'Uçraşuvga ulanib bölmadi. Qaytadan urinib köring.'
	String get rtcFailed => 'Uçraşuvga ulanib bölmadi. Qaytadan urinib köring.';
}

// Path: join.ended
class Translations$join$ended$uz {
	Translations$join$ended$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Siz uçraşuvdan çiqdingiz.'
	String get left => 'Siz uçraşuvdan çiqdingiz.';

	/// uz: 'Mezbon sizni uçraşuvdan çiqardi.'
	String get removed => 'Mezbon sizni uçraşuvdan çiqardi.';

	/// uz: 'Boşqa qurilmadan ulandingiz.'
	String get replaced => 'Boşqa qurilmadan ulandingiz.';

	/// uz: 'Uçraşuvga kiriş ruxsati tugadi. Qaytadan kiring.'
	String get unauthorized => 'Uçraşuvga kiriş ruxsati tugadi. Qaytadan kiring.';

	/// uz: 'Uçraşuv bilan aloqa uzildi. Qaytadan kiring.'
	String get connectionLost => 'Uçraşuv bilan aloqa uzildi. Qaytadan kiring.';
}

// Path: meetings.errors
class Translations$meetings$errors$uz {
	Translations$meetings$errors$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Sizda uçraşuv yaratiş huquqi yöq.'
	String get forbidden => 'Sizda uçraşuv yaratiş huquqi yöq.';

	/// uz: 'Nom 200 belgidan oşmasligi kerak.'
	String get titleTooLong => 'Nom 200 belgidan oşmasligi kerak.';
}

// Path: auth.errors
class Translations$auth$errors$uz {
	Translations$auth$errors$uz.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// uz: 'Kiriş tizimi javob bermayapti. Keyinroq urinib köring.'
	String get unavailable => 'Kiriş tizimi javob bermayapti. Keyinroq urinib köring.';

	/// uz: 'Kiriş juda uzoq davom etdi. Qaytadan urinib köring.'
	String get timedOut => 'Kiriş juda uzoq davom etdi. Qaytadan urinib köring.';

	/// uz: 'Kirib bölmadi. Qaytadan urinib köring.'
	String get failed => 'Kirib bölmadi. Qaytadan urinib köring.';
}

/// The flat map containing all translations for locale <uz>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'common.ok' => 'OK',
			'common.cancel' => 'Bekor qiliş',
			'common.save' => 'Saqlaş',
			'common.retry' => 'Qayta uriniş',
			'common.yes' => 'Ha',
			'common.no' => 'Yöq',
			'common.close' => 'Yopiş',
			'common.done' => 'Tayyor',
			'common.empty' => 'Hozirça heç narsa yöq',
			'errors.unknown' => 'Nimadir xato ketdi. Qaytadan urinib köring.',
			'errors.noInternet' => 'Internet aloqasi yöq',
			'errors.timeout' => 'Server javob bermayapti. Qaytadan urinib köring.',
			'errors.server' => 'Server xatosi. Birozdan söng urinib köring.',
			'errors.unauthorized' => 'Sessiya muddati tugadi. Qaytadan kiring.',
			'errors.required' => 'Majburiy maydon',
			'meet.title' => 'Ecochain Meet',
			'meet.defaultName' => 'Meet foydalanuvçisi',
			'meet.results' => 'Uçraşuv natijalari',
			'meet.headline' => 'Jamoangiz uçun video uçraşuvlar',
			'meet.subtitle' => 'Yangi uçraşuv boşlang yoki havola orqali qöşiling.',
			'meet.orJoin' => 'Havola orqali qöşiliş',
			'meet.signInHint' => 'Uçraşuv yaratiş uçun taşkilot hisobingiz bilan kiring.',
			'meet.language' => 'Til',
			'meet.rejoin.title' => 'Oxirgi uçraşuvingiz',
			'meet.rejoin.left' => 'Siz bu uçraşuvdan çiqdingiz. U hali davom etayotgan bölişi mumkin.',
			'meet.rejoin.lost' => 'Aloqa uzildi. Uçraşuv hali davom etayotgan bölişi mumkin.',
			'meet.rejoin.closed' => 'Uçraşuv paytida ilova yopilgan edi.',
			'meet.rejoin.go' => 'Qaytadan kiriş',
			'meet.rejoin.hide' => 'Yaşiriş',
			'join.title' => 'Uçraşuvga kiriş',
			'join.subtitle' => ({required Object server}) => 'Server: ${server}',
			'join.name' => 'Ismingiz',
			'join.microphone' => 'Mikrofon',
			'join.camera' => 'Kamera',
			'join.submit' => 'Kiriş',
			'join.retryIn' => ({required Object seconds}) => '${seconds} soniyadan söng uriniş',
			'join.home' => 'Boş sahifa',
			'join.link' => 'Uçraşuv havolasi yoki kodi',
			'join.openLink' => 'Qöşiliş',
			'join.linkInvalid' => 'Havola notöğri. Namuna: https://meet.ecochain.uz/j/…',
			'join.linkInsecure' => 'Havola https:// bilan boşlanişi kerak',
			'join.unknownServer' => ({required Object server}) => '“${server}” serveriga ulanasizmi?',
			'join.unknownServerHint' => 'Bu serverga hali ulanmagansiz. Faqat havolani yuborgan odamga işonsangiz, davom eting.',
			'join.connect' => 'Ulaniş',
			'join.asStaff' => ({required Object name}) => 'Siz ${name} sifatida kirasiz',
			'join.asStaffNoName' => 'Taşkilot hisobingiz bilan kirasiz',
			'join.copiedLink' => ({required Object link}) => 'Nusxalangan havolaga qöşiliş: ${link}',
			'join.cameraOff' => 'Kamera öçiq',
			'join.cameraFailed' => 'Kamerani oçib bölmadi',
			'join.speaker' => 'Karnay',
			'join.systemDefault' => 'Standart qurilma',
			'join.devices' => 'Qurilmalar',
			'join.errors.nameRequired' => 'Ismingizni kiriting.',
			'join.errors.loginRequired' => 'Bu uçraşuvga mehmonlar kira olmaydi. Taşkilot hisobi kerak.',
			'join.errors.forbidden' => 'Bu uçraşuvga kiriş huquqingiz yöq.',
			'join.errors.licenseLimit' => 'Taşkilotning litsenziya limiti tugagan. Taşkilotçiga murojaat qiling.',
			'join.errors.linkNotFound' => 'Havola notöğri. Uni tekşiring yoki yangisini sörang.',
			'join.errors.notStarted' => 'Uçraşuv hali boşlanmagan.',
			'join.errors.linkExpired' => 'Havola muddati ötgan yoki bekor qilingan. Yangisini sörang.',
			'join.errors.meetingEnded' => 'Uçraşuv tugagan.',
			'join.errors.rateLimited' => 'Urinişlar juda köp. Biroz kuting.',
			'join.errors.rtcUnavailable' => 'Uçraşuv serveri vaqtinça işlamayapti. Keyinroq urinib köring.',
			'join.errors.authUnavailable' => 'Kiriş tizimi javob bermayapti. Keyinroq urinib köring.',
			'join.errors.badRequest' => 'Sörov qabul qilinmadi. Qaytadan urinib köring.',
			'join.errors.connectionFailed' => 'Serverga ulanib bölmadi. Tarmoq va havolani tekşiring.',
			'join.errors.timeout' => 'Server javob bermayapti. Qaytadan urinib köring.',
			'join.errors.unknown' => 'Server kutilmagan javob berdi. Qaytadan urinib köring.',
			'join.errors.roomFull' => 'Uçraşuvda böş joy yöq.',
			'join.errors.rtcFailed' => 'Uçraşuvga ulanib bölmadi. Qaytadan urinib köring.',
			'join.ended.left' => 'Siz uçraşuvdan çiqdingiz.',
			'join.ended.removed' => 'Mezbon sizni uçraşuvdan çiqardi.',
			'join.ended.replaced' => 'Boşqa qurilmadan ulandingiz.',
			'join.ended.unauthorized' => 'Uçraşuvga kiriş ruxsati tugadi. Qaytadan kiring.',
			'join.ended.connectionLost' => 'Uçraşuv bilan aloqa uzildi. Qaytadan kiring.',
			'notFound.title' => 'Sahifa topilmadi',
			'notFound.back' => 'Boş sahifaga',
			'meetings.newMeeting' => 'Yangi uçraşuv',
			'meetings.titleLabel' => 'Uçraşuv nomi',
			'meetings.guestsAllowed' => 'Mehmonlar kira oladi',
			'meetings.lobby' => 'Kutiş zali',
			'meetings.create' => 'Yaratiş',
			'meetings.created' => 'Uçraşuv tayyor. Bu havolani qatnaşçilarga yuboring.',
			'meetings.copy' => 'Nusxalaş',
			'meetings.copied' => 'Havola nusxalandi',
			'meetings.joinNow' => 'Hozir kiriş',
			'meetings.close' => 'Yopiş',
			'meetings.errors.forbidden' => 'Sizda uçraşuv yaratiş huquqi yöq.',
			'meetings.errors.titleTooLong' => 'Nom 200 belgidan oşmasligi kerak.',
			'auth.signIn' => 'Kiriş',
			'auth.cancel' => 'Bekor qiliş',
			'auth.signOut' => 'Çiqiş',
			'auth.staff' => 'Xodim',
			'auth.waiting' => 'Brauzerda kirişni yakunlang',
			'auth.sessionExpired' => 'Sessiya tugadi. Qaytadan kiring.',
			'auth.errors.unavailable' => 'Kiriş tizimi javob bermayapti. Keyinroq urinib köring.',
			'auth.errors.timedOut' => 'Kiriş juda uzoq davom etdi. Qaytadan urinib köring.',
			'auth.errors.failed' => 'Kirib bölmadi. Qaytadan urinib köring.',
			_ => null,
		};
	}
}
