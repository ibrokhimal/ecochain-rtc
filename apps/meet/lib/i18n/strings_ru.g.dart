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
class TranslationsRu extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsRu({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ru,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ru>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsRu _root = this; // ignore: unused_field

	@override 
	TranslationsRu $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsRu(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$ru common = _Translations$common$ru._(_root);
	@override late final _Translations$errors$ru errors = _Translations$errors$ru._(_root);
	@override late final _Translations$meet$ru meet = _Translations$meet$ru._(_root);
	@override late final _Translations$notFound$ru notFound = _Translations$notFound$ru._(_root);
}

// Path: common
class _Translations$common$ru extends Translations$common$uz {
	_Translations$common$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get ok => 'OK';
	@override String get cancel => 'Отмена';
	@override String get save => 'Сохранить';
	@override String get retry => 'Повторить';
	@override String get yes => 'Да';
	@override String get no => 'Нет';
	@override String get close => 'Закрыть';
	@override String get done => 'Готово';
	@override String get empty => 'Пока здесь пусто';
}

// Path: errors
class _Translations$errors$ru extends Translations$errors$uz {
	_Translations$errors$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get unknown => 'Что-то пошло не так. Попробуйте ещё раз.';
	@override String get noInternet => 'Нет подключения к интернету';
	@override String get timeout => 'Сервер не отвечает. Попробуйте ещё раз.';
	@override String get server => 'Ошибка сервера. Попробуйте позже.';
	@override String get unauthorized => 'Сессия истекла. Войдите снова.';
	@override String get required => 'Обязательное поле';
}

// Path: meet
class _Translations$meet$ru extends Translations$meet$uz {
	_Translations$meet$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ecochain Meet';
	@override String get defaultName => 'Участник Meet';
	@override String get results => 'Итоги встречи';
}

// Path: notFound
class _Translations$notFound$ru extends Translations$notFound$uz {
	_Translations$notFound$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Страница не найдена';
	@override String get back => 'На главную';
}

/// The flat map containing all translations for locale <ru>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsRu {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'common.ok' => 'OK',
			'common.cancel' => 'Отмена',
			'common.save' => 'Сохранить',
			'common.retry' => 'Повторить',
			'common.yes' => 'Да',
			'common.no' => 'Нет',
			'common.close' => 'Закрыть',
			'common.done' => 'Готово',
			'common.empty' => 'Пока здесь пусто',
			'errors.unknown' => 'Что-то пошло не так. Попробуйте ещё раз.',
			'errors.noInternet' => 'Нет подключения к интернету',
			'errors.timeout' => 'Сервер не отвечает. Попробуйте ещё раз.',
			'errors.server' => 'Ошибка сервера. Попробуйте позже.',
			'errors.unauthorized' => 'Сессия истекла. Войдите снова.',
			'errors.required' => 'Обязательное поле',
			'meet.title' => 'Ecochain Meet',
			'meet.defaultName' => 'Участник Meet',
			'meet.results' => 'Итоги встречи',
			'notFound.title' => 'Страница не найдена',
			'notFound.back' => 'На главную',
			_ => null,
		};
	}
}
