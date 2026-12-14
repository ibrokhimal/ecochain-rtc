import 'dart:convert';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'strings.dart';

/// Saves bytes to a user-selected destination; returns false on cancellation.
Future<bool> saveMeetingArtifact(Uint8List bytes, String name, String extension) async {
  final location = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: [
      XTypeGroup(
        label: extension.toUpperCase(),
        extensions: [extension],
        uniformTypeIdentifiers: [
          switch (extension) {
            'png' => 'public.png',
            'json' => 'public.json',
            'srt' => 'public.plain-text',
            _ => 'public.comma-separated-values-text',
          },
        ],
      ),
    ],
  );
  if (location == null) return false;
  await XFile.fromData(bytes, name: name).saveTo(location.path);
  return true;
}

/// Exports the current canonical workspace as readable JSON.
Future<bool> exportMeetingJson(Map<String, dynamic> data) => saveMeetingArtifact(
  Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(data))),
  'meeting.json',
  'json',
);

/// Encodes task rows with quoted CSV fields and CRLF separators.
String meetingTasksCsv(List<Map<String, dynamic>> tasks) {
  String quote(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';
  return [
    tr('Vazifa,Mas’ul,Muddat,Holat', 'Задача,Ответственный,Срок,Статус', 'Task,Owner,Due,Status'),
    for (final task in tasks) ['text', 'assignee', 'due_date', 'status'].map((k) => quote(task[k])).join(','),
  ].join('\r\n');
}
