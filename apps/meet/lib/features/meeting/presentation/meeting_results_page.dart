import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Results of the last meeting (notes, decisions, recordings).
class MeetingResultsPage extends ConsumerWidget {
  const MeetingResultsPage({super.key});

  static const path = '/results';
  static const name = 'meetingResults';

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      MeetingResults(session: ref.watch(meetingServiceProvider).session);
}
