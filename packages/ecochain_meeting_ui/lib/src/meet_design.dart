import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Design tokens of the meeting screens.
///
/// The values mirror the Ecochain Messenger design system
/// (`messenger/lib/shared/design`): the same semantic colours, radii, type
/// scale and Lucide icons, so a meeting opened from a chat looks like part of
/// the same app.
@immutable
class MeetColors extends ThemeExtension<MeetColors> {
  /// Creates a palette.
  const MeetColors({
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.hover,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.danger,
    required this.onDanger,
    required this.success,
    required this.warning,
    required this.scrim,
    required this.overlay,
    required this.shadow,
  });

  /// Brand colour: primary buttons, active toggles, speaking ring.
  final Color accent;

  /// Content on [accent].
  final Color onAccent;

  /// Tinted background of accent elements.
  final Color accentSoft;

  /// Screen background (the stage in a call).
  final Color background;

  /// Cards, panels, tiles.
  final Color surface;

  /// Fields, secondary buttons, control buttons.
  final Color surfaceAlt;

  /// Hover / pressed overlay.
  final Color hover;

  /// Outlines.
  final Color border;

  /// Hairlines between sections.
  final Color divider;

  /// Main text.
  final Color textPrimary;

  /// Supporting text.
  final Color textSecondary;

  /// Hints, disabled text.
  final Color textTertiary;

  /// Destructive actions, muted microphone, leave.
  final Color danger;

  /// Content on [danger].
  final Color onDanger;

  /// Positive state.
  final Color success;

  /// Attention state (reconnecting, raised hand).
  final Color warning;

  /// Dims content behind modals.
  final Color scrim;

  /// Translucent label background over video (names, captions).
  final Color overlay;

  /// Shadow colour.
  final Color shadow;

  /// Avatar colours, picked by a stable hash (same set as Messenger).
  static const avatarPalette = [
    Color(0xFFE17076),
    Color(0xFFF29E4C),
    Color(0xFFA695E7),
    Color(0xFF7BC862),
    Color(0xFF6EC9CB),
    Color(0xFF65AADD),
    Color(0xFFEE7AAE),
    Color(0xFF5C8DE8),
  ];

  /// Stable avatar colour for [seed].
  static Color avatarColor(String seed) {
    var h = 0;
    for (final unit in seed.codeUnits) {
      h = (h * 31 + unit) & 0x7fffffff;
    }
    return avatarPalette[h % avatarPalette.length];
  }

  /// Messenger light palette.
  static const light = MeetColors(
    accent: Color(0xFF3369E8),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE6EDFD),
    background: Color(0xFFF3F4F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF4F5F8),
    hover: Color(0x0F1B2440),
    border: Color(0xFFE1E4EA),
    divider: Color(0xFFE9EBF0),
    textPrimary: Color(0xFF151A26),
    textSecondary: Color(0xFF677085),
    textTertiary: Color(0xFF9AA1B0),
    danger: Color(0xFFE5484D),
    onDanger: Color(0xFFFFFFFF),
    success: Color(0xFF2E9E5B),
    warning: Color(0xFFE29A1F),
    scrim: Color(0x66101828),
    overlay: Color(0x8C0F131A),
    shadow: Color(0x1A0E1630),
  );

  /// Messenger dark palette; always used for the in-call stage.
  static const dark = MeetColors(
    accent: Color(0xFF5B8DEF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFF223250),
    background: Color(0xFF0F131A),
    surface: Color(0xFF171C25),
    surfaceAlt: Color(0xFF1F2530),
    hover: Color(0x14FFFFFF),
    border: Color(0xFF2A313E),
    divider: Color(0xFF232A35),
    textPrimary: Color(0xFFE8EBF1),
    textSecondary: Color(0xFF98A1B3),
    textTertiary: Color(0xFF687183),
    danger: Color(0xFFF2555A),
    onDanger: Color(0xFFFFFFFF),
    success: Color(0xFF46C27A),
    warning: Color(0xFFF2B04A),
    scrim: Color(0x99000000),
    overlay: Color(0x99000000),
    shadow: Color(0x66000000),
  );

  /// Tokens of the nearest theme; falls back by brightness when the host app
  /// uses its own [ThemeData].
  static MeetColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<MeetColors>() ?? (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  MeetColors copyWith() => this;

  @override
  MeetColors lerp(MeetColors? other, double t) => t < .5 || other == null ? this : other;
}

