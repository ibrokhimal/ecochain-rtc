///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsEn extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsEn _root = this; // ignore: unused_field

	@override 
	TranslationsEn $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$en common = _Translations$common$en._(_root);
	@override late final _Translations$errors$en errors = _Translations$errors$en._(_root);
	@override late final _Translations$meet$en meet = _Translations$meet$en._(_root);
	@override late final _Translations$notFound$en notFound = _Translations$notFound$en._(_root);
}

// Path: common
class _Translations$common$en extends Translations$common$uz {
	_Translations$common$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get ok => 'OK';
	@override String get cancel => 'Cancel';
	@override String get save => 'Save';
	@override String get retry => 'Try again';
	@override String get yes => 'Yes';
	@override String get no => 'No';
	@override String get close => 'Close';
	@override String get done => 'Done';
	@override String get empty => 'Nothing here yet';
}

// Path: errors
class _Translations$errors$en extends Translations$errors$uz {
	_Translations$errors$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get unknown => 'Something went wrong. Please try again.';
	@override String get noInternet => 'No internet connection';
	@override String get timeout => 'The server is not responding. Please try again.';
	@override String get server => 'Server error. Please try again later.';
	@override String get unauthorized => 'Your session has expired. Please sign in again.';
	@override String get required => 'Required field';
}

// Path: meet
class _Translations$meet$en extends Translations$meet$uz {
	_Translations$meet$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ecochain Meet';
	@override String get defaultName => 'Meet user';
	@override String get results => 'Meeting results';
}

// Path: notFound
class _Translations$notFound$en extends Translations$notFound$uz {
	_Translations$notFound$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Page not found';
	@override String get back => 'Go home';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'common.ok' => 'OK',
			'common.cancel' => 'Cancel',
			'common.save' => 'Save',
			'common.retry' => 'Try again',
			'common.yes' => 'Yes',
			'common.no' => 'No',
			'common.close' => 'Close',
			'common.done' => 'Done',
			'common.empty' => 'Nothing here yet',
			'errors.unknown' => 'Something went wrong. Please try again.',
			'errors.noInternet' => 'No internet connection',
			'errors.timeout' => 'The server is not responding. Please try again.',
			'errors.server' => 'Server error. Please try again later.',
			'errors.unauthorized' => 'Your session has expired. Please sign in again.',
			'errors.required' => 'Required field',
			'meet.title' => 'Ecochain Meet',
			'meet.defaultName' => 'Meet user',
			'meet.results' => 'Meeting results',
			'notFound.title' => 'Page not found',
			'notFound.back' => 'Go home',
			_ => null,
		};
	}
}
