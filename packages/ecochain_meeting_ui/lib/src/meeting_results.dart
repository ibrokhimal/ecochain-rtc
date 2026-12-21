import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'artifact_export.dart';
import 'collaboration_canvas.dart';
import 'meet_design.dart';
import 'meeting_processing.dart';
import 'results_widgets.dart';
import 'strings.dart';

/// Read-only decisions, notes, tasks and whiteboards after a meeting ends.
class MeetingResults extends StatefulWidget {
  /// Uses the retained session snapshot, refreshing from the durable archive when available.
  const MeetingResults({super.key, required this.session});

  /// Session may already be disconnected; archive credentials remain instance-scoped.
  final RtcSession session;
  @override
  State<MeetingResults> createState() => _MeetingResultsState();
}

class _MeetingResultsState extends State<MeetingResults> {
  late RtcMeetingState _state;
  bool _loading = false;
  String? _notice;
  Timer? _poll;
  @override
  void initState() {
    super.initState();
    _state = widget.session.meetingState;
    _refresh();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_loading &&
          _state
              .items('jobs')
              .any(
                (j) => ['queued', 'starting', 'running', 'recording', 'processing', 'pending'].contains(j['status']),
              )) {
        _refresh();
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final archive = widget.session.archive;
    if (archive == null) {
      _notice = tr(
        'Server arxivi sozlanmagan. Şu sessiyada olingan qaydlar körsatilmoqda.',
        'Архив сервера не настроен. Показаны записи этой сессии.',
        'The server archive is not set up. Showing what this session recorded.',
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final state = await archive.read();
      if (mounted) setState(() => _state = state);
    } catch (_) {
      if (mounted) {
        setState(
          () => _notice = tr(
            'Arxivni oçib bölmadi. Sessiyada olingan qaydlar körsatilmoqda.',
            'Не удалось открыть архив. Показаны записи этой сессии.',
            'Could not open the archive. Showing what this session recorded.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static final _empty = {
    'notes': (Icons.sticky_note_2_outlined, () => tr('Qaydlar yöq', 'Заметок нет', 'No notes')),
    'decisions': (Icons.verified_outlined, () => tr('Qarorlar yöq', 'Решений нет', 'No decisions')),
    'tasks': (Icons.task_alt_rounded, () => tr('Vazifalar yöq', 'Задач нет', 'No tasks')),
  };

  Widget _list(String collection) {
    final items = _state.items(collection);
    final (icon, empty) = _empty[collection]!;
    return ResultsColumn(
      children: [
        ..._banner(),
        if (items.isEmpty)
          ResultsEmpty(
            icon: icon,
            title: empty(),
            hint: tr(
              'Uçraşuv paytida vositalar panelida qöşilganlari şu yerda körinadi.',
              'Здесь появится то, что добавят в панели инструментов во время встречи.',
              'What is added in the tools panel during the meeting shows up here.',
            ),
          )
        else
          for (final item in items)
            collection == 'tasks'
                ? _task(item)
                : ResultCard(
                    icon: icon,
                    iconColor: collection == 'decisions' ? MeetColors.of(context).success : null,
                    title: item['text'] as String? ?? '',
                  ),
      ],
    );
  }

  Widget _task(Map<String, dynamic> item) {
    final c = MeetColors.of(context);
    final assignee = (item['assignee'] as String? ?? '').trim();
    final due = (item['due_date'] as String? ?? '').trim();
    final (String status, Color? color, IconData statusIcon) = switch (item['status']) {
      'done' => (tr('Bajarildi', 'Выполнено', 'Done'), c.success, Icons.check_circle_rounded),
      'in_progress' => (tr('Bajarilmoqda', 'В работе', 'In progress'), c.accent, Icons.timelapse_rounded),
      _ => (tr('Oçiq', 'Открыто', 'Open'), null, Icons.radio_button_unchecked_rounded),
    };
    return ResultCard(
      icon: statusIcon,
      iconColor: color ?? c.textSecondary,
      title: item['text'] as String? ?? '',
      details: [
        ResultChip(label: status, color: color),
        if (assignee.isNotEmpty) ResultChip(label: assignee, icon: Icons.person_outline_rounded),
        if (due.isNotEmpty) ResultChip(label: due, icon: Icons.event_outlined),
      ],
    );
  }

  List<Widget> _banner() => [if (_notice case final notice?) ResultsBanner(message: notice)];

  Widget _boards() {
    final boards = _state.items('presentations').where((p) => p['kind'] == 'board').toList();
    return ResultsColumn(
      children: [
        ..._banner(),
        if (boards.isEmpty)
          ResultsEmpty(
            icon: Icons.draw_outlined,
            title: tr('Doskalar yöq', 'Досок нет', 'No boards'),
            hint: tr(
              'Uçraşuvda oçilgan umumiy doskalar şu yerda saqlanadi.',
              'Здесь сохраняются общие доски, открытые на встрече.',
              'Shared boards opened in the meeting are kept here.',
            ),
          )
        else
          for (final (i, p) in boards.indexed)
            ResultCard(
              icon: Icons.draw_outlined,
              title: boards.length == 1
                  ? tr('Umumiy doska', 'Общая доска', 'Shared board')
                  : '${tr('Umumiy doska', 'Общая доска', 'Shared board')} ${i + 1}',
              trailing: Icon(Icons.chevron_right_rounded, color: MeetColors.of(context).textTertiary),
              onTap: () => _board(p),
            ),
      ],
    );
  }

  Widget _recordings(BuildContext context) {
    final c = MeetColors.of(context);
    final recordings = _state.items('recordings');
    return ResultsColumn(
      children: [
        ..._banner(),
        if (recordings.isEmpty)
          ResultsEmpty(
            icon: Icons.videocam_outlined,
            title: tr('Yozuvlar yöq', 'Записей нет', 'No recordings'),
            hint: tr(
              'Mezbon uçraşuvni yozib olsa, yozuv şu yerda paydo böladi.',
              'Если организатор запишет встречу, запись появится здесь.',
              'If the host records the meeting, the recording appears here.',
            ),
          )
        else
          for (final recording in recordings)
            ResultCard(
              icon: Icons.play_arrow_rounded,
              iconColor: recording['status'] == 'failed' ? c.danger : null,
              title: tr('Uçraşuv yozuvi', 'Запись встречи', 'Meeting recording'),
              details: [
                switch (recording['status']) {
                  'ready' => ResultChip(
                    label: tr('Körişga tayyor', 'Готово к просмотру', 'Ready to watch'),
                    color: c.success,
                  ),
                  'failed' => ResultChip(
                    label: tr(
                      'Yozuvni tayyorlab bölmadi',
                      'Не удалось подготовить запись',
                      'Could not prepare the recording',
                    ),
                    color: c.danger,
                  ),
                  'recording' => ResultChip(label: tr('Yozilmoqda', 'Идёт запись', 'Recording'), color: c.danger),
                  _ => ResultChip(label: tr('Tayyorlanmoqda…', 'Готовится…', 'Preparing…'), color: c.warning),
                },
              ],
              trailing: recording['status'] == 'ready'
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (recording['video_file_id'] != null)
                          IconButton(
                            tooltip: tr('Yuklab oliş (MP4)', 'Скачать (MP4)', 'Download (MP4)'),
                            icon: const Icon(Icons.download_outlined),
                            onPressed: () => _openRecording(context, recording, download: true),
                          ),
                        const SizedBox(width: 4),
                        FilledButton.tonalIcon(
                          onPressed: () => _openRecording(context, recording),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text(tr('Köriş', 'Смотреть', 'Watch')),
                        ),
                      ],
                    )
                  : null,
              onTap: recording['status'] == 'ready' ? () => _openRecording(context, recording) : null,
            ),
      ],
    );
  }

  Tab _tab(String label, int count) => Tab(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: MeetColors.of(context).surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count', style: MeetText.of(context).micro.copyWith(fontWeight: FontWeight.w700)),
          ),
        ],
      ],
    ),
  );

  void _board(Map<String, dynamic> presentation) {
    var page = 0;
    final objects = _state.objects.where((o) => o['presentation_id'] == presentation['id']).toList();
    final last = objects.map((o) => (o['page'] as num?)?.toInt() ?? 0).fold(0, (int a, int b) => a > b ? a : b);
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => Dialog.fullscreen(
          child: Column(
            children: [
              AppBar(
                title: Text(tr('Uçraşuv doskasi', 'Доска встречи', 'Meeting board')),
                actions: [
                  IconButton(
                    tooltip: tr('Oldingi sahifa', 'Предыдущая страница', 'Previous page'),
                    onPressed: page > 0 ? () => setDialog(() => page--) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Center(child: Text('${page + 1} / ${last + 1}')),
                  IconButton(
                    tooltip: tr('Keyingi sahifa', 'Следующая страница', 'Next page'),
                    onPressed: page < last ? () => setDialog(() => page++) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Expanded(
                child: CollaborationCanvas(
                  state: RtcMeetingState.fromJson({
                    ..._state.data,
                    'presentation': {...presentation, 'paused': false, 'page': page},
                  }),
                  participantId: null,
                  isHost: false,
                  onAction: (_) async {},
                  loadImage: widget.session.archive?.image,
                  child: const ColoredBox(color: Color(0xfff9faf7)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the browser player, which starts the composed MP4 download when [download] is set.
  Future<void> _openRecording(BuildContext context, Map<String, dynamic> recording, {bool download = false}) async {
    try {
      final uri = await widget.session.archive!.playbackLink(recording['id'] as String, download: download);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('browser unavailable');
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              download
                  ? tr('Yozuvni yuklab bölmadi.', 'Не удалось скачать запись.', 'Could not download the recording.')
                  : tr('Yozuvni oçib bölmadi.', 'Не удалось открыть запись.', 'Could not open the recording.'),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: MeetingStrings.languageListenable,
    builder: (context, _, _) => _build(context),
  );
  Widget _build(BuildContext context) => DefaultTabController(
    length: 6,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr('Uçraşuv natijalari', 'Итоги встречи', 'Meeting results')),
        actions: [
          IconButton(
            tooltip: tr('Yangilaş', 'Обновить', 'Refresh'),
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: tr('Eksport', 'Экспорт', 'Export'),
            icon: const Icon(Icons.download_outlined),
            onSelected: (value) async {
              try {
                if (value == 'json') {
                  await exportMeetingJson(_state.data);
                } else {
                  await saveMeetingArtifact(
                    Uint8List.fromList(utf8.encode(meetingTasksCsv(_state.items('tasks')))),
                    'vazifalar.csv',
                    'csv',
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr('Eksport bajarilmadi.', 'Экспорт не выполнен.', 'Export failed.'))),
                  );
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'json', child: Text(tr('JSON saqlaş', 'Сохранить JSON', 'Save JSON'))),
              PopupMenuItem(value: 'csv', child: Text(tr('Vazifalar CSV', 'Задачи CSV', 'Tasks CSV'))),
            ],
          ),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            _tab(tr('Qaydlar', 'Заметки', 'Notes'), _state.items('notes').length),
            _tab(tr('Qarorlar', 'Решения', 'Decisions'), _state.items('decisions').length),
            _tab(tr('Vazifalar', 'Задачи', 'Tasks'), _state.items('tasks').length),
            _tab(
              tr('Doskalar', 'Доски', 'Boards'),
              _state.items('presentations').where((p) => p['kind'] == 'board').length,
            ),
            _tab(tr('Yozuvlar', 'Записи', 'Recordings'), _state.items('recordings').length),
            _tab(tr('Transkript va xulosa', 'Расшифровка и итоги', 'Transcript and summary'), 0),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: TabBarView(
              children: [
                _list('notes'),
                _list('decisions'),
                _list('tasks'),
                _boards(),
                _recordings(context),
                MeetingProcessing(state: _state, archive: widget.session.archive, onChanged: _refresh, notice: _notice),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