/// Radii shared with Messenger (`AppShapes`).
abstract final class MeetShapes {
  /// Small: chips, menu rows, name labels.
  static const sm = 8.0;

  /// Medium: buttons, fields, menus.
  static const md = 12.0;

  /// Large: cards, tiles, dialogs.
  static const lg = 16.0;

  /// Buttons and fields.
  static const control = 10.0;
}

/// Messenger type scale (`AppTextStyles`), coloured for [c].
@immutable
class MeetText {
  /// Builds the styles.
  MeetText(MeetColors c)
    : headline = _s(22, FontWeight.w700, c.textPrimary, height: 1.2),
      title = _s(17, FontWeight.w600, c.textPrimary),
      subtitle = _s(15, FontWeight.w600, c.textPrimary),
      body = _s(14.5, FontWeight.w400, c.textPrimary, height: 1.35),
      bodyStrong = _s(14.5, FontWeight.w600, c.textPrimary, height: 1.35),
      secondary = _s(13.5, FontWeight.w400, c.textSecondary),
      label = _s(13, FontWeight.w500, c.textPrimary),
      caption = _s(12, FontWeight.w400, c.textSecondary),
      micro = _s(10.5, FontWeight.w600, c.textPrimary, height: 1.1);

  /// Styles of the nearest theme.
  factory MeetText.of(BuildContext context) => MeetText(MeetColors.of(context));

  static TextStyle _s(double size, FontWeight weight, Color color, {double height = 1.3}) =>
      TextStyle(fontSize: size, fontWeight: weight, height: height, color: color, letterSpacing: 0);

  /// Screen headings.
  final TextStyle headline;

  /// Bar titles.
  final TextStyle title;

  /// Section titles.
  final TextStyle subtitle;

  /// Regular text.
  final TextStyle body;

  /// Emphasised text, button labels.
  final TextStyle bodyStrong;

  /// Supporting text.
  final TextStyle secondary;

  /// Field labels, chips.
  final TextStyle label;

  /// Small supporting text.
  final TextStyle caption;

  /// Tiny labels (REC, badges).
  final TextStyle micro;
}

/// Every icon of the meeting screens, by meaning. Lucide, like Messenger.
abstract final class MeetIcons {
  /// Icon for "back".
  static const back = LucideIcons.arrowLeft;

  /// Icon for "close".
  static const close = LucideIcons.x;

  /// Icon for "mic".
  static const mic = LucideIcons.mic;

  /// Icon for "mic off".
  static const micOff = LucideIcons.micOff;

  /// Icon for "camera".
  static const camera = LucideIcons.video;

  /// Icon for "camera off".
  static const cameraOff = LucideIcons.videoOff;

  /// Icon for "switch camera".
  static const switchCamera = LucideIcons.switchCamera;

  /// Opens the device list next to the microphone and camera buttons.
  static const devices = LucideIcons.chevronUp;

  /// Icon for "share".
  static const share = LucideIcons.monitorUp;

  /// Icon for "stop share".
  static const stopShare = LucideIcons.monitorOff;

  /// Icon for "leave".
  static const leave = LucideIcons.phoneOff;

  /// Icon for "reaction".
  static const reaction = LucideIcons.smilePlus;

  /// Icon for "hand".
  static const hand = LucideIcons.hand;

  /// Icon for "board".
  static const board = LucideIcons.penTool;

  /// Icon for "captions".
  static const captions = LucideIcons.captions;

  /// Icon for "record".
  static const record = LucideIcons.circleDot;

  /// Icon for "stop record".
  static const stopRecord = LucideIcons.squareStop;

  /// Icon for "more".
  static const more = LucideIcons.ellipsis;

  /// Icon for "side panel".
  static const sidePanel = LucideIcons.panelRight;

  /// Copies the meeting link.
  static const link = LucideIcons.link;

  /// Notes, agenda, tasks and the other meeting materials.
  static const materials = LucideIcons.clipboardList;

  /// Settings.
  static const settings = LucideIcons.settings;

