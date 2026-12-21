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
	@override late final _Translations$join$ru join = _Translations$join$ru._(_root);
	@override late final _Translations$notFound$ru notFound = _Translations$notFound$ru._(_root);
	@override late final _Translations$meetings$ru meetings = _Translations$meetings$ru._(_root);
	@override late final _Translations$auth$ru auth = _Translations$auth$ru._(_root);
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
	@override String get headline => 'Видеовстречи для вашей команды';
	@override String get subtitle => 'Начните новую встречу или присоединитесь по ссылке.';
	@override String get orJoin => 'Присоединиться по ссылке';
	@override String get signInHint => 'Войдите с учётной записью организации, чтобы создавать встречи.';
	@override String get language => 'Язык';
	@override late final _Translations$meet$rejoin$ru rejoin = _Translations$meet$rejoin$ru._(_root);
}

// Path: join
class _Translations$join$ru extends Translations$join$uz {
	_Translations$join$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Вход во встречу';
	@override String subtitle({required Object server}) => 'Сервер: ${server}';
	@override String get name => 'Ваше имя';
	@override String get microphone => 'Микрофон';
	@override String get camera => 'Камера';
	@override String get submit => 'Войти';
	@override String retryIn({required Object seconds}) => 'Повторить через ${seconds} с';
	@override String get home => 'На главную';
	@override String get link => 'Ссылка или код встречи';
	@override String get openLink => 'Присоединиться';
	@override String get linkInvalid => 'Неверная ссылка. Пример: https://meet.ecochain.uz/j/…';
	@override String get linkInsecure => 'Ссылка должна начинаться с https://';
	@override String unknownServer({required Object server}) => 'Подключиться к серверу «${server}»?';
	@override String get unknownServerHint => 'Вы ещё не пользовались этим сервером. Продолжайте, только если доверяете отправителю ссылки.';
	@override String get connect => 'Подключиться';
	@override String asStaff({required Object name}) => 'Вы войдёте как ${name}';
	@override String get asStaffNoName => 'Вы войдёте с учётной записью организации';
	@override String copiedLink({required Object link}) => 'Присоединиться по скопированной ссылке: ${link}';
	@override String get cameraOff => 'Камера выключена';
	@override String get cameraFailed => 'Не удалось открыть камеру';
	@override String get speaker => 'Динамик';
	@override String get systemDefault => 'Системное устройство';
	@override String get devices => 'Устройства';
	@override late final _Translations$join$errors$ru errors = _Translations$join$errors$ru._(_root);
	@override late final _Translations$join$ended$ru ended = _Translations$join$ended$ru._(_root);
}

// Path: notFound
class _Translations$notFound$ru extends Translations$notFound$uz {
	_Translations$notFound$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Страница не найдена';
	@override String get back => 'На главную';
}

// Path: meetings
class _Translations$meetings$ru extends Translations$meetings$uz {
	_Translations$meetings$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get newMeeting => 'Новая встреча';
	@override String get titleLabel => 'Название встречи';
	@override String get guestsAllowed => 'Гости могут войти';
	@override String get lobby => 'Зал ожидания';
	@override String get create => 'Создать';
	@override String get created => 'Встреча готова. Отправьте эту ссылку участникам.';
	@override String get copy => 'Копировать';
	@override String get copied => 'Ссылка скопирована';
	@override String get joinNow => 'Войти сейчас';
	@override String get close => 'Закрыть';
	@override late final _Translations$meetings$errors$ru errors = _Translations$meetings$errors$ru._(_root);
}

// Path: auth
class _Translations$auth$ru extends Translations$auth$uz {
	_Translations$auth$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get signIn => 'Войти';
	@override String get cancel => 'Отмена';
	@override String get signOut => 'Выйти';
	@override String get staff => 'Сотрудник';
	@override String get waiting => 'Завершите вход в браузере';
	@override String get sessionExpired => 'Сессия завершилась. Войдите снова.';
	@override late final _Translations$auth$errors$ru errors = _Translations$auth$errors$ru._(_root);
}

// Path: meet.rejoin
class _Translations$meet$rejoin$ru extends Translations$meet$rejoin$uz {
	_Translations$meet$rejoin$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ваша последняя встреча';
	@override String get left => 'Вы вышли из этой встречи. Возможно, она ещё идёт.';
	@override String get lost => 'Связь прервалась. Возможно, встреча ещё идёт.';
	@override String get closed => 'Приложение было закрыто во время встречи.';
	@override String get go => 'Вернуться';
	@override String get hide => 'Скрыть';
}

