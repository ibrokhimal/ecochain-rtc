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
	@override late final _Translations$join$en join = _Translations$join$en._(_root);
	@override late final _Translations$notFound$en notFound = _Translations$notFound$en._(_root);
	@override late final _Translations$meetings$en meetings = _Translations$meetings$en._(_root);
	@override late final _Translations$auth$en auth = _Translations$auth$en._(_root);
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
	@override String get headline => 'Video meetings for your team';
	@override String get subtitle => 'Start a new meeting or join one with a link.';
	@override String get orJoin => 'Join with a link';
	@override String get signInHint => 'Sign in with your organization account to create meetings.';
	@override String get language => 'Language';
	@override late final _Translations$meet$rejoin$en rejoin = _Translations$meet$rejoin$en._(_root);
}

// Path: join
class _Translations$join$en extends Translations$join$uz {
	_Translations$join$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Join the meeting';
	@override String subtitle({required Object server}) => 'Server: ${server}';
	@override String get name => 'Your name';
	@override String get microphone => 'Microphone';
	@override String get camera => 'Camera';
	@override String get submit => 'Join';
	@override String retryIn({required Object seconds}) => 'Try again in ${seconds} s';
	@override String get home => 'Home';
	@override String get link => 'Meeting link or code';
	@override String get openLink => 'Join';
	@override String get linkInvalid => 'The link is wrong. Example: https://meet.ecochain.uz/j/…';
	@override String get linkInsecure => 'The link must start with https://';
	@override String unknownServer({required Object server}) => 'Connect to the server “${server}”?';
	@override String get unknownServerHint => 'You have not used this server before. Continue only if you trust whoever sent the link.';
	@override String get connect => 'Connect';
	@override String asStaff({required Object name}) => 'You join as ${name}';
	@override String get asStaffNoName => 'You join with your organization account';
	@override String copiedLink({required Object link}) => 'Join the copied link: ${link}';
	@override String get cameraOff => 'Camera is off';
	@override String get cameraFailed => 'The camera could not be opened';
	@override String get speaker => 'Speaker';
	@override String get systemDefault => 'System default';
	@override String get devices => 'Devices';
	@override late final _Translations$join$errors$en errors = _Translations$join$errors$en._(_root);
	@override late final _Translations$join$ended$en ended = _Translations$join$ended$en._(_root);
}

// Path: notFound
class _Translations$notFound$en extends Translations$notFound$uz {
	_Translations$notFound$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Page not found';
	@override String get back => 'Go home';
}

// Path: meetings
class _Translations$meetings$en extends Translations$meetings$uz {
	_Translations$meetings$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get newMeeting => 'New meeting';
	@override String get titleLabel => 'Meeting name';
	@override String get guestsAllowed => 'Guests can join';
	@override String get lobby => 'Waiting room';
	@override String get create => 'Create';
	@override String get created => 'The meeting is ready. Send this link to the participants.';
	@override String get copy => 'Copy';
	@override String get copied => 'Link copied';
	@override String get joinNow => 'Join now';
	@override String get close => 'Close';
	@override late final _Translations$meetings$errors$en errors = _Translations$meetings$errors$en._(_root);
}

// Path: auth
class _Translations$auth$en extends Translations$auth$uz {
	_Translations$auth$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get signIn => 'Sign in';
	@override String get cancel => 'Cancel';
	@override String get signOut => 'Sign out';
	@override String get staff => 'Staff member';
	@override String get waiting => 'Finish signing in in the browser';
	@override String get sessionExpired => 'Your session has ended. Sign in again.';
	@override late final _Translations$auth$errors$en errors = _Translations$auth$errors$en._(_root);
}

// Path: meet.rejoin
class _Translations$meet$rejoin$en extends Translations$meet$rejoin$uz {
	_Translations$meet$rejoin$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Your last meeting';
	@override String get left => 'You left this meeting. It may still be going on.';
	@override String get lost => 'The connection was lost. The meeting may still be going on.';
	@override String get closed => 'The app was closed during this meeting.';
	@override String get go => 'Rejoin';
	@override String get hide => 'Hide';
}

// Path: join.errors
class _Translations$join$errors$en extends Translations$join$errors$uz {
	_Translations$join$errors$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get nameRequired => 'Enter your name.';
	@override String get loginRequired => 'Guests cannot join this meeting. You need an account of the organization.';
	@override String get forbidden => 'You do not have access to this meeting.';
	@override String get licenseLimit => 'The organization has reached its license limit. Contact the organizer.';
	@override String get linkNotFound => 'The link is wrong. Check it or ask for a new one.';
	@override String get notStarted => 'The meeting has not started yet.';
	@override String get linkExpired => 'The link has expired or was revoked. Ask for a new one.';
	@override String get meetingEnded => 'The meeting is over.';
	@override String get rateLimited => 'Too many attempts. Wait a little.';
	@override String get rtcUnavailable => 'The meeting server is temporarily unavailable. Try again later.';
	@override String get authUnavailable => 'The sign-in system is not responding. Try again later.';
	@override String get badRequest => 'The request was not accepted. Please try again.';
	@override String get connectionFailed => 'Could not connect to the server. Check the network and the link.';
	@override String get timeout => 'The server is not responding. Please try again.';
	@override String get unknown => 'The server gave an unexpected answer. Please try again.';
	@override String get roomFull => 'The meeting is full.';
	@override String get rtcFailed => 'Could not connect to the meeting. Please try again.';
}

// Path: join.ended
class _Translations$join$ended$en extends Translations$join$ended$uz {
	_Translations$join$ended$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get left => 'You left the meeting.';
	@override String get removed => 'The host removed you from the meeting.';
	@override String get replaced => 'You joined from another device.';
	@override String get unauthorized => 'Your access to the meeting has ended. Join again.';
	@override String get connectionLost => 'The connection to the meeting was lost. Join again.';
}

