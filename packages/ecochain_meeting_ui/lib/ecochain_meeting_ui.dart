/// Shared Ecochain meeting interface for the standalone Meet app and for
/// apps that embed meetings (Messenger).
///
/// * [MeetingView]: the in-call screen for an existing `RtcSession`.
/// * [JoinPanel]: server URL + token form with a development token helper.
/// * [meetingTheme], [MeetColors]: the Messenger design system tokens.
library;

export 'src/dev_token.dart';
export 'src/meet_design.dart';
export 'src/join_panel.dart';
export 'src/meeting_view.dart' show MeetingView, ParticipantTile, distinctDevices;
export 'src/meeting_tools_panel.dart' show MeetingLanguages, MeetingPanel;
export 'src/strings.dart' hide tr;
export 'src/meeting_results.dart';
