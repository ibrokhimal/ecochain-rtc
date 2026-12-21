import 'package:ecochain_rtc/ecochain_rtc.dart';

import 'package:flutter/foundation.dart';

/// The text of [MeetingStrings.language]: Uzbek, Russian or English.
String tr(String uz, String ru, String en) => switch (MeetingStrings.language) {
  'ru' => ru,
  'en' => en,
  _ => uz,
};

/// User facing texts in Uzbek, Russian and English. The app sets
/// [language]; the meeting screens rebuild when it changes.
abstract final class MeetingStrings {
  /// Language of the meeting screens; notifies when it changes.
  static final ValueNotifier<String> languageListenable = ValueNotifier('uz');

  /// `uz` (default), `ru` or `en`.
  static String get language => languageListenable.value;

  /// Takes a language code such as `ru` or `ru-RU`; an unknown one means English.
  static set language(String code) {
    final short = code.split(RegExp('[-_]')).first.toLowerCase();
    languageListenable.value = switch (short) {
      'uz' || 'ru' || 'en' => short,
      _ => 'en',
    };
  }

  /// Join button.
  static String get join => tr('Qo‘shilish', 'Присоединиться', 'Join');

  /// Leave button.
  static String get leave => tr('Chiqish', 'Выйти', 'Leave');

  /// End meeting button (host).
  static String get endForAll => tr('Hamma uchun yakunlash', 'Завершить для всех', 'End for everyone');

  /// Microphone label.
  static String get microphone => tr('Mikrofon', 'Микрофон', 'Microphone');

  /// Camera label.
  static String get camera => tr('Kamera', 'Камера', 'Camera');

  /// Tooltip of the arrow that lists the microphones.
  static String get chooseMicrophone => tr('Mikrofonni tanlash', 'Выбрать микрофон', 'Choose microphone');

  /// Tooltip of the arrow that lists the microphones and the speakers.
  static String get chooseAudio =>
      tr('Mikrofon va karnayni tanlash', 'Выбрать микрофон и динамик', 'Choose microphone and speaker');

  /// Tooltip of the arrow that lists the cameras.
  static String get chooseCamera => tr('Kamerani tanlash', 'Выбрать камеру', 'Choose camera');

  /// Section of the microphone menu that picks where the call is heard.
  static String get speaker => tr('Karnay', 'Динамик', 'Speaker');

  /// The phone's loudspeaker (hands-free).
  static String get loudspeaker => tr('Baland karnay', 'Громкая связь', 'Loudspeaker');

  /// The phone's earpiece, held to the ear.
  static String get earpiece => tr('Telefon dinamigi', 'Разговорный динамик', 'Phone earpiece');

  /// Wired headphones.
  static String get headphones => tr('Quloqchin', 'Наушники', 'Headphones');

  /// Shown in the device list when there is nothing to choose from.
  static String get noDevices => tr('Qurilma topilmadi', 'Устройства не найдены', 'No devices found');

  /// Switch camera tooltip.
  static String get switchCamera => tr('Kamerani almashtirish', 'Сменить камеру', 'Switch camera');

  /// Screen share label.
  static String get screen => tr('Ekran', 'Экран', 'Screen');

  /// The screen picker was closed, or the browser or OS refused the capture.
  static String get screenShareDenied => tr(
    'Ekran ulashilmadi: tanlash bekor qilindi yoki ruxsat berilmadi.',
    'Экран не показан: выбор отменён или доступ не разрешён.',
    'The screen was not shared: the choice was cancelled or permission was denied.',
  );

  /// Presentation offer on a device that cannot share its screen.
  static String get screenShareUnsupported => tr(
    'Sizga taqdimot qilish taklif qilindi, lekin bu qurilmada ekran ulashib bo‘lmaydi. Uchrashuvga kompyuterdan kiring.',
    'Вам предложили провести презентацию, но на этом устройстве нельзя показать экран. Войдите во встречу с компьютера.',
    'You were invited to present, but this device cannot share its screen. Join the meeting from a computer.',
  );

  /// Participants label.
  static String get participants => tr('Ishtirokchilar', 'Участники', 'Participants');

  /// Top bar button that copies the meeting link.
  static String get copyLink => tr('Havolani nusxalash', 'Скопировать ссылку', 'Copy link');

  /// Top bar button of participants, raised hands and guests asking to join.
  static String get users => tr('Foydalanuvchilar', 'Пользователи', 'People');

  /// Top bar button of notes, agenda, tasks, decisions, questions and polls.
  static String get materials => tr('Materiallar', 'Материалы', 'Materials');

  /// Top bar button of the settings.
  static String get settings => tr('Sozlamalar', 'Настройки', 'Settings');

  /// Shown after the meeting link was copied.
  static String get linkCopied => tr('Havola nusxalandi', 'Ссылка скопирована', 'Link copied');

  /// Local participant suffix.
  static String get you => tr('(siz)', '(вы)', '(you)');

  /// Server URL field.
  static String get serverUrl => tr('Server manzili', 'Адрес сервера', 'Server address');

  /// Token field.
  static String get token => tr('Xona tokeni', 'Токен комнаты', 'Room token');

  /// Dev token button.
  static String get devToken => tr('Development token olish', 'Получить токен разработки', 'Get a development token');

  /// Room field.
  static String get room => tr('Xona', 'Комната', 'Room');

  /// Name field.
  static String get name => tr('Ism', 'Имя', 'Name');

  /// Host checkbox.
  static String get host => tr('Mezbon sifatida', 'Как организатор', 'As host');

