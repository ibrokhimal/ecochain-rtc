import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'artifact_export.dart';
import 'collaboration_canvas.dart';
import 'meeting_processing.dart';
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
        'Server arxivi sozlanmagan. Shu sessiyada olingan qaydlar ko‘rsatilmoqda.',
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
            'Arxivni ochib bo‘lmadi. Sessiyada olingan qaydlar ko‘rsatilmoqda.',
            'Не удалось открыть архив. Показаны записи этой сессии.',
            'Could not open the archive. Showing what this session recorded.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _list(String collection) {
    final items = _state.items(collection);
    return items.isEmpty
        ? Center(child: Text(tr('Hozircha ma’lumot yo‘q.', 'Пока нет данных.', 'Nothing here yet.')))
        : ListView(
            children: [
              for (final item in items)
                ListTile(
                  title: Text(item['text'] as String? ?? ''),
                  subtitle: collection == 'tasks'
                      ? Text(
                          '${item['assignee'] ?? ''} · ${item['due_date'] ?? ''} · ${switch (item['status']) {
                            'done' => tr('Bajarildi', 'Выполнено', 'Done'),
                            'in_progress' => tr('Bajarilmoqda', 'В работе', 'In progress'),
                            _ => tr('Ochiq', 'Открыто', 'Open'),
                          }}',
                        )
                      : null,
                ),
            ],
          );
  }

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
                title: Text(tr('Uchrashuv doskasi', 'Доска встречи', 'Meeting board')),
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
                  ? tr('Yozuvni yuklab bo‘lmadi.', 'Не удалось скачать запись.', 'Could not download the recording.')
                  : tr('Yozuvni ochib bo‘lmadi.', 'Не удалось открыть запись.', 'Could not open the recording.'),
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
        title: Text(tr('Uchrashuv natijalari', 'Итоги встречи', 'Meeting results')),
        actions: [
          IconButton(
            tooltip: tr('Yangilash', 'Обновить', 'Refresh'),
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
              PopupMenuItem(value: 'json', child: Text(tr('JSON saqlash', 'Сохранить JSON', 'Save JSON'))),
              PopupMenuItem(value: 'csv', child: Text(tr('Vazifalar CSV', 'Задачи CSV', 'Tasks CSV'))),
            ],
          ),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: tr('Qaydlar', 'Заметки', 'Notes')),
            Tab(text: tr('Qarorlar', 'Решения', 'Decisions')),
            Tab(text: tr('Vazifalar', 'Задачи', 'Tasks')),
            Tab(text: tr('Doskalar', 'Доски', 'Boards')),
            Tab(text: tr('Yozuvlar', 'Записи', 'Recordings')),
            Tab(text: tr('Transkript va xulosa', 'Расшифровка и итоги', 'Transcript and summary')),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_notice != null) Padding(padding: const EdgeInsets.all(12), child: Text(_notice!)),
          Expanded(
            child: TabBarView(
              children: [
                _list('notes'),
                _list('decisions'),
                _list('tasks'),
                ListView(
                  children: [
                    for (final p in _state.items('presentations').where((p) => p['kind'] == 'board'))
                      ListTile(
                        leading: const Icon(Icons.draw_outlined),
                        title: Text(tr('Umumiy doska', 'Общая доска', 'Shared board')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _board(p),
                      ),
                  ],
                ),
                ListView(
                  children: [
                    for (final recording in _state.items('recordings'))
                      ListTile(
                        leading: const Icon(Icons.play_circle_outline),
                        title: Text(tr('Uchrashuv yozuvi', 'Запись встречи', 'Meeting recording')),
                        subtitle: Text(switch (recording['status']) {
                          'ready' => tr('Ko‘rishga tayyor', 'Готово к просмотру', 'Ready to watch'),
                          'failed' => tr(
                            'Yozuvni tayyorlab bo‘lmadi',
                            'Не удалось подготовить запись',
                            'Could not prepare the recording',
                          ),
                          'recording' => tr('Yozilmoqda', 'Идёт запись', 'Recording'),
                          _ => tr('Tayyorlanmoqda…', 'Готовится…', 'Preparing…'),
                        }),
                        trailing: recording['status'] == 'ready' && recording['video_file_id'] != null
                            ? IconButton(
                                tooltip: tr('Yuklab olish (MP4)', 'Скачать (MP4)', 'Download (MP4)'),
                                icon: const Icon(Icons.download_outlined),
                                onPressed: () => _openRecording(context, recording, download: true),
                              )
                            : null,
                        onTap: recording['status'] == 'ready' ? () => _openRecording(context, recording) : null,
                      ),
                  ],
                ),
                MeetingProcessing(state: _state, archive: widget.session.archive, onChanged: _refresh),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
