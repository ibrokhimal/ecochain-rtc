import 'meeting_dialog.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'meet_design.dart';
import 'artifact_export.dart';
import 'strings.dart';

/// The side panels of the meeting screen, one per top bar button.
enum MeetingPanel {
  /// Participants, guests asking to join and raised hands.
  users,

  /// Notes, agenda, tasks, decisions, questions and polls.
  materials,

  /// Room settings of the host and the app language.
  settings,
}

/// Languages the app offers in [MeetingPanel.settings].
class MeetingLanguages {
  /// Creates the choice.
  const MeetingLanguages({required this.names, required this.current, required this.onChanged});

  /// Language code to its name in that language, in display order.
  final Map<String, String> names;

  /// Code of the language in use.
  final String current;

  /// Switches the app to a language code of [names].
  final void Function(String code) onChanged;
}

/// Number on the users button: raised hands, plus guests waiting for the host.
int meetingUsersAttention(RtcSession session) =>
    session.meetingState.items('hands').length +
    (session.isHost ? session.waitingParticipants.length + _recordRequests(session).length : 0);

/// Who waits for a host's permission to record.
List<RtcLocalRecording> _recordRequests(RtcSession session) => [
  for (final r in session.localRecordings)
    if (r.status == RtcLocalRecordingStatus.requested && r.participantId != session.localParticipant?.id) r,
];

/// Shared workspace panels, backed by the same session in both applications.
class MeetingToolsPanel extends StatefulWidget {
  /// Builds the [panel] of [session].
  const MeetingToolsPanel({
    super.key,
    required this.session,
    required this.onClose,
    this.panel = MeetingPanel.materials,
    this.languages,
  });

  /// Session owns the data independently of this panel.
  final RtcSession session;

  /// Collapses the sidebar or dismisses the mobile sheet.
  final VoidCallback onClose;

  /// Which panel to show.
  final MeetingPanel panel;

  /// Language choice in [MeetingPanel.settings]; hidden when `null`.
  final MeetingLanguages? languages;
  @override
  State<MeetingToolsPanel> createState() => _MeetingToolsPanelState();
}