  /// Status line for a state.
  static String state(RtcConnectionState state) => switch (state) {
    RtcConnectionState.idle => tr('Ulanmagan', 'Не подключено', 'Not connected'),
    RtcConnectionState.connecting => tr('Ulanmoqda…', 'Подключение…', 'Connecting…'),
    RtcConnectionState.connected => tr('Uchrashuv faol', 'Встреча идёт', 'Meeting in progress'),
    RtcConnectionState.reconnecting => tr('Aloqa tiklanmoqda…', 'Восстановление связи…', 'Reconnecting…'),
    RtcConnectionState.disconnected => tr('Uchrashuv tugadi', 'Встреча завершена', 'Meeting ended'),
  };

  /// The meeting as a call of the phone (lock screen, notification).
  static RtcSystemCall systemCall(String title) => RtcSystemCall(
    title: title,
    ongoingText: tr('Uchrashuv davom etmoqda', 'Встреча продолжается', 'Meeting in progress'),
    pausedText: tr(
      'Mikrofon va kamera vaqtincha yopiq',
      'Микрофон и камера временно выключены',
      'Microphone and camera are paused',
    ),
    muteLabel: tr('Ovozsiz', 'Без звука', 'Mute'),
    unmuteLabel: tr('Ovozli', 'Со звуком', 'Unmute'),
    hangUpLabel: leave,
  );

  /// Shown while the SDK sends nothing.
  static String paused(RtcSendPauseReason reason) => switch (reason) {
    RtcSendPauseReason.phoneCall => tr(
      'Telefon qo‘ng‘irog‘i: audio va video yuborilmayapti',
      'Телефонный звонок: аудио и видео не передаются',
      'Phone call: audio and video are not being sent',
    ),
    RtcSendPauseReason.screenLocked => tr(
      'Ekran qulflangan: audio va video yuborilmayapti',
      'Экран заблокирован: аудио и видео не передаются',
      'Screen locked: audio and video are not being sent',
    ),
  };

  /// Explanation of why a session ended.
  static String reason(RtcDisconnectReason? reason) => switch (reason) {
    RtcDisconnectReason.left ||
    null => tr('Siz uchrashuvdan chiqdingiz.', 'Вы вышли из встречи.', 'You left the meeting.'),
    RtcDisconnectReason.roomEnded => tr(
      'Mezbon uchrashuvni yakunladi.',
      'Организатор завершил встречу.',
      'The host ended the meeting.',
    ),
    RtcDisconnectReason.removed => tr(
      'Mezbon sizni uchrashuvdan chiqardi.',
      'Организатор удалил вас из встречи.',
      'The host removed you from the meeting.',
    ),
    RtcDisconnectReason.replacedByOtherSession => tr(
      'Shu hisob bilan boshqa qurilmadan ulanildi.',
      'С этой учётной записью вошли с другого устройства.',
      'This account joined from another device.',
    ),
    RtcDisconnectReason.unauthorized => tr(
      'Ruxsat yo‘q yoki token muddati tugagan.',
      'Нет доступа или срок токена истёк.',
      'No access, or the token has expired.',
    ),
    RtcDisconnectReason.roomFull => tr('Xona to‘lgan.', 'Комната заполнена.', 'The room is full.'),
    RtcDisconnectReason.roomNotFound => tr('Xona topilmadi.', 'Комната не найдена.', 'Room not found.'),
    RtcDisconnectReason.networkFailed => tr(
      'Tarmoq orqali ulanib bo‘lmadi.',
      'Не удалось подключиться по сети.',
      'Could not connect over the network.',
    ),
    RtcDisconnectReason.error => tr(
      'Kutilmagan xato yuz berdi.',
      'Произошла непредвиденная ошибка.',
      'Something went wrong.',
    ),
  };

  /// Message for an error code.
  static String error(RtcErrorCode code) => switch (code) {
    RtcErrorCode.permissionDenied => tr(
      'Mikrofon yoki kameraga ruxsat berilmagan.',
      'Нет доступа к микрофону или камере.',
      'Access to the microphone or camera was denied.',
    ),
    RtcErrorCode.deviceError => tr(
      'Kamera yoki mikrofonni ochib bo‘lmadi (band yoki mavjud emas).',
      'Не удалось открыть камеру или микрофон (заняты или отсутствуют).',
      'Could not open the camera or microphone (busy or missing).',
    ),
    RtcErrorCode.invalidUrl => tr(
      'Server manzili noto‘g‘ri. wss:// manzil kiriting.',
      'Неверный адрес сервера. Введите адрес wss://.',
      'Invalid server address. Enter a wss:// address.',
    ),
    RtcErrorCode.roomFull => tr('Xona to‘lgan.', 'Комната заполнена.', 'The room is full.'),
    RtcErrorCode.roomEnded => tr('Uchrashuv yakunlangan.', 'Встреча завершена.', 'The meeting has ended.'),
    RtcErrorCode.unauthorized || RtcErrorCode.tokenExpired => tr(
      'Token yaroqsiz yoki muddati tugagan.',
      'Токен недействителен или его срок истёк.',
      'The token is invalid or has expired.',
    ),
    RtcErrorCode.forbidden => tr(
      'Bu amal uchun ruxsat yo‘q.',
      'Нет прав на это действие.',
      'You are not allowed to do this.',
    ),
    RtcErrorCode.connectionLost || RtcErrorCode.timeout => tr(
      'Serverga ulanib bo‘lmadi.',
      'Не удалось подключиться к серверу.',
      'Could not reach the server.',
    ),
    _ => tr('Xato: ${code.name}', 'Ошибка: ${code.name}', 'Error: ${code.name}'),
  };
}
