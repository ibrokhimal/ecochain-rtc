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
	late final Translations$notFound$uz notFound = Translations$notFound$uz.internal(_root);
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
			'notFound.title' => 'Sahifa topilmadi',
			'notFound.back' => 'Boş sahifaga',
			_ => null,
		};
	}
}