// Path: meetings.errors
class _Translations$meetings$errors$en extends Translations$meetings$errors$uz {
	_Translations$meetings$errors$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get forbidden => 'You are not allowed to create meetings.';
	@override String get titleTooLong => 'The name can be at most 200 characters.';
}

// Path: auth.errors
class _Translations$auth$errors$en extends Translations$auth$errors$uz {
	_Translations$auth$errors$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get unavailable => 'The sign-in system is not responding. Try again later.';
	@override String get timedOut => 'Signing in took too long. Please try again.';
	@override String get failed => 'Could not sign in. Please try again.';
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
			'meet.headline' => 'Video meetings for your team',
			'meet.subtitle' => 'Start a new meeting or join one with a link.',
			'meet.orJoin' => 'Join with a link',
			'meet.signInHint' => 'Sign in with your organization account to create meetings.',
			'meet.language' => 'Language',
			'meet.rejoin.title' => 'Your last meeting',
			'meet.rejoin.left' => 'You left this meeting. It may still be going on.',
			'meet.rejoin.lost' => 'The connection was lost. The meeting may still be going on.',
			'meet.rejoin.closed' => 'The app was closed during this meeting.',
			'meet.rejoin.go' => 'Rejoin',
			'meet.rejoin.hide' => 'Hide',
			'join.title' => 'Join the meeting',
			'join.subtitle' => ({required Object server}) => 'Server: ${server}',
			'join.name' => 'Your name',
			'join.microphone' => 'Microphone',
			'join.camera' => 'Camera',
			'join.submit' => 'Join',
			'join.retryIn' => ({required Object seconds}) => 'Try again in ${seconds} s',
			'join.home' => 'Home',
			'join.link' => 'Meeting link or code',
			'join.openLink' => 'Join',
			'join.linkInvalid' => 'The link is wrong. Example: https://meet.ecochain.uz/j/…',
			'join.linkInsecure' => 'The link must start with https://',
			'join.unknownServer' => ({required Object server}) => 'Connect to the server “${server}”?',
			'join.unknownServerHint' => 'You have not used this server before. Continue only if you trust whoever sent the link.',
			'join.connect' => 'Connect',
			'join.asStaff' => ({required Object name}) => 'You join as ${name}',
			'join.asStaffNoName' => 'You join with your organization account',
			'join.copiedLink' => ({required Object link}) => 'Join the copied link: ${link}',
			'join.cameraOff' => 'Camera is off',
			'join.cameraFailed' => 'The camera could not be opened',
			'join.speaker' => 'Speaker',
			'join.systemDefault' => 'System default',
			'join.devices' => 'Devices',
			'join.errors.nameRequired' => 'Enter your name.',
			'join.errors.loginRequired' => 'Guests cannot join this meeting. You need an account of the organization.',
			'join.errors.forbidden' => 'You do not have access to this meeting.',
			'join.errors.licenseLimit' => 'The organization has reached its license limit. Contact the organizer.',
			'join.errors.linkNotFound' => 'The link is wrong. Check it or ask for a new one.',
			'join.errors.notStarted' => 'The meeting has not started yet.',
			'join.errors.linkExpired' => 'The link has expired or was revoked. Ask for a new one.',
			'join.errors.meetingEnded' => 'The meeting is over.',
			'join.errors.rateLimited' => 'Too many attempts. Wait a little.',
			'join.errors.rtcUnavailable' => 'The meeting server is temporarily unavailable. Try again later.',
			'join.errors.authUnavailable' => 'The sign-in system is not responding. Try again later.',
			'join.errors.badRequest' => 'The request was not accepted. Please try again.',
			'join.errors.connectionFailed' => 'Could not connect to the server. Check the network and the link.',
			'join.errors.timeout' => 'The server is not responding. Please try again.',
			'join.errors.unknown' => 'The server gave an unexpected answer. Please try again.',
			'join.errors.roomFull' => 'The meeting is full.',
			'join.errors.rtcFailed' => 'Could not connect to the meeting. Please try again.',
			'join.ended.left' => 'You left the meeting.',
			'join.ended.removed' => 'The host removed you from the meeting.',
			'join.ended.replaced' => 'You joined from another device.',
			'join.ended.unauthorized' => 'Your access to the meeting has ended. Join again.',
			'join.ended.connectionLost' => 'The connection to the meeting was lost. Join again.',
			'notFound.title' => 'Page not found',
			'notFound.back' => 'Go home',
			'meetings.newMeeting' => 'New meeting',
			'meetings.titleLabel' => 'Meeting name',
			'meetings.guestsAllowed' => 'Guests can join',
			'meetings.lobby' => 'Waiting room',
			'meetings.create' => 'Create',
			'meetings.created' => 'The meeting is ready. Send this link to the participants.',
			'meetings.copy' => 'Copy',
			'meetings.copied' => 'Link copied',
			'meetings.joinNow' => 'Join now',
			'meetings.close' => 'Close',
			'meetings.errors.forbidden' => 'You are not allowed to create meetings.',
			'meetings.errors.titleTooLong' => 'The name can be at most 200 characters.',
			'auth.signIn' => 'Sign in',
			'auth.cancel' => 'Cancel',
			'auth.signOut' => 'Sign out',
			'auth.staff' => 'Staff member',
			'auth.waiting' => 'Finish signing in in the browser',
			'auth.sessionExpired' => 'Your session has ended. Sign in again.',
			'auth.errors.unavailable' => 'The sign-in system is not responding. Try again later.',
			'auth.errors.timedOut' => 'Signing in took too long. Please try again.',
			'auth.errors.failed' => 'Could not sign in. Please try again.',
			_ => null,
		};
	}
}
