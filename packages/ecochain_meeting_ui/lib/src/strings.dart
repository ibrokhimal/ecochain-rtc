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
  static String get join => tr('Qöşiliş', 'Присоединиться', 'Join');

  /// Leave button.
  static String get leave => tr('Çiqiş', 'Выйти', 'Leave');

  /// End meeting button (host).
  static String get endForAll => tr('Hamma uçun yakunlaş', 'Завершить для всех', 'End for everyone');

  /// Microphone label.
  static String get microphone => tr('Mikrofon', 'Микрофон', 'Microphone');

  /// Camera label.
  static String get camera => tr('Kamera', 'Камера', 'Camera');

  /// Tooltip of the arrow that lists the microphones.
  static String get chooseMicrophone => tr('Mikrofonni tanlaş', 'Выбрать микрофон', 'Choose microphone');

  /// Tooltip of the arrow that lists the microphones and the speakers.
  static String get chooseAudio =>
      tr('Mikrofon va karnayni tanlaş', 'Выбрать микрофон и динамик', 'Choose microphone and speaker');

  /// Tooltip of the arrow that lists the cameras.
  static String get chooseCamera => tr('Kamerani tanlaş', 'Выбрать камеру', 'Choose camera');

  /// Section of the microphone menu that picks where the call is heard.
  static String get speaker => tr('Karnay', 'Динамик', 'Speaker');

  /// The phone's loudspeaker (hands-free).
  static String get loudspeaker => tr('Baland karnay', 'Громкая связь', 'Loudspeaker');

  /// The phone's earpiece, held to the ear.
  static String get earpiece => tr('Telefon dinamigi', 'Разговорный динамик', 'Phone earpiece');

  /// Wired headphones.
  static String get headphones => tr('Quloqçin', 'Наушники', 'Headphones');

  /// Shown in the device list when there is nothing to choose from.
  static String get noDevices => tr('Qurilma topilmadi', 'Устройства не найдены', 'No devices found');

  /// Switch camera tooltip.
  static String get switchCamera => tr('Kamerani almaştiriş', 'Сменить камеру', 'Switch camera');

  /// Screen share label.
  static String get screen => tr('Ekran', 'Экран', 'Screen');

  /// The screen picker was closed, or the browser or OS refused the capture.
  static String get screenShareDenied => tr(
    'Ekran ulaşilmadi: tanlaş bekor qilindi yoki ruxsat berilmadi.',
    'Экран не показан: выбор отменён или доступ не разрешён.',
    'The screen was not shared: the choice was cancelled or permission was denied.',
  );

  /// Presentation offer on a device that cannot share its screen.
  static String get screenShareUnsupported => tr(
    'Sizga taqdimot qiliş taklif qilindi, lekin bu qurilmada ekran ulaşib bölmaydi. Uçraşuvga kompyuterdan kiring.',
    'Вам предложили провести презентацию, но на этом устройстве нельзя показать экран. Войдите во встречу с компьютера.',
    'You were invited to present, but this device cannot share its screen. Join the meeting from a computer.',
  );

  /// Participants label.
  static String get participants => tr('Iştirokçilar', 'Участники', 'Participants');

  /// Top bar button that copies the meeting link.
  static String get copyLink => tr('Havolani nusxalaş', 'Скопировать ссылку', 'Copy link');

  /// Top bar button of participants, raised hands and guests asking to join.
  static String get users => tr('Foydalanuvçilar', 'Пользователи', 'People');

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
  static String get devToken => tr('Development token oliş', 'Получить токен разработки', 'Get a development token');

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
    RtcConnectionState.connected => tr('Uçraşuv faol', 'Встреча идёт', 'Meeting in progress'),
    RtcConnectionState.reconnecting => tr('Aloqa tiklanmoqda…', 'Восстановление связи…', 'Reconnecting…'),
    RtcConnectionState.disconnected => tr('Uçraşuv tugadi', 'Встреча завершена', 'Meeting ended'),
  };

  /// The meeting as a call of the phone (lock screen, notification).
  static RtcSystemCall systemCall(String title) => RtcSystemCall(
    title: title,
    ongoingText: tr('Uçraşuv davom etmoqda', 'Встреча продолжается', 'Meeting in progress'),
    pausedText: tr(
      'Mikrofon va kamera vaqtinça yopiq',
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
      'Telefon qönğiroği: audio va video yuborilmayapti',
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
    null => tr('Siz uçraşuvdan çiqdingiz.', 'Вы вышли из встречи.', 'You left the meeting.'),
    RtcDisconnectReason.roomEnded => tr(
      'Mezbon uçraşuvni yakunladi.',
      'Организатор завершил встречу.',
      'The host ended the meeting.',
    ),
    RtcDisconnectReason.removed => tr(
      'Mezbon sizni uçraşuvdan çiqardi.',
      'Организатор удалил вас из встречи.',
      'The host removed you from the meeting.',
    ),
    RtcDisconnectReason.replacedByOtherSession => tr(
      'Şu hisob bilan boşqa qurilmadan ulanildi.',
      'С этой учётной записью вошли с другого устройства.',
      'This account joined from another device.',
    ),
    RtcDisconnectReason.unauthorized => tr(
      'Ruxsat yöq yoki token muddati tugagan.',
      'Нет доступа или срок токена истёк.',
      'No access, or the token has expired.',
    ),
    RtcDisconnectReason.roomFull => tr('Xona tölgan.', 'Комната заполнена.', 'The room is full.'),
    RtcDisconnectReason.roomNotFound => tr('Xona topilmadi.', 'Комната не найдена.', 'Room not found.'),
    RtcDisconnectReason.networkFailed => tr(
      'Tarmoq orqali ulanib bölmadi.',
      'Не удалось подключиться по сети.',
      'Could not connect over the network.',
    ),
    RtcDisconnectReason.error => tr(
      'Kutilmagan xato yuz berdi.',
      'Произошла непредвиденная ошибка.',
      'Something went wrong.',
    ),
  };

  /// Menu: record to a file on this computer.
  static String get recordHere => tr('Şu kompyuterga yoziş', 'Записать на этот компьютер', 'Record to this computer');

  /// Menu: stops [recordHere].
  static String get stopLocalRecording =>
      tr('Kompyuterga yozişni töxtatiş', 'Остановить запись на компьютер', 'Stop recording to this computer');

  /// Badge while a file is written.
  static String get recordingHere => tr('Kompyuterga yozilmoqda', 'Запись на компьютер', 'Recording to this computer');

  /// Menu: asks a host for permission.
  static String get askToRecordHere =>
      tr('Kompyuterga yozişga ruxsat söraş', 'Попросить разрешение на запись', 'Ask to record to this computer');

  /// Menu: takes back [askToRecordHere].
  static String get cancelRecordRequest =>
      tr('Yoziş sörovini bekor qiliş', 'Отменить запрос на запись', 'Cancel the recording request');

  /// After [askToRecordHere].
  static String get recordRequestSent =>
      tr('Sörov mezbonga yuborildi.', 'Запрос отправлен организатору.', 'The host has been asked.');

  /// To the host.
  static String wantsToRecord(String name) =>
      tr('$name uçraşuvni yozib olmoqçi', '$name хочет записать встречу', '$name wants to record the meeting');

  /// A host said yes.
  static String get recordingAllowed =>
      tr('Yozib olişga ruxsat berildi.', 'Запись разрешена.', 'You may record the meeting.');

  /// Button beside [recordingAllowed].
  static String get startRecordingNow => tr('Yozişni boşlaş', 'Начать запись', 'Start recording');

  /// A host said no.
  static String get recordingDenied =>
      tr('Yozib olişga ruxsat berilmadi.', 'Запись не разрешена.', 'Recording was not allowed.');

  /// The permission is gone.
  static String get recordingRevoked =>
      tr('Yozib oliş ruxsati bekor qilindi.', 'Разрешение на запись отозвано.', 'You may no longer record.');

  /// Badge and notice: who records to their own computer.
  static String recordsHere(List<String> names) => names.length == 1
      ? tr('${names.single} yozib olmoqda', '${names.single} ведёт запись', '${names.single} is recording')
      : tr(
          '${names.length} kişi yozib olmoqda',
          'Запись ведут: ${names.length}',
          '${names.length} people are recording',
        );

  /// The file is complete.
  static String get localRecordingSaved =>
      tr('Yozuv kompyuterga saqlandi.', 'Запись сохранена на компьютер.', 'The recording is saved on this computer.');

  /// Recording broke off; the file has the part before.
  static String get localRecordingCut => tr(
    'Yozuv uzilib qoldi. Şu paytgaça yozilgani saqlandi.',
    'Запись прервалась. Сохранено всё, что записано до этого.',
    'The recording was cut off. Everything up to that point is saved.',
  );

  /// Opens the folder of the file.
  static String get showInFolder => tr('Papkada körsatiş', 'Показать в папке', 'Show in folder');

  /// macOS did not allow recording the window.
  static String get localRecordingDenied => tr(
    'Tizim sozlamalarida Ekran yozuviga ruxsat bering va ilovani qayta oçing.',
    'Разрешите запись экрана в настройках системы и перезапустите приложение.',
    'Allow Screen Recording in System Settings, then reopen the app.',
  );

  /// Message for an error code.
  static String error(RtcErrorCode code) => switch (code) {
    RtcErrorCode.permissionDenied => tr(
      'Mikrofon yoki kameraga ruxsat berilmagan.',
      'Нет доступа к микрофону или камере.',
      'Access to the microphone or camera was denied.',
    ),
    RtcErrorCode.deviceError => tr(
      'Kamera yoki mikrofonni oçib bölmadi (band yoki mavjud emas).',
      'Не удалось открыть камеру или микрофон (заняты или отсутствуют).',
      'Could not open the camera or microphone (busy or missing).',
    ),
    RtcErrorCode.invalidUrl => tr(
      'Server manzili notöğri. wss:// manzil kiriting.',
      'Неверный адрес сервера. Введите адрес wss://.',
      'Invalid server address. Enter a wss:// address.',
    ),
    RtcErrorCode.roomFull => tr('Xona tölgan.', 'Комната заполнена.', 'The room is full.'),
    RtcErrorCode.roomEnded => tr('Uçraşuv yakunlangan.', 'Встреча завершена.', 'The meeting has ended.'),
    RtcErrorCode.unauthorized || RtcErrorCode.tokenExpired => tr(
      'Token yaroqsiz yoki muddati tugagan.',
      'Токен недействителен или его срок истёк.',
      'The token is invalid or has expired.',
    ),
    RtcErrorCode.forbidden => tr(
      'Bu amal uçun ruxsat yöq.',
      'Нет прав на это действие.',
      'You are not allowed to do this.',
    ),
    RtcErrorCode.connectionLost || RtcErrorCode.timeout => tr(
      'Serverga ulanib bölmadi.',
      'Не удалось подключиться к серверу.',
      'Could not reach the server.',
    ),
    _ => tr('Xato: ${code.name}', 'Ошибка: ${code.name}', 'Error: ${code.name}'),
  };
}
