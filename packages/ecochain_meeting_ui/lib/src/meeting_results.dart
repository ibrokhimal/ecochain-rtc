import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'artifact_export.dart';
import 'collaboration_canvas.dart';
import 'meeting_processing.dart';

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
      _notice = 'Server arxivi sozlanmagan. Shu sessiyada olingan qaydlar ko‘rsatilmoqda.';
      return;
    }
    setState(() => _loading = true);
    try {
      final state = await archive.read();
      if (mounted) setState(() => _state = state);
    } catch (_) {
      if (mounted) setState(() => _notice = 'Arxivni ochib bo‘lmadi. Sessiyada olingan qaydlar ko‘rsatilmoqda.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _list(String collection) {
    final items = _state.items(collection);
    return items.isEmpty
        ? const Center(child: Text('Hozircha ma’lumot yo‘q.'))
        : ListView(
            children: [
              for (final item in items)
                ListTile(
                  title: Text(item['text'] as String? ?? ''),
                  subtitle: collection == 'tasks'
                      ? Text(
                          '${item['assignee'] ?? ''} · ${item['due_date'] ?? ''} · ${switch (item['status']) {
                            'done' => 'Bajarildi',
                            'in_progress' => 'Bajarilmoqda',
                            _ => 'Ochiq',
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
                title: const Text('Uchrashuv doskasi'),
                actions: [
                  IconButton(
                    tooltip: 'Oldingi sahifa',
                    onPressed: page > 0 ? () => setDialog(() => page--) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Center(child: Text('${page + 1} / ${last + 1}')),
                  IconButton(
                    tooltip: 'Keyingi sahifa',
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
          SnackBar(content: Text(download ? 'Yozuvni yuklab bo‘lmadi.' : 'Yozuvni ochib bo‘lmadi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 6,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Uchrashuv natijalari'),
        actions: [
          IconButton(tooltip: 'Yangilash',onPressed: _loading?null:_refresh,icon:const Icon(Icons.refresh)),
          PopupMenuButton<String>(
            tooltip: 'Eksport',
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
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Eksport bajarilmadi.')));
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'json', child: Text('JSON saqlash')),
              PopupMenuItem(value: 'csv', child: Text('Vazifalar CSV')),
            ],
          ),
        ],
        bottom: const TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Qaydlar'),
            Tab(text: 'Qarorlar'),
            Tab(text: 'Vazifalar'),
            Tab(text: 'Doskalar'),
            Tab(text: 'Yozuvlar'),
            Tab(text: 'Transkript va xulosa'),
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
                        title: const Text('Umumiy doska'),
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
                        title: const Text('Uchrashuv yozuvi'),
                        subtitle: Text(switch (recording['status']) {
                          'ready' => 'Ko‘rishga tayyor',
                          'failed' => 'Yozuvni tayyorlab bo‘lmadi',
                          'recording' => 'Yozilmoqda',
                          _ => 'Tayyorlanmoqda…',
                        }),
                        trailing: recording['status'] == 'ready' && recording['video_file_id'] != null
                            ? IconButton(
                                tooltip: 'Yuklab olish (MP4)',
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