// Path: join.errors
class _Translations$join$errors$ru extends Translations$join$errors$uz {
	_Translations$join$errors$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get nameRequired => 'Введите имя.';
	@override String get loginRequired => 'Гостям вход на эту встречу закрыт. Нужна учётная запись организации.';
	@override String get forbidden => 'У вас нет доступа к этой встрече.';
	@override String get licenseLimit => 'Лимит лицензии организации исчерпан. Обратитесь к организатору.';
	@override String get linkNotFound => 'Неверная ссылка. Проверьте её или попросите новую.';
	@override String get notStarted => 'Встреча ещё не началась.';
	@override String get linkExpired => 'Срок действия ссылки истёк или она отозвана. Попросите новую.';
	@override String get meetingEnded => 'Встреча завершена.';
	@override String get rateLimited => 'Слишком много попыток. Немного подождите.';
	@override String get rtcUnavailable => 'Сервер встреч временно недоступен. Попробуйте позже.';
	@override String get authUnavailable => 'Система входа не отвечает. Попробуйте позже.';
	@override String get badRequest => 'Запрос не принят. Попробуйте ещё раз.';
	@override String get connectionFailed => 'Не удалось подключиться к серверу. Проверьте сеть и ссылку.';
	@override String get timeout => 'Сервер не отвечает. Попробуйте ещё раз.';
	@override String get unknown => 'Сервер дал неожиданный ответ. Попробуйте ещё раз.';
	@override String get roomFull => 'На встрече нет свободных мест.';
	@override String get rtcFailed => 'Не удалось подключиться к встрече. Попробуйте ещё раз.';
}

// Path: join.ended
class _Translations$join$ended$ru extends Translations$join$ended$uz {
	_Translations$join$ended$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get left => 'Вы вышли из встречи.';
	@override String get removed => 'Организатор удалил вас из встречи.';
	@override String get replaced => 'Вы вошли с другого устройства.';
	@override String get unauthorized => 'Доступ к встрече закончился. Войдите снова.';
	@override String get connectionLost => 'Связь со встречей потеряна. Войдите снова.';
}

// Path: meetings.errors
class _Translations$meetings$errors$ru extends Translations$meetings$errors$uz {
	_Translations$meetings$errors$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get forbidden => 'У вас нет права создавать встречи.';
	@override String get titleTooLong => 'Название — не более 200 символов.';
}

