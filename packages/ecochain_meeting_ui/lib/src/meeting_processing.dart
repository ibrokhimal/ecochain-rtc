import 'meeting_dialog.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'artifact_export.dart';

/// Speaker-labelled transcripts and host-reviewed processing results.
class MeetingProcessing extends StatefulWidget {
  /// Renders processing jobs from the latest durable archive.
  const MeetingProcessing({super.key, required this.state, required this.archive, required this.onChanged});

  /// Canonical workspace and durable processing jobs.
  final RtcMeetingState state;

  /// Scoped credentials retained by the meeting session.
  final RtcArchiveClient? archive;

  /// Refreshes state after a successful request.
  final Future<void> Function() onChanged;
  @override
  State<MeetingProcessing> createState() => _MeetingProcessingState();
}

class _MeetingProcessingState extends State<MeetingProcessing> {
  bool _busy = false;
  String? _message;
  bool _has(String name) => (widget.state.data['provider_capabilities'] as Map?)?[name] == true;
  bool get _manage => widget.archive?.canManage == true;
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
      await widget.onChanged();
    } catch (_) {
      if (mounted) setState(() => _message = 'Amal bajarilmadi. Natijalarni yangilang va qayta tekshiring.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = widget.state.items('jobs');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_busy) const LinearProgressIndicator(),
        if (_message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_message!)),
        const Text('Transkript', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (_manage && _has('stt'))
          for (final recording in widget.state.items('recordings').where((j) => j['status'] == 'ready'))
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await widget.archive!.transcribe(recording['id'] as String);
                      }),
                icon: const Icon(Icons.transcribe),
                label: const Text('Yozuvdan transkript tayyorlash'),
              ),
            ),
        for (final job in jobs.where((j) => j['kind'] == 'transcript'))
          ExpansionTile(
            title: Text(job['mode'] == 'live' ? 'Jonli uchrashuv transkripti' : 'Yozuv transkripti'),
            subtitle: Text(_status(job['status'])),
            children: [
              if ((job['segments'] as List? ?? []).isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _run(() async {
                      await saveMeetingArtifact(
                        Uint8List.fromList(utf8.encode(transcriptSrt(_segments(job)))),
                        'transkript.srt',
                        'srt',
                      );
                    }),
                    icon: const Icon(Icons.download),
                    label: const Text('SRT saqlash'),
                  ),
                ),
              for (final row in _segments(job))
                ListTile(
                  dense: true,
                  title: SelectableText(row['text'] as String? ?? ''),
                  subtitle: Text('${_time(row['start_ms'])} · ${row['name'] ?? 'Ishtirokchi'}'),
                ),
              if (_manage && _has('summary') && job['status'] == 'ready')
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          await widget.archive!.summarize(transcriptJobId: job['id'] as String);
                        }),
                  child: const Text('Shu transkriptdan xulosa tayyorlash'),
                ),
            ],
          ),
        if (!jobs.any((j) => j['kind'] == 'transcript'))
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Transkript hali tayyorlanmagan.')),
        const Divider(height: 32),
        const Text('Xulosa va keyingi ishlar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        const Text(
          'Tayyorlangan matn qoralama hisoblanadi. Qaydlar va vazifalar mezbon tekshirib tasdiqlaganidan keyin qo‘shiladi.',
        ),
        if (_manage && _has('summary'))
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      await widget.archive!.summarize();
                    }),
              child: const Text('Qaydlardan xulosa tayyorlash'),
            ),
          ),
        for (final job in jobs.where((j) => j['kind'] == 'summary'))
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(_status(job['status'])),
            subtitle: job['draft'] is Map
                ? Text((job['draft'] as Map)['summary'] as String? ?? '', maxLines: 3, overflow: TextOverflow.ellipsis)
                : null,
            trailing: job['status'] == 'draft' && _manage
                ? TextButton(onPressed: _busy ? null : () => _reviewSummary(job), child: const Text('Tekshirish'))
                : null,
          ),
        const Divider(height: 32),
        const Text('Jira vazifalari', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        if (_manage && _has('jira'))
          for (final task in widget.state.items('tasks'))
            ListTile(
              title: Text(task['text'] as String? ?? ''),
              trailing: TextButton(
                onPressed: _busy ? null : () => _jiraPreview(task),
                child: const Text('Jira’ga tayyorlash'),
              ),
            ),
        for (final job in jobs.where((j) => j['kind'] == 'jira'))
          ListTile(
            title: Text((job['preview'] as Map?)?['summary'] as String? ?? 'Jira vazifasi'),
            subtitle: Text(
              job['status'] == 'uncertain'
                  ? 'Yaratilganini tasdiqlab bo‘lmadi. Tekshirish qayta vazifa yaratmaydi.'
                  : _status(job['status']),
            ),
            trailing: job['status'] == 'created'
                ? TextButton(
                    onPressed: () async {
                      final raw = (job['issue'] as Map?)?['url'] as String?;
                      if (raw != null) {
                        final uri = Uri.tryParse(raw);
                        if (uri != null && ['https', 'http'].contains(uri.scheme)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      }
                    },
                    child: Text((job['issue'] as Map?)?['key'] as String? ?? 'Ochish'),
                  )
                : _manage && ['draft', 'pending', 'uncertain'].contains(job['status'])
                ? TextButton(
                    onPressed: _busy ? null : () => _reviewJira(job),
                    child: Text(job['status'] == 'draft' ? 'Ko‘rib chiqish' : 'Natijani tekshirish'),
                  )
                : null,
          ),
        if (!_manage)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Transkript tayyorlash, xulosani tasdiqlash va Jira’ga yuborish mezbonga ochiq.'),
          ),
      ],
    );
  }

  Widget _assignee(TextEditingController controller) {
    final members = [for (final id in (widget.state.data['members'] as List? ?? [])) id.toString()];
    return DropdownButtonFormField<String>(
      initialValue: members.contains(controller.text) ? controller.text : '',
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Mas’ul'),
      items: [
        const DropdownMenuItem(value: '', child: Text('Biriktirilmagan')),
        for (final id in members)
          DropdownMenuItem(
            value: id,
            child: Text(id, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => controller.text = value ?? '',
    );
  }

  Future<void> _reviewSummary(Map<String, dynamic> job) async {
    final draft = (job['draft'] as Map).cast<String, dynamic>();
    final summary = TextEditingController(text: draft['summary'] as String? ?? '');
    final decisions = TextEditingController(text: (draft['decisions'] as List? ?? []).join('\n'));
    final tasks = [
      for (final row in (draft['tasks'] as List? ?? [])) _TaskEditor((row as Map).cast<String, dynamic>()),
    ];
    var confirmed = false;
    final revision = widget.state.revision;
    final result = await showMeetingDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Xulosani tekshirish'),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: summary,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Xulosa'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: decisions,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Qarorlar — har bir qatorda bitta'),
                  ),
                  for (final task in tasks)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        children: [
                          TextField(
                            controller: task.text,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Vazifa'),
                          ),
                          _assignee(task.assignee),
                          TextField(
                            controller: task.date,
                            decoration: const InputDecoration(labelText: 'Muddat: YYYY-MM-DD (ixtiyoriy)'),
                          ),
                        ],
                      ),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: confirmed,
                    onChanged: (value) => update(() => confirmed = value ?? false),
                    title: const Text('Matn, qarorlar va vazifalarni tekshirdim. Uchrashuvga qo‘shilsin.'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Bekor qilish')),
            FilledButton(
              onPressed: confirmed
                  ? () => Navigator.pop(context, {
                      'summary': summary.text,
                      'decisions': decisions.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
                      'tasks': [
                        for (final task in tasks)
                          if (task.text.text.trim().isNotEmpty) task.value,
                      ],
                    })
                  : null,
              child: const Text('Tasdiqlash'),
            ),
          ],
        ),
      ),
    );
    summary.dispose();
    decisions.dispose();
    for (final task in tasks) {
      task.dispose();
    }
    if (result != null && mounted) {
      await _run(() async {
        await widget.archive!.confirmSummary(jobId: job['id'] as String, expectedRevision: revision, draft: result);
      });
    }
  }

  Future<void> _jiraPreview(Map<String, dynamic> task) async {
    await _run(() async {
      final config = await widget.archive!.jiraProjects();
      if (!mounted) return;
      final projects = [for (final row in (config['projects'] as List? ?? [])) (row as Map).cast<String, dynamic>()];
      if (projects.isEmpty) throw StateError('no projects');
      var project = projects.first['key'] as String;
      final title = TextEditingController(text: (task['text'] as String? ?? '').split('\n').first);
      final description = TextEditingController(text: task['text'] as String? ?? '');
      final assignee = TextEditingController(text: task['assignee'] as String? ?? '');
      final date = TextEditingController(text: task['due_date'] as String? ?? '');
      final fields = await showMeetingDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            title: const Text('Jira vazifasini tayyorlash'),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: project,
                      items: [
                        for (final p in projects)
                          DropdownMenuItem(value: p['key'] as String, child: Text('${p['key']} · ${p['name']}')),
                      ],
                      onChanged: (value) => update(() => project = value!),
                      decoration: const InputDecoration(labelText: 'Loyiha'),
                    ),
                    TextField(
                      controller: title,
                      decoration: const InputDecoration(labelText: 'Sarlavha'),
                    ),
                    TextField(
                      controller: description,
                      maxLines: 5,
                      decoration: const InputDecoration(labelText: 'Tavsif'),
                    ),
                    _assignee(assignee),
                    TextField(
                      controller: date,
                      decoration: const InputDecoration(labelText: 'Muddat: YYYY-MM-DD (ixtiyoriy)'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Bekor qilish')),
              FilledButton(
                onPressed: () => Navigator.pop(context, {
                  'task_id': task['id'],
                  'project_key': project,
                  'summary': title.text,
                  'description': description.text,
                  'assignee_identity': assignee.text.trim().isEmpty ? null : assignee.text.trim(),
                  'due_date': date.text.trim().isEmpty ? null : date.text.trim(),
                }),
                child: const Text('Ko‘rib chiqish'),
              ),
            ],
          ),
        ),
      );
      title.dispose();
      description.dispose();
      assignee.dispose();
      date.dispose();
      if (fields != null) {
        final job = await widget.archive!.previewJira(fields);
        if (mounted) await _reviewJira(job, insideOperation: true);
      }
    });
  }

  Future<void> _reviewJira(Map<String, dynamic> job, {bool insideOperation = false}) async {
    final preview = (job['preview'] as Map? ?? const {});
    var approved = false;
    final uncertain = ['uncertain', 'pending'].contains(job['status']);
    if (job['status'] == 'created') return;
    final accepted = await showMeetingDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(uncertain ? 'Jira natijasini tekshirish' : 'Jira’ga yuborishni tasdiqlash'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${job['origin']}\nLoyiha: ${job['project_key']} · ${job['issue_type']}'),
                  const SizedBox(height: 16),
                  Text(
                    preview['summary'] as String? ?? '',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(preview['description'] as String? ?? ''),
                  const SizedBox(height: 8),
                  Text(
                    'Jira mas’uli: ${(job['payload'] as Map?)?['fields']?['assignee']?['accountId'] ?? 'Biriktirilmagan'}\nMuddat: ${preview['due_date'] ?? 'Belgilanmagan'}',
                  ),
                  if (uncertain)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Text('Avvalgi so‘rov natijasi qidiriladi. Yangi yaratish so‘rovi yuborilmaydi.'),
                    )
                  else
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: approved,
                      onChanged: (v) => update(() => approved = v ?? false),
                      title: const Text('Ushbu loyiha va maydonlarni tekshirdim. Jira vazifasi yaratilsin.'),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Yopish')),
            FilledButton(
              onPressed: uncertain || approved ? () => Navigator.pop(context, true) : null,
              child: Text(uncertain ? 'Tekshirish' : 'Jira’da yaratish'),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      Future<void> submit() async {
        await widget.archive!.submitJira(job['id'] as String, previewHash: job['preview_hash'] as String);
      }

      if (insideOperation) {
        await submit();
      } else {
        await _run(submit);
      }
    }
  }
}