  /// Icon for "people".
  static const people = LucideIcons.users;

  /// Icon for "pin".
  static const pin = LucideIcons.pin;

  /// Icon for "offline".
  static const offline = LucideIcons.wifiOff;

  /// Icon for "fullscreen".
  static const fullscreen = LucideIcons.maximize;

  /// Icon for "exit fullscreen".
  static const exitFullscreen = LucideIcons.minimize;

  /// Icon for "presentation".
  static const presentation = LucideIcons.presentation;

  /// Icon for "key".
  static const key = LucideIcons.keyRound;

  /// Icon for "join".
  static const join = LucideIcons.logIn;

  /// Icon for "refresh".
  static const refresh = LucideIcons.refreshCw;

  /// Icon for "monitor".
  static const monitor = LucideIcons.monitor;

  /// Icon for "window".
  static const window = LucideIcons.appWindow;

  /// Icon for "info".
  static const info = LucideIcons.info;

  /// Icon for "warning".
  static const warning = LucideIcons.triangleAlert;

  /// Icon for "hourglass".
  static const hourglass = LucideIcons.hourglass;

  /// Icon for "ended".
  static const ended = LucideIcons.doorOpen;

  /// Icon for "server".
  static const server = LucideIcons.server;

  /// Icon for "download".
  static const download = LucideIcons.download;

  /// Icon for "add".
  static const add = LucideIcons.plus;

  /// Icon for "play".
  static const play = LucideIcons.circlePlay;

  /// Icon for "play small".
  static const playSmall = LucideIcons.play;

  /// Icon for "check".
  static const check = LucideIcons.check;

  /// Icon for "done".
  static const done = LucideIcons.circleCheck;

  /// Icon for "notes".
  static const notes = LucideIcons.notebookPen;

  /// Icon for "agenda".
  static const agenda = LucideIcons.listTodo;

  /// Icon for "tasks".
  static const tasks = LucideIcons.squareCheck;

  /// Icon for "decisions".
  static const decisions = LucideIcons.gavel;

  /// Icon for "results".
  static const results = LucideIcons.clipboardList;

  /// Icon for "calendar".
  static const calendar = LucideIcons.calendar;

  /// Icon for "thumbs up".
  static const thumbsUp = LucideIcons.thumbsUp;

  /// Icon for "reply".
  static const reply = LucideIcons.reply;

  /// Icon for "person".
  static const person = LucideIcons.user;
}