class _MeetingToolsPanelState extends State<MeetingToolsPanel> {
  bool _busy = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.session.meetingState.data['active_agenda'] != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _action(Map<String, dynamic> a) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.session.meetingAction(a);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Özgariş saqlanmadi. Holat yangilangan yoki ruxsat yöq.',
                'Изменение не сохранено. Состояние обновилось или нет прав.',
                'The change was not saved. The state changed or you lack permission.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _id() => DateTime.now().microsecondsSinceEpoch.toString();
  Future<void> _edit(String type, String title, {Map<String, dynamic>? item}) async {
    final text = TextEditingController(text: item?['text'] as String?);
    final date = TextEditingController(text: item?['due_date'] as String?);
    final duration = TextEditingController(text: '${item?['duration_secs'] ?? 300}');
    String assignee = item?['assignee'] as String? ?? '';
    String status = item?['status'] as String? ?? 'open';
    final participants = widget.session.participants;
    final saved = await showMeetingDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: text,
                    autofocus: true,
                    maxLines: 4,
                    maxLength: 2000,
                    decoration: InputDecoration(labelText: tr('Matn', 'Текст', 'Text')),
                  ),
                  if (type == 'task.put') ...[
                    DropdownButtonFormField<String>(
                      initialValue: participants.any((p) => p.identity == assignee) ? assignee : '',
                      decoration: InputDecoration(labelText: tr('Mas’ul', 'Ответственный', 'Owner')),
                      items: [
                        DropdownMenuItem(value: '', child: Text(tr('Belgilanmagan', 'Не указан', 'Not set'))),
                        for (final p in participants) DropdownMenuItem(value: p.identity, child: Text(p.name)),
                      ],
                      onChanged: (v) => assignee = v ?? '',
                    ),
                    TextField(
                      controller: date,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: tr('Muddat', 'Срок', 'Due'),
                        suffixIcon: Icon(MeetIcons.calendar),
                      ),
                      onTap: () async {
                        final now = DateTime.now();
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(date.text) ?? now,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (selected != null) {
                          date.text =
                              '${selected.year.toString().padLeft(4, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}';
                        }
                      },
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: InputDecoration(labelText: tr('Holat', 'Статус', 'Status')),
                      items: [
                        DropdownMenuItem(value: 'open', child: Text(tr('Oçiq', 'Открыто', 'Open'))),
                        DropdownMenuItem(
                          value: 'in_progress',
                          child: Text(tr('Bajarilmoqda', 'В работе', 'In progress')),
                        ),
                        DropdownMenuItem(value: 'done', child: Text(tr('Bajarildi', 'Выполнено', 'Done'))),
                      ],
                      onChanged: (v) => status = v ?? 'open',
                    ),
                  ],
                  if (type == 'agenda.put')
                    TextField(
                      controller: duration,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: tr('Vaqt (soniya)', 'Время (секунды)', 'Time (seconds)')),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Bekor qiliş', 'Отмена', 'Cancel')),
            ),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Saqlaş', 'Сохранить', 'Save'))),
          ],
        ),
      ),
    );
    if (saved == true && text.text.trim().isNotEmpty) {
      await _action({
        'type': type,
        'id': item?['id'] ?? _id(),
        'text': text.text.trim(),
        'expected_revision': item?['revision'] ?? 0,
        if (type == 'task.put') ...{'assignee': assignee, 'due_date': date.text, 'status': status},
        if (type == 'agenda.put') 'duration_secs': int.tryParse(duration.text) ?? 300,
      });
    }
    text.dispose();
    date.dispose();
    duration.dispose();
  }

  Future<void> _poll() async {
    final question = TextEditingController();
    final options = TextEditingController();
    final saved = await showMeetingDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Yangi sörov', 'Новый опрос', 'New poll')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: question,
              maxLength: 500,
              decoration: InputDecoration(labelText: tr('Savol', 'Вопрос', 'Question')),
            ),
            TextField(
              controller: options,
              maxLines: 5,
              maxLength: 2000,
              decoration: InputDecoration(
                labelText: tr(
                  'Variantlar — har biri yangi qatorda',
                  'Варианты — каждый с новой строки',
                  'Options, one per line',
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Bekor qiliş', 'Отмена', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Boşlaş', 'Начать', 'Start'))),
        ],
      ),
    );
    if (saved == true) {
      await _action({
        'type': 'poll.create',
        'id': _id(),
        'question': question.text.trim(),
        'options': options.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      });
    }
    question.dispose();
    options.dispose();
  }

  Future<void> _answer(Map<String, dynamic> item) async {
    final text = TextEditingController();
    final saved = await showMeetingDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Javob', 'Ответ', 'Answer')),
        content: TextField(controller: text, maxLines: 4, maxLength: 2000),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Javob berildi', 'Ответ дан', 'Answered')),
          ),
        ],
      ),
    );
    if (saved == true && text.text.trim().isNotEmpty) {
      await _action({
        'type': 'question.answer',
        'id': item['id'],
        'text': text.text.trim(),
        'expected_revision': item['revision'],
      });
    }
    text.dispose();
  }

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, style: MeetText.of(context).secondary, textAlign: TextAlign.center),
  );
  Widget _items(String collection, String type, String title, IconData icon, {bool hostOnly = false}) {
    final state = widget.session.meetingState;
    final items = state.items(collection);
    final canEdit = !hostOnly || widget.session.isHost;
    return Column(
      children: [
        Expanded(
          child: items.isEmpty
              ? _empty(
                  tr(
                    'Hozirça ${title.toLowerCase()} yöq.',
                    'Пока пусто: ${title.toLowerCase()}.',
                    'No ${title.toLowerCase()} yet.',
                  ),
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final active = (state.data['active_agenda'] as Map?)?['id'] == item['id'];
                    String subtitle = '';
                    if (collection == 'tasks') {
                      final p = widget.session.participants.where((p) => p.identity == item['assignee']).firstOrNull;
                      subtitle =
                          '${p?.name ?? item['assignee'] ?? ''} · ${item['due_date'] ?? ''} · ${switch (item['status']) {
                            'done' => tr('Bajarildi', 'Выполнено', 'Done'),
                            'in_progress' => tr('Bajarilmoqda', 'В работе', 'In progress'),
                            _ => tr('Oçiq', 'Открыто', 'Open'),
                          }}';
                    }
                    if (collection == 'agenda') {
                      subtitle = '${item['duration_secs']} ${tr('soniya', 'с', 's')}';
                      if (active) {
                        final start = ((state.data['active_agenda'] as Map)['started_at'] as num).toInt();
                        final remaining =
                            (item['duration_secs'] as num).toInt() -
                            (DateTime.now().millisecondsSinceEpoch ~/ 1000 - start);
                        subtitle = remaining < 0
                            ? tr('Vaqt tugadi', 'Время вышло', 'Time is up')
                            : "${tr('Qoldi', 'Осталось', 'Left')}: ${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}";
                      }
                    }
                    return ListTile(
                      leading: Icon(
                        active ? MeetIcons.play : icon,
                        color: active ? MeetColors.of(context).accent : MeetColors.of(context).textSecondary,
                      ),
                      title: Text(item['text'] as String),
                      subtitle: subtitle.isEmpty ? null : Text(subtitle),
                      onTap: canEdit ? () => _edit(type, title, item: item) : null,
                      trailing: collection == 'agenda' && widget.session.isHost
                          ? IconButton(
                              tooltip: tr('Mavzuni boşlaş', 'Начать тему', 'Start the topic'),
                              onPressed: _busy ? null : () => _action({'type': 'agenda.start', 'id': item['id']}),
                              icon: const Icon(MeetIcons.playSmall, size: 18),
                            )
                          : null,
                    );
                  },
                ),
        ),
        if (canEdit)
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _busy ? null : () => _edit(type, title),
              icon: const Icon(MeetIcons.add, size: 18),
              label: Text(tr('$title qöşiş', 'Добавить: $title', 'Add ${title.toLowerCase()}')),
            ),
          ),
      ],
    );
  }

  Widget _questions() {
    final items = widget.session.meetingState.items('questions');
    return Column(
      children: [
        Expanded(
          child: items.isEmpty
              ? _empty(tr('Savollarni şu yerga yozing.', 'Пишите вопросы здесь.', 'Write your questions here.'))
              : ListView(
                  children: [
                    for (final q in items)
                      ListTile(
                        title: Text(q['text'] as String),
                        subtitle: q['answered'] == true ? Text(q['answer'] as String) : null,
                        leading: IconButton(
                          tooltip: tr('Ovoz beriş', 'Голосовать', 'Vote'),
                          onPressed: _busy ? null : () => _action({'type': 'question.vote', 'id': q['id']}),
                          icon: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(MeetIcons.thumbsUp, size: 18),
                              Text('${(q['votes'] as List).length}'),
                            ],
                          ),
                        ),
                        trailing: widget.session.isHost && q['answered'] != true
                            ? IconButton(
                                tooltip: tr('Javob beriş', 'Ответить', 'Answer'),
                                icon: const Icon(MeetIcons.reply),
                                onPressed: () => _answer(q),
                              )
                            : q['answered'] == true
                            ? Icon(MeetIcons.done, color: MeetColors.of(context).success)
                            : null,
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _busy ? null : () => _edit('question.add', tr('Savol', 'Вопрос', 'Question')),
            icon: const Icon(MeetIcons.add),
            label: Text(tr('Savol beriş', 'Задать вопрос', 'Ask a question')),
          ),
        ),
      ],
    );
  }

  Widget _polls() {
    final state = widget.session.meetingState;
    final items = state.items('polls');
    return Column(
      children: [
        Expanded(
          child: items.isEmpty
              ? _empty(tr('Ovoz beriş sörovlari şu yerda körinadi.', 'Здесь появятся опросы.', 'Polls appear here.'))
              : ListView(
                  children: [
                    for (final p in items)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(p['question'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            for (var i = 0; i < (p['options'] as List).length; i++)
                              OutlinedButton(
                                onPressed: _busy || p['closed'] == true
                                    ? null
                                    : () => _action({'type': 'poll.vote', 'id': p['id'], 'option': i}),
                                child: Text(
                                  '${p['options'][i]} · ${(p['votes'] as Map).values.where((v) => v == i).length}',
                                ),
                              ),
                            Text(
                              '${(p['votes'] as Map).length} ovoz · ${p['closed'] == true ? 'Yakunlangan' : tr('Oçiq', 'Открыто', 'Open')}',
                              style: MeetText.of(context).caption,
                            ),
                            if (widget.session.isHost && p['closed'] != true)
                              TextButton(
                                onPressed: () => _action({'type': 'poll.close', 'id': p['id']}),
                                child: Text(tr('Sörovni yakunlaş', 'Завершить опрос', 'Close the poll')),
                              ),
                            const Divider(),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        if (widget.session.isHost)
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _busy ? null : _poll,
              icon: const Icon(MeetIcons.add),
              label: Text(tr('Sörov yaratiş', 'Создать опрос', 'Create a poll')),
            ),
          ),
      ],
    );
  }

  Widget _section(String title, int count) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
    child: Text('$title ($count)', style: MeetText(MeetColors.dark).caption),
  );

  Future<void> _answerRecording(String participantId, bool allow) =>
      _action({'type': 'local_recording.respond', 'participant_id': participantId, 'allow': allow});

  Widget _users() {
    final session = widget.session;
    final state = session.meetingState;
    final c = MeetColors.of(context);
    final mode = (state.data['drawing_policy'] as Map?)?['mode'] ?? 'presenter';
    final waiting = session.isHost ? session.waitingParticipants : const <Map<String, dynamic>>[];
    final recordRequests = session.isHost ? _recordRequests(session) : const <RtcLocalRecording>[];
    final recorders = {for (final r in session.localRecordings) r.participantId: r.status};
    final hands = [
      for (final h in state.items('hands')) ?session.participants.where((p) => p.id == h['participant_id']).firstOrNull,
    ];
    return ListView(
      children: [
        if (waiting.isNotEmpty) ...[
          _section(tr('Kirişga ruxsat sörayotganlar', 'Просят войти', 'Asking to join'), waiting.length),
          for (final guest in waiting)
            ListTile(
              leading: Icon(MeetIcons.hourglass, color: c.warning),
              title: Text(guest['name'] as String),
              subtitle: Text(tr('Ruxsat kutilmoqda', 'Ждёт разрешения', 'Waiting to be let in')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: tr('Qabul qiliş', 'Впустить', 'Admit'),
                    onPressed: _busy ? null : () => _action({'type': 'lobby.admit', 'id': guest['id']}),
                    icon: Icon(MeetIcons.check, color: c.success),
                  ),
                  IconButton(
                    tooltip: tr('Rad etiş', 'Отклонить', 'Decline'),
                    onPressed: _busy ? null : () => _action({'type': 'lobby.reject', 'id': guest['id']}),
                    icon: const Icon(MeetIcons.close),
                  ),
                ],
              ),
            ),
        ],
        if (recordRequests.isNotEmpty) ...[
          _section(
            tr('Yozib olişga ruxsat sörayotganlar', 'Просят разрешить запись', 'Asking to record'),
            recordRequests.length,
          ),
          for (final request in recordRequests)
            ListTile(
              leading: Icon(MeetIcons.record, color: c.danger),
              title: Text(request.name),
              subtitle: Text(tr('Öz kompyuteriga', 'На свой компьютер', 'To their own computer')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: tr('Ruxsat beriş', 'Разрешить', 'Allow'),
                    onPressed: _busy ? null : () => _answerRecording(request.participantId, true),
                    icon: Icon(MeetIcons.check, color: c.success),
                  ),
                  IconButton(
                    tooltip: tr('Rad etiş', 'Отклонить', 'Decline'),
                    onPressed: _busy ? null : () => _answerRecording(request.participantId, false),
                    icon: const Icon(MeetIcons.close),
                  ),
                ],
              ),
            ),
        ],
        if (hands.isNotEmpty) ...[
          _section(tr('Qöl kötarganlar', 'Подняли руку', 'Raised hands'), hands.length),
          for (final p in hands)
            ListTile(
              leading: Icon(MeetIcons.hand, color: c.warning),
              title: Text('${p.name}${p.isLocal ? ' (siz)' : ''}'),
              trailing: session.isHost || p.isLocal
                  ? IconButton(
                      tooltip: tr('Qölni tuşiriş', 'Опустить руку', 'Lower hand'),
                      onPressed: _busy
                          ? null
                          : () => _action({'type': 'hand.set', 'participant_id': p.id, 'raised': false}),
                      icon: const Icon(MeetIcons.close),
                    )
                  : null,
            ),
        ],
        _section(tr('Iştirokçilar', 'Участники', 'Participants'), session.participants.length),
        if (session.isHost)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _busy ? null : () => _action({'type': 'participant.mute', 'participant_id': 'all'}),
              icon: const Icon(MeetIcons.micOff),
              label: Text(tr('Barçani ovozsiz qiliş', 'Выключить звук у всех', 'Mute everyone')),
            ),
          ),
        for (final p in session.participants)
          ListTile(
            title: Text('${p.name}${p.isLocal ? ' (siz)' : ''}'),
            subtitle: Text(
              '${p.role == RtcRole.host ? tr('Mezbon', 'Организатор', 'Host') : tr('Iştirokçi', 'Участник', 'Participant')}${(state.data['feedback'] as Map?)?[p.id] == 'understood'
                  ? tr(' · Tuşundim', ' · Понятно', ' · Understood')
                  : (state.data['feedback'] as Map?)?[p.id] == 'confused'
                  ? tr(' · Tuşunmadim', ' · Непонятно', ' · Confused')
                  : ''}${recorders[p.id] == RtcLocalRecordingStatus.recording ? tr(' · Yozib olmoqda', ' · Ведёт запись', ' · Recording') : ''}',
            ),
            leading: Icon(
              state.items('hands').any((v) => v['participant_id'] == p.id) ? MeetIcons.hand : MeetIcons.person,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (session.isHost && mode == 'selected')
                  Checkbox(
                    value: ((state.data['drawing_policy'] as Map)['participant_ids'] as List).contains(p.id),
                    onChanged: _busy
                        ? null
                        : (checked) {
                            final ids = List<String>.from(
                              (state.data['drawing_policy'] as Map)['participant_ids'] as List,
                            );
                            if (checked == true) {
                              ids.add(p.id);
                            } else {
                              ids.remove(p.id);
                            }
                            _action({'type': 'drawing.policy', 'mode': 'selected', 'participant_ids': ids});
                          },
                  ),
                if (session.isHost && !p.isLocal)
                  PopupMenuButton<String>(
                    tooltip: tr('Qatnaşçini boşqariş', 'Управление участником', 'Manage participant'),
                    onSelected: (v) async {
                      try {
                        if (v == 'remove') await session.removeParticipant(p.id);
                        if (v == 'mute') await _action({'type': 'participant.mute', 'participant_id': p.id});
                        if (v == 'present') await _action({'type': 'presentation.offer', 'participant_id': p.id});
                        if (v == 'hand') await _action({'type': 'hand.set', 'participant_id': p.id, 'raised': false});
                        if (v == 'record') await _answerRecording(p.id, false);
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(tr('Amal bajarilmadi.', 'Действие не выполнено.', 'The action failed.')),
                            ),
                          );
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'mute', child: Text(tr('Ovozsiz qiliş', 'Выключить звук', 'Mute'))),
                      PopupMenuItem(
                        value: 'present',
                        child: Text(tr('Taqdimotni topşiriş', 'Передать презентацию', 'Hand over the presentation')),
                      ),
                      PopupMenuItem(
                        value: 'hand',
                        child: Text(tr('Qölini tuşiriş', 'Опустить руку', 'Lower their hand')),
                      ),
                      if (recorders[p.id] case final status? when status != RtcLocalRecordingStatus.requested)
                        PopupMenuItem(
                          value: 'record',
                          child: Text(
                            status == RtcLocalRecordingStatus.recording
                                ? tr('Yozişini töxtatiş', 'Остановить его запись', 'Stop their recording')
                                : tr(
                                    'Yoziş ruxsatini bekor qiliş',
                                    'Отозвать разрешение на запись',
                                    'Withdraw recording permission',
                                  ),
                          ),
                        ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(tr('Uçraşuvdan çiqariş', 'Удалить из встречи', 'Remove from the meeting')),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _settings() {
    final session = widget.session;
    final state = session.meetingState;
    final languages = widget.languages;
    final mode = (state.data['drawing_policy'] as Map?)?['mode'] ?? 'presenter';
    final hostControls = session.isHost && session.supportsMeetingTools;
    return ListView(
      children: [
        if (hostControls) ...[
          SwitchListTile(
            title: Text(tr('Xonani qulflaş', 'Заблокировать комнату', 'Lock the room')),
            subtitle: Text(tr('Yangi mehmonlar kira olmaydi', 'Новые гости не смогут войти', 'New guests cannot join')),
            value: state.data['room_locked'] == true,
            onChanged: _busy ? null : (v) => _action({'type': 'room.lock', 'locked': v}),
          ),
          SwitchListTile(
            title: Text(tr('Kutiş xonasi', 'Комната ожидания', 'Waiting room')),
            subtitle: Text(
              tr('Mehmonlarni mezbon qabul qiladi', 'Гостей впускает организатор', 'The host lets guests in'),
            ),
            value: state.data['lobby_enabled'] == true,
            onChanged: _busy ? null : (v) => _action({'type': 'lobby.configure', 'enabled': v}),
          ),
          SwitchListTile(
            title: Text(tr('Ekranni ulaşişni çeklaş', 'Ограничить показ экрана', 'Restrict screen sharing')),
            subtitle: Text(
              tr(
                'Faqat mezbon va taklif qilinganlar taqdimot boşlaydi',
                'Показывать экран могут только организатор и приглашённые',
                'Only the host and invited people can present',
              ),
            ),
            value: state.data['presentation_policy'] == 'host_or_invited',
            onChanged: _busy
                ? null
                : (v) => _action({'type': 'presentation.policy', 'mode': v ? 'host_or_invited' : 'everyone'}),
          ),
          ListTile(title: Text(tr('Kim çiza oladi?', 'Кто может рисовать?', 'Who can draw?'))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonFormField<String>(
              key: ValueKey(mode),
              isExpanded: true,
              initialValue: mode,
              items: [
                DropdownMenuItem(
                  value: 'presenter',
                  child: Text(tr('Faqat taqdimotçi', 'Только докладчик', 'Presenter only')),
                ),
                DropdownMenuItem(value: 'everyone', child: Text(tr('Barça qatnaşçilar', 'Все участники', 'Everyone'))),
                DropdownMenuItem(
                  value: 'selected',
                  child: Text(tr('Tanlangan qatnaşçilar', 'Выбранные участники', 'Selected participants')),
                ),
              ],
              onChanged: _busy ? null : (v) => _action({'type': 'drawing.policy', 'mode': v, 'participant_ids': []}),
            ),
          ),
          if (mode == 'selected')
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                tr(
                  'Çizadiganlarni “Foydalanuvçilar” panelida belgilang.',
                  'Отметьте рисующих на панели «Пользователи».',
                  'Pick who can draw in the People panel.',
                ),
              ),
            ),
        ],
        if (languages != null) ...[
          ListTile(title: Text(tr('Til', 'Язык', 'Language'))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonFormField<String>(
              key: ValueKey(languages.current),
              isExpanded: true,
              initialValue: languages.names.containsKey(languages.current) ? languages.current : null,
              items: [
                for (final MapEntry(:key, :value) in languages.names.entries)
                  DropdownMenuItem(value: key, child: Text(value)),
              ],
              onChanged: (code) {
                if (code != null && code != languages.current) languages.onChanged(code);
              },
            ),
          ),
        ],
        if (!hostControls && languages == null)
          ListTile(
            title: Text(
              tr(
                'Uçraşuv sozlamalarini faqat mezbon özgartiradi.',
                'Настройки встречи меняет только организатор.',
                'Only the host can change the meeting settings.',
              ),
            ),
          ),
      ],
    );
  }

  String get _title => switch (widget.panel) {
    MeetingPanel.users => tr('Foydalanuvçilar', 'Пользователи', 'People'),
    MeetingPanel.materials => tr('Materiallar', 'Материалы', 'Materials'),
    MeetingPanel.settings => tr('Sozlamalar', 'Настройки', 'Settings'),
  };

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: MeetingStrings.languageListenable,
    builder: (context, _, _) => _build(context),
  );
  Widget _build(BuildContext context) => Theme(
    data: meetingTheme(brightness: Brightness.dark),
    child: ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) => DefaultTabController(
        length: 6,
        child: Material(
          color: MeetColors.dark.surface,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 6),
                child: SizedBox(
                  height: 60,
                  child: Row(
                    children: [
                      Expanded(child: Text(_title, style: MeetText(MeetColors.dark).title)),
                      if (widget.panel == MeetingPanel.materials)
                        PopupMenuButton<String>(
                          tooltip: tr('Eksport', 'Экспорт', 'Export'),
                          icon: const Icon(MeetIcons.download, size: 20),
                          onSelected: (value) async {
                            try {
                              if (value == 'json') {
                                await exportMeetingJson(widget.session.meetingState.data);
                              } else {
                                await saveMeetingArtifact(
                                  Uint8List.fromList(
                                    utf8.encode(meetingTasksCsv(widget.session.meetingState.items('tasks'))),
                                  ),
                                  'vazifalar.csv',
                                  'csv',
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(tr('Eksport bajarilmadi.', 'Экспорт не выполнен.', 'Export failed.')),
                                  ),
                                );
                              }
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'json',
                              child: Text(tr('Uçraşuv JSON', 'Встреча JSON', 'Meeting JSON')),
                            ),
                            PopupMenuItem(value: 'csv', child: Text(tr('Vazifalar CSV', 'Задачи CSV', 'Tasks CSV'))),
                          ],
                        ),
                      IconButton(
                        tooltip: tr('Panelni yopiş', 'Закрыть панель', 'Close the panel'),
                        onPressed: widget.onClose,
                        icon: const Icon(MeetIcons.close, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.panel == MeetingPanel.materials) ...[
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(text: tr('Qaydlar', 'Заметки', 'Notes')),
                    Tab(text: tr('Agenda', 'Повестка', 'Agenda')),
                    Tab(text: tr('Vazifalar', 'Задачи', 'Tasks')),
                    Tab(text: tr('Qarorlar', 'Решения', 'Decisions')),
                    Tab(text: tr('Savollar', 'Вопросы', 'Questions')),
                    Tab(text: tr('Sörovlar', 'Опросы', 'Polls')),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _items('notes', 'note.put', tr('Qayd', 'Заметка', 'Note'), MeetIcons.notes),
                      _items('agenda', 'agenda.put', tr('Mavzu', 'Тема', 'Topic'), MeetIcons.agenda, hostOnly: true),
                      _items('tasks', 'task.put', tr('Vazifa', 'Задача', 'Task'), MeetIcons.tasks),
                      _items('decisions', 'decision.put', tr('Qaror', 'Решение', 'Decision'), MeetIcons.decisions),
                      _questions(),
                      _polls(),
                    ],
                  ),
                ),
              ] else
                Expanded(child: widget.panel == MeetingPanel.users ? _users() : _settings()),
              if (_busy) const LinearProgressIndicator(minHeight: 2),
            ],
          ),
        ),
      ),
    ),
  );
}