// Path: auth.errors
class _Translations$auth$errors$ru extends Translations$auth$errors$uz {
	_Translations$auth$errors$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get unavailable => 'Система входа не отвечает. Попробуйте позже.';
	@override String get timedOut => 'Вход занял слишком много времени. Попробуйте ещё раз.';
	@override String get failed => 'Не удалось войти. Попробуйте ещё раз.';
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
			'meet.headline' => 'Видеовстречи для вашей команды',
			'meet.subtitle' => 'Начните новую встречу или присоединитесь по ссылке.',
			'meet.orJoin' => 'Присоединиться по ссылке',
			'meet.signInHint' => 'Войдите с учётной записью организации, чтобы создавать встречи.',
			'meet.language' => 'Язык',
			'meet.rejoin.title' => 'Ваша последняя встреча',
			'meet.rejoin.left' => 'Вы вышли из этой встречи. Возможно, она ещё идёт.',
			'meet.rejoin.lost' => 'Связь прервалась. Возможно, встреча ещё идёт.',
			'meet.rejoin.closed' => 'Приложение было закрыто во время встречи.',
			'meet.rejoin.go' => 'Вернуться',
			'meet.rejoin.hide' => 'Скрыть',
			'join.title' => 'Вход во встречу',
			'join.subtitle' => ({required Object server}) => 'Сервер: ${server}',
			'join.name' => 'Ваше имя',
			'join.microphone' => 'Микрофон',
			'join.camera' => 'Камера',
			'join.submit' => 'Войти',
			'join.retryIn' => ({required Object seconds}) => 'Повторить через ${seconds} с',
			'join.home' => 'На главную',
			'join.link' => 'Ссылка или код встречи',
			'join.openLink' => 'Присоединиться',
			'join.linkInvalid' => 'Неверная ссылка. Пример: https://meet.ecochain.uz/j/…',
			'join.linkInsecure' => 'Ссылка должна начинаться с https://',
			'join.unknownServer' => ({required Object server}) => 'Подключиться к серверу «${server}»?',
			'join.unknownServerHint' => 'Вы ещё не пользовались этим сервером. Продолжайте, только если доверяете отправителю ссылки.',
			'join.connect' => 'Подключиться',
			'join.asStaff' => ({required Object name}) => 'Вы войдёте как ${name}',
			'join.asStaffNoName' => 'Вы войдёте с учётной записью организации',
			'join.copiedLink' => ({required Object link}) => 'Присоединиться по скопированной ссылке: ${link}',
			'join.cameraOff' => 'Камера выключена',
			'join.cameraFailed' => 'Не удалось открыть камеру',
			'join.speaker' => 'Динамик',
			'join.systemDefault' => 'Системное устройство',
			'join.devices' => 'Устройства',
			'join.errors.nameRequired' => 'Введите имя.',
			'join.errors.loginRequired' => 'Гостям вход на эту встречу закрыт. Нужна учётная запись организации.',
			'join.errors.forbidden' => 'У вас нет доступа к этой встрече.',
			'join.errors.licenseLimit' => 'Лимит лицензии организации исчерпан. Обратитесь к организатору.',
			'join.errors.linkNotFound' => 'Неверная ссылка. Проверьте её или попросите новую.',
			'join.errors.notStarted' => 'Встреча ещё не началась.',
			'join.errors.linkExpired' => 'Срок действия ссылки истёк или она отозвана. Попросите новую.',
			'join.errors.meetingEnded' => 'Встреча завершена.',
			'join.errors.rateLimited' => 'Слишком много попыток. Немного подождите.',
			'join.errors.rtcUnavailable' => 'Сервер встреч временно недоступен. Попробуйте позже.',
			'join.errors.authUnavailable' => 'Система входа не отвечает. Попробуйте позже.',
			'join.errors.badRequest' => 'Запрос не принят. Попробуйте ещё раз.',
			'join.errors.connectionFailed' => 'Не удалось подключиться к серверу. Проверьте сеть и ссылку.',
			'join.errors.timeout' => 'Сервер не отвечает. Попробуйте ещё раз.',
			'join.errors.unknown' => 'Сервер дал неожиданный ответ. Попробуйте ещё раз.',
			'join.errors.roomFull' => 'На встрече нет свободных мест.',
			'join.errors.rtcFailed' => 'Не удалось подключиться к встрече. Попробуйте ещё раз.',
			'join.ended.left' => 'Вы вышли из встречи.',
			'join.ended.removed' => 'Организатор удалил вас из встречи.',
			'join.ended.replaced' => 'Вы вошли с другого устройства.',
			'join.ended.unauthorized' => 'Доступ к встрече закончился. Войдите снова.',
			'join.ended.connectionLost' => 'Связь со встречей потеряна. Войдите снова.',
			'notFound.title' => 'Страница не найдена',
			'notFound.back' => 'На главную',
			'meetings.newMeeting' => 'Новая встреча',
			'meetings.titleLabel' => 'Название встречи',
			'meetings.guestsAllowed' => 'Гости могут войти',
			'meetings.lobby' => 'Зал ожидания',
			'meetings.create' => 'Создать',
			'meetings.created' => 'Встреча готова. Отправьте эту ссылку участникам.',
			'meetings.copy' => 'Копировать',
			'meetings.copied' => 'Ссылка скопирована',
			'meetings.joinNow' => 'Войти сейчас',
			'meetings.close' => 'Закрыть',
			'meetings.errors.forbidden' => 'У вас нет права создавать встречи.',
			'meetings.errors.titleTooLong' => 'Название — не более 200 символов.',
			'auth.signIn' => 'Войти',
			'auth.cancel' => 'Отмена',
			'auth.signOut' => 'Выйти',
			'auth.staff' => 'Сотрудник',
			'auth.waiting' => 'Завершите вход в браузере',
			'auth.sessionExpired' => 'Сессия завершилась. Войдите снова.',
			'auth.errors.unavailable' => 'Система входа не отвечает. Попробуйте позже.',
			'auth.errors.timedOut' => 'Вход занял слишком много времени. Попробуйте ещё раз.',
			'auth.errors.failed' => 'Не удалось войти. Попробуйте ещё раз.',
			_ => null,
		};
	}
}
