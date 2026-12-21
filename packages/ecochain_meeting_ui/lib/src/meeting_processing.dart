import 'meeting_dialog.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'artifact_export.dart';
import 'meet_design.dart';
import 'results_widgets.dart';
import 'strings.dart';

/// Speaker-labelled transcripts and host-reviewed processing results.
class MeetingProcessing extends StatefulWidget {
  /// Renders processing jobs from the latest durable archive.
  const MeetingProcessing({
    super.key,
    required this.state,
    required this.archive,
    required this.onChanged,
    this.notice,
  });

  /// Shown above the sections, e.g. that the archive is not set up.
  final String? notice;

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
      if (mounted) {
        setState(
          () => _message = tr(
            'Amal bajarilmadi. Natijalarni yangilang va qayta tekşiring.',
            'Действие не выполнено. Обновите результаты и проверьте снова.',
            'The action failed. Refresh the results and check again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final jobs = widget.state.items('jobs');
    final transcripts = jobs.where((j) => j['kind'] == 'transcript').toList();
    final summaries = jobs.where((j) => j['kind'] == 'summary').toList();
    final jira = jobs.where((j) => j['kind'] == 'jira').toList();
    final jiraTasks = _manage && _has('jira') ? widget.state.items('tasks') : const <Map<String, dynamic>>[];
    return ResultsColumn(
      children: [
        if (_busy) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator(minHeight: 2)),
        if (widget.notice case final notice?) ResultsBanner(message: notice),
        if (_message case final message?) ResultsBanner(message: message, icon: Icons.error_outline_rounded),
        if (!_manage)
          ResultsBanner(
            icon: Icons.lock_outline_rounded,
            message: tr(
              'Transkript tayyorlaş, xulosani tasdiqlaş va Jira’ga yuboriş mezbonga oçiq.',
              'Расшифровку, утверждение итогов и отправку в Jira выполняет организатор.',
              'Only the host can transcribe, approve the summary and send to Jira.',
            ),
          ),
        ResultsSection(
          icon: Icons.record_voice_over_outlined,
          title: tr('Transkript', 'Расшифровка', 'Transcript'),
          description: tr(
            'Kim nima degani, vaqti bilan.',
            'Кто что сказал, с отметками времени.',
            'Who said what, with times.',
          ),
          children: [
            if (_manage && _has('stt'))
              for (final recording in widget.state.items('recordings').where((j) => j['status'] == 'ready'))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                              await widget.archive!.transcribe(recording['id'] as String);
                            }),
                      icon: const Icon(Icons.transcribe),
                      label: Text(
                        tr('Yozuvdan transkript tayyorlaş', 'Сделать расшифровку записи', 'Transcribe the recording'),
                      ),
                    ),
                  ),
                ),
            for (final job in transcripts)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(MeetShapes.md)),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  leading: Icon(
                    job['mode'] == 'live' ? Icons.sensors_rounded : Icons.play_circle_outline,
                    color: c.accent,
                  ),
                  title: Text(
                    job['mode'] == 'live'
                        ? tr(
                            'Jonli uçraşuv transkripti',
                            'Расшифровка встречи в реальном времени',
                            'Live meeting transcript',
                          )
                        : tr('Yozuv transkripti', 'Расшифровка записи', 'Recording transcript'),
                  ),
                  subtitle: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(padding: const EdgeInsets.only(top: 4), child: _statusChip(context, job['status'])),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    for (final row in _segments(job))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: SelectableText(row['text'] as String? ?? ''),
                        subtitle: Text(
                          '${_time(row['start_ms'])} · ${row['name'] ?? tr('Iştirokçi', 'Участник', 'Participant')}',
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        if ((job['segments'] as List? ?? []).isNotEmpty)
                          TextButton.icon(
                            onPressed: () => _run(() async {
                              await saveMeetingArtifact(
                                Uint8List.fromList(utf8.encode(transcriptSrt(_segments(job)))),
                                'transkript.srt',
                                'srt',
                              );
                            }),
                            icon: const Icon(Icons.download, size: 18),
                            label: Text(tr('SRT saqlaş', 'Сохранить SRT', 'Save SRT')),
                          ),
                        if (_manage && _has('summary') && job['status'] == 'ready')
                          TextButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _run(() async {
                                    await widget.archive!.summarize(transcriptJobId: job['id'] as String);
                                  }),
                            icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                            label: Text(
                              tr(
                                'Şu transkriptdan xulosa tayyorlaş',
                                'Сделать итоги по этой расшифровке',
                                'Summarize this transcript',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            if (transcripts.isEmpty)
              ResultsHint(
                tr('Transkript hali tayyorlanmagan.', 'Расшифровка ещё не готова.', 'The transcript is not ready yet.'),
              ),
          ],
        ),
        ResultsSection(
          icon: Icons.auto_awesome_outlined,
          title: tr('Xulosa va keyingi işlar', 'Итоги и следующие шаги', 'Summary and next steps'),
          description: tr(
            'Tayyorlangan matn qoralama hisoblanadi. Qaydlar va vazifalar mezbon tekşirib tasdiqlaganidan keyin qöşiladi.',
            'Подготовленный текст — черновик. Заметки и задачи добавятся после проверки и подтверждения организатором.',
            'The prepared text is a draft. Notes and tasks are added once the host has reviewed and approved them.',
          ),
          action: _manage && _has('summary')
              ? OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          await widget.archive!.summarize();
                        }),
                  child: Text(tr('Qaydlardan xulosa tayyorlaş', 'Сделать итоги по заметкам', 'Summarize the notes')),
                )
              : null,
          children: [
            for (final job in summaries)
              _Row(
                icon: Icons.description_outlined,
                status: _statusChip(context, job['status']),
                text: job['draft'] is Map ? (job['draft'] as Map)['summary'] as String? ?? '' : null,
                action: job['status'] == 'draft' && _manage
                    ? FilledButton.tonal(
                        onPressed: _busy ? null : () => _reviewSummary(job),
                        child: Text(tr('Tekşiriş', 'Проверить', 'Review')),
                      )
                    : null,
              ),
            if (summaries.isEmpty)
              ResultsHint(tr('Xulosa hali tayyorlanmagan.', 'Итоги ещё не подготовлены.', 'No summary yet.')),
          ],
        ),
        ResultsSection(
          icon: Icons.integration_instructions_outlined,
          title: tr('Jira vazifalari', 'Задачи Jira', 'Jira issues'),
          description: tr(
            'Uçraşuv vazifalarini Jira’ga yuboriş.',
            'Отправка задач встречи в Jira.',
            'Send the meeting tasks to Jira.',
          ),
          children: [
            for (final task in jiraTasks)
              _Row(
                icon: Icons.task_alt_rounded,
                text: task['text'] as String? ?? '',
                action: TextButton(
                  onPressed: _busy ? null : () => _jiraPreview(task),
                  child: Text(tr('Jira’ga tayyorlaş', 'Подготовить для Jira', 'Prepare for Jira')),
                ),
              ),
            for (final job in jira)
              _Row(
                icon: Icons.confirmation_number_outlined,
                text:
                    (job['preview'] as Map?)?['summary'] as String? ?? tr('Jira vazifasi', 'Задача Jira', 'Jira issue'),
                status: job['status'] == 'uncertain' ? null : _statusChip(context, job['status']),
                note: job['status'] == 'uncertain'
                    ? tr(
                        'Yaratilganini tasdiqlab bölmadi. Tekşiriş qayta vazifa yaratmaydi.',
                        'Не удалось подтвердить создание. Проверка не создаёт задачу повторно.',
                        'Could not confirm it was created. Checking again does not create another issue.',
                      )
                    : null,
                action: job['status'] == 'created'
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
                        child: Text((job['issue'] as Map?)?['key'] as String? ?? tr('Oçiş', 'Открыть', 'Open')),
                      )
                    : _manage && ['draft', 'pending', 'uncertain'].contains(job['status'])
                    ? TextButton(
                        onPressed: _busy ? null : () => _reviewJira(job),
                        child: Text(
                          job['status'] == 'draft'
                              ? tr('Körib çiqiş', 'Просмотреть', 'Review')
                              : tr('Natijani tekşiriş', 'Проверить результат', 'Check the result'),
                        ),
                      )
                    : null,
              ),
            if (jiraTasks.isEmpty && jira.isEmpty)
              ResultsHint(
                tr(
                  'Jira’ga hali heç narsa yuborilmagan.',
                  'В Jira пока ничего не отправлено.',
                  'Nothing sent to Jira yet.',
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _statusChip(BuildContext context, Object? status) {
    final c = MeetColors.of(context);
    final color = switch (status) {
      'ready' || 'confirmed' || 'created' => c.success,
      'failed' => c.danger,
      'draft' || 'uncertain' => c.warning,
      _ => c.accent,
    };
    return ResultChip(label: _status(status), color: color);
  }

  Widget _assignee(TextEditingController controller) {
    final members = [for (final id in (widget.state.data['members'] as List? ?? [])) id.toString()];
    return DropdownButtonFormField<String>(
      initialValue: members.contains(controller.text) ? controller.text : '',
      isExpanded: true,
      decoration: InputDecoration(labelText: tr('Mas’ul', 'Ответственный', 'Owner')),
      items: [
        DropdownMenuItem(value: '', child: Text(tr('Biriktirilmagan', 'Не назначен', 'Unassigned'))),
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
          title: Text(tr('Xulosani tekşiriş', 'Проверка итогов', 'Review the summary')),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: summary,
                    maxLines: 6,
                    decoration: InputDecoration(labelText: tr('Xulosa', 'Итоги', 'Summary')),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: decisions,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: tr(
                        'Qarorlar — har bir qatorda bitta',
                        'Решения — по одному в строке',
                        'Decisions, one per line',
                      ),
                    ),
                  ),
                  for (final task in tasks)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        children: [
                          TextField(
                            controller: task.text,
                            maxLines: 2,
                            decoration: InputDecoration(labelText: tr('Vazifa', 'Задача', 'Task')),
                          ),
                          _assignee(task.assignee),
                          TextField(
                            controller: task.date,
                            decoration: InputDecoration(
                              labelText: tr(
                                'Muddat: YYYY-MM-DD (ixtiyoriy)',
                                'Срок: ГГГГ-ММ-ДД (необязательно)',
                                'Due: YYYY-MM-DD (optional)',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: confirmed,
                    onChanged: (value) => update(() => confirmed = value ?? false),
                    title: Text(
                      tr(
                        'Matn, qarorlar va vazifalarni tekşirdim. Uçraşuvga qöşilsin.',
                        'Я проверил текст, решения и задачи. Добавить во встречу.',
                        'I reviewed the text, decisions and tasks. Add them to the meeting.',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Bekor qiliş', 'Отмена', 'Cancel'))),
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
              child: Text(tr('Tasdiqlaş', 'Подтвердить', 'Approve')),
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
            title: Text(tr('Jira vazifasini tayyorlaş', 'Подготовка задачи Jira', 'Prepare a Jira issue')),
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
                      decoration: InputDecoration(labelText: tr('Loyiha', 'Проект', 'Project')),
                    ),
                    TextField(
                      controller: title,
                      decoration: InputDecoration(labelText: tr('Sarlavha', 'Заголовок', 'Title')),
                    ),
                    TextField(
                      controller: description,
                      maxLines: 5,
                      decoration: InputDecoration(labelText: tr('Tavsif', 'Описание', 'Description')),
                    ),
                    _assignee(assignee),
                    TextField(
                      controller: date,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Muddat: YYYY-MM-DD (ixtiyoriy)',
                          'Срок: ГГГГ-ММ-ДД (необязательно)',
                          'Due: YYYY-MM-DD (optional)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Bekor qiliş', 'Отмена', 'Cancel'))),
              FilledButton(
                onPressed: () => Navigator.pop(context, {
                  'task_id': task['id'],
                  'project_key': project,
                  'summary': title.text,
                  'description': description.text,
                  'assignee_identity': assignee.text.trim().isEmpty ? null : assignee.text.trim(),
                  'due_date': date.text.trim().isEmpty ? null : date.text.trim(),
                }),
                child: Text(tr('Körib çiqiş', 'Просмотреть', 'Review')),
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
          title: Text(
            uncertain
                ? tr('Jira natijasini tekşiriş', 'Проверка результата Jira', 'Check the Jira result')
                : tr('Jira’ga yuborişni tasdiqlaş', 'Подтверждение отправки в Jira', 'Confirm sending to Jira'),
          ),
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
                    '${tr('Jira mas’uli', 'Ответственный в Jira', 'Jira owner')}: ${(job['payload'] as Map?)?['fields']?['assignee']?['accountId'] ?? tr('Biriktirilmagan', 'Не назначен', 'Unassigned')}\n${tr('Muddat', 'Срок', 'Due')}: ${preview['due_date'] ?? tr('Belgilanmagan', 'Не указан', 'Not set')}',
                  ),
                  if (uncertain)
                    Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Text(
                        tr(
                          'Avvalgi sörov natijasi qidiriladi. Yangi yaratiş sörovi yuborilmaydi.',
                          'Будет найден результат прошлого запроса. Новый запрос на создание не отправляется.',
                          'The result of the earlier request is looked up. No new create request is sent.',
                        ),
                      ),
                    )
                  else
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: approved,
                      onChanged: (v) => update(() => approved = v ?? false),
                      title: Text(
                        tr(
                          'Uşbu loyiha va maydonlarni tekşirdim. Jira vazifasi yaratilsin.',
                          'Я проверил проект и поля. Создать задачу Jira.',
                          'I reviewed this project and the fields. Create the Jira issue.',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Yopiş', 'Закрыть', 'Close'))),
            FilledButton(
              onPressed: uncertain || approved ? () => Navigator.pop(context, true) : null,
              child: Text(
                uncertain
                    ? tr('Tekşiriş', 'Проверить', 'Review')
                    : tr('Jira’da yaratiş', 'Создать в Jira', 'Create in Jira'),
              ),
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
  'queued' => tr('Navbatda', 'В очереди', 'Queued'),
  'starting' => tr('Boşlanmoqda', 'Запуск', 'Starting'),
  'running' => tr('Tayyorlanmoqda', 'Готовится', 'In progress'),
  'draft' => tr('Tekşiriş uçun qoralama', 'Черновик на проверку', 'Draft to review'),
  'confirmed' => tr('Tasdiqlangan', 'Утверждено', 'Approved'),
  'ready' => tr('Tayyor', 'Готово', 'Ready'),
  'created' => tr('Jira’da yaratildi', 'Создано в Jira', 'Created in Jira'),
  'failed' => tr('Bajarilmadi', 'Не выполнено', 'Failed'),
  'pending' => tr('Javob kutilmoqda', 'Ожидание ответа', 'Waiting for a response'),
  'uncertain' => tr('Natijani tekşiriş kerak', 'Нужно проверить результат', 'The result needs checking'),
  _ => tr('Tayyorlanmoqda', 'Готовится', 'In progress'),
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

/// One job or task inside a processing section.
class _Row extends StatelessWidget {
  const _Row({required this.icon, this.text, this.status, this.note, this.action});

  final IconData icon;
  final String? text;
  final Widget? status;
  final String? note;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final style = MeetText(c);
    final text = this.text;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(MeetShapes.md)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?status,
                if (text != null && text.isNotEmpty) ...[
                  if (status != null) const SizedBox(height: 6),
                  Text(text, maxLines: 3, overflow: TextOverflow.ellipsis, style: style.body),
                ],
                if (note != null) ...[
                  const SizedBox(height: 4),
                  Text(note!, style: style.caption.copyWith(color: c.warning)),
                ],
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action!],
        ],
      ),
    );
  }
}