/// Material theme built from the Messenger tokens, so Material widgets inside
/// the meeting screens (dialogs, menus, fields, tabs, switches) match too.
///
/// The in-call screen always uses the dark variant; the join screen follows
/// the app.
ThemeData meetingTheme({Brightness brightness = Brightness.light}) {
  final c = brightness == Brightness.dark ? MeetColors.dark : MeetColors.light;
  final text = MeetText(c);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.textPrimary,
    secondary: c.accent,
    onSecondary: c.onAccent,
    secondaryContainer: c.accentSoft,
    onSecondaryContainer: c.textPrimary,
    error: c.danger,
    onError: c.onDanger,
    surface: c.surface,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textSecondary,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surfaceAlt,
    surfaceContainerHigh: c.surfaceAlt,
    surfaceContainerHighest: c.surfaceAlt,
    outline: c.border,
    outlineVariant: c.divider,
    shadow: c.shadow,
  );
  final md = BorderRadius.circular(MeetShapes.md);
  final control = BorderRadius.circular(MeetShapes.control);
  final menuShape = RoundedRectangleBorder(
    borderRadius: md,
    side: BorderSide(color: c.border),
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: control);
  const buttonSize = Size(64, 44);
  final buttonText = text.bodyStrong;

  OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: control,
    borderSide: BorderSide(color: color, width: width),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    canvasColor: c.surface,
    dividerColor: c.divider,
    hoverColor: c.hover,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: c.hover,
    extensions: [c],
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accent.withValues(alpha: .3),
      selectionHandleColor: c.accent,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 60,
      titleTextStyle: text.title,
      shape: Border(bottom: BorderSide(color: c.divider)),
    ),
    dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.textSecondary, size: 20),
    listTileTheme: ListTileThemeData(
      iconColor: c.textSecondary,
      titleTextStyle: text.body,
      subtitleTextStyle: text.caption,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MeetShapes.sm)),
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MeetShapes.lg),
        side: BorderSide(color: c.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceAlt,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      labelStyle: text.secondary,
      floatingLabelStyle: text.label.copyWith(color: c.accent),
      hintStyle: text.body.copyWith(color: c.textTertiary),
      border: field(c.border),
      enabledBorder: field(c.border),
      focusedBorder: field(c.accent, 1.5),
      errorBorder: field(c.danger),
      focusedErrorBorder: field(c.danger, 1.5),
      disabledBorder: field(c.divider),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: c.accent.withValues(alpha: .45),
        disabledForegroundColor: c.onAccent.withValues(alpha: .8),
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: c.surfaceAlt,
        foregroundColor: c.textPrimary,
        side: BorderSide(color: c.border),
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accent,
        minimumSize: const Size(48, 40),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.textSecondary, hoverColor: c.hover),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: c.surfaceAlt,
        foregroundColor: c.textSecondary,
        selectedBackgroundColor: c.accentSoft,
        selectedForegroundColor: c.accent,
        side: BorderSide(color: c.border),
        shape: buttonShape,
        textStyle: text.label,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.accent,
      unselectedLabelColor: c.textSecondary,
      labelStyle: text.label.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: text.label,
      indicatorColor: c.accent,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: c.divider,
      overlayColor: WidgetStatePropertyAll(c.hover),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : null),
      checkColor: WidgetStatePropertyAll(c.onAccent),
      side: BorderSide(color: c.textTertiary, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.onAccent : c.textTertiary,
      ),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : c.surfaceAlt),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : c.border),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: menuShape,
      elevation: 6,
      shadowColor: c.shadow,
      textStyle: text.body,
      labelTextStyle: WidgetStatePropertyAll(text.body),
      menuPadding: const EdgeInsets.symmetric(vertical: 5),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(menuShape),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      barrierColor: c.scrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MeetShapes.lg)),
      titleTextStyle: text.title,
      contentTextStyle: text.body,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      textStyle: text.caption.copyWith(color: c.surface),
      decoration: BoxDecoration(
        color: c.textPrimary.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(MeetShapes.sm),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.textPrimary,
      contentTextStyle: text.body.copyWith(color: c.surface),
      shape: RoundedRectangleBorder(borderRadius: md),
      width: 420,
    ),
    bannerTheme: MaterialBannerThemeData(
      backgroundColor: c.accentSoft,
      contentTextStyle: text.body,
      dividerColor: Colors.transparent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStatePropertyAll(c.textTertiary.withValues(alpha: .45)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent, linearTrackColor: c.surfaceAlt),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.border,
    ),
  );
}

/// Initials on a colour picked from [seed], with Messenger's soft gradient.
class MeetAvatar extends StatelessWidget {
  /// Creates an avatar.
  const MeetAvatar({super.key, required this.name, required this.seed, this.size = 44});

  /// Name the initials come from.
  final String name;

  /// Stable key for the colour (identity).
  final String seed;

  /// Diameter.
  final double size;

  /// "Ali Valiyev" → "AV".
  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => RegExp(r'^[\p{L}\p{N}]', unicode: true).hasMatch(p))
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = MeetColors.avatarColor(seed);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, .15)!, color],
        ),
      ),
      child: Text(
        initials(name),
        style: TextStyle(color: Colors.white, fontSize: size * .36, fontWeight: FontWeight.w600, height: 1),
      ),
    );
  }
}

/// Small rounded label with an optional icon (status chips, REC, counters).
class MeetPill extends StatelessWidget {
  /// Creates a pill.
  const MeetPill({super.key, required this.label, this.icon, this.color, this.background, this.dot = false});

  /// Text.
  final String label;

  /// Leading icon.
  final IconData? icon;

  /// Foreground.
  final Color? color;

  /// Background.
  final Color? background;

  /// Leading dot instead of an icon (live / recording).
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final fg = color ?? c.textSecondary;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: background ?? c.surfaceAlt, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            )
          else if (icon != null)
            Icon(icon, size: 14, color: fg),
          if (dot || icon != null) const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MeetText(c).label.copyWith(color: fg, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
