import 'package:logger/logger.dart';
import 'package:ecochain_meet_app/core/logging/compact_printer.dart';

abstract final class LoggerConfig {
  static const Level level = Level.debug;

  static LogPrinter printer() => CompactPrinter(
    time: true,
    emojis: true,
    colors: true,
    boxErrorsFrom: Level.error,
    errorPrinter: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 8,
      lineLength: 100,
      dateTimeFormat: DateTimeFormat.onlyTime,
    ),
  );

  static const bool logHttp = true;
  static const bool logHttpHeaders = false;
  static const bool logHttpBodies = true;
  static const int maxBodyLength = 800;
}