class _TaskEditor {
  _TaskEditor(Map<String, dynamic> value)
    : text = TextEditingController(text: value['text'] as String? ?? ''),
      assignee = TextEditingController(text: value['assignee'] as String? ?? ''),
      date = TextEditingController(text: value['due_date'] as String? ?? '');
  final TextEditingController text, assignee, date;
  Map<String, dynamic> get value => {
    'text': text.text.trim(),
    'assignee': assignee.text.trim().isEmpty ? null : assignee.text.trim(),
    'due_date': date.text.trim().isEmpty ? null : date.text.trim(),
  };
  void dispose() {
    text.dispose();
    assignee.dispose();
    date.dispose();
  }
}

List<Map<String, dynamic>> _segments(Map<String, dynamic> job) => [
  for (final row in (job['segments'] as List? ?? [])) (row as Map).cast<String, dynamic>(),
];
String _time(Object? ms) {
  final seconds = ((ms as num?)?.toInt() ?? 0) ~/ 1000;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

String _status(Object? status) => switch (status) {
  'queued' => 'Navbatda',
  'starting' => 'Boshlanmoqda',
  'running' => 'Tayyorlanmoqda',
  'draft' => 'Tekshirish uchun qoralama',
  'confirmed' => 'Tasdiqlangan',
  'ready' => 'Tayyor',
  'created' => 'Jira’da yaratildi',
  'failed' => 'Bajarilmadi',
  'pending' => 'Javob kutilmoqda',
  'uncertain' => 'Natijani tekshirish kerak',
  _ => 'Tayyorlanmoqda',
};

/// Encodes timed, speaker-labelled utterances without HTML subtitle markup.
String transcriptSrt(List<Map<String, dynamic>> segments) {
  String stamp(Object? value) {
    final n = (value as num?)?.toInt() ?? 0;
    return '${(n ~/ 3600000).toString().padLeft(2, '0')}:${(n ~/ 60000 % 60).toString().padLeft(2, '0')}:${(n ~/ 1000 % 60).toString().padLeft(2, '0')},${(n % 1000).toString().padLeft(3, '0')}';
  }

  String clean(Object? value) =>
      (value ?? '').toString().replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('\r', '').replaceAll('-->', '→');
  return [
    for (var i = 0; i < segments.length; i++)
      '${i + 1}\n${stamp(segments[i]['start_ms'])} --> ${stamp(segments[i]['end_ms'])}\n${clean(segments[i]['name'])}: ${clean(segments[i]['text'])}\n',
  ].join('\n');
}
