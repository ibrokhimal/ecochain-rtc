/// How far a participant is with recording to their own computer.
enum RtcLocalRecordingStatus {
  /// Waits for a host.
  requested,

  /// May record; a host can withdraw it.
  allowed,

  /// Recording now.
  recording,
}

/// A participant who records, or asked to record, to their own computer.
class RtcLocalRecording {
  /// Creates an entry.
  const RtcLocalRecording({required this.participantId, required this.name, required this.status});

  /// Reads the `entries` of the protocol; unknown statuses are skipped.
  static List<RtcLocalRecording> listFrom(Object? data) => List.unmodifiable([
    if (data case {'entries': final List<dynamic> entries})
      for (final entry in entries)
        if (entry case {'participant_id': final String id, 'name': final String name, 'status': final String status})
          if (RtcLocalRecordingStatus.values.asNameMap()[status] case final status?)
            RtcLocalRecording(participantId: id, name: name, status: status),
  ]);

  /// Who.
  final String participantId;

  /// Display name.
  final String name;

  /// How far.
  final RtcLocalRecordingStatus status;
}
