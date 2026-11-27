import 'meeting_dialog.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'artifact_export.dart';

/// Shared workspace panels, backed by the same session in both applications.
class MeetingToolsPanel extends StatefulWidget {
  /// Builds an agenda, notes, tasks and participant workspace.
  const MeetingToolsPanel({super.key, required this.session, required this.onClose});

  /// Session owns the data independently of this panel.
  final RtcSession session;

  /// Collapses the sidebar or dismisses the mobile sheet.
  final VoidCallback onClose;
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('O‘zgarish saqlanmadi. Holat yangilangan yoki ruxsat yo‘q.')));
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
                    decoration: const InputDecoration(labelText: 'Matn'),
                  ),
                  if (type == 'task.put') ...[
                    DropdownButtonFormField<String>(
                      initialValue: participants.any((p) => p.identity == assignee) ? assignee : '',
                      decoration: const InputDecoration(labelText: 'Mas’ul'),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('Belgilanmagan')),
                        for (final p in participants) DropdownMenuItem(value: p.identity, child: Text(p.name)),
                      ],
                      onChanged: (v) => assignee = v ?? '',
                    ),
                    TextField(
                      controller: date,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Muddat',
                        suffixIcon: Icon(Icons.calendar_today_outlined),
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
                      decoration: const InputDecoration(labelText: 'Holat'),
                      items: const [
                        DropdownMenuItem(value: 'open', child: Text('Ochiq')),
                        DropdownMenuItem(value: 'in_progress', child: Text('Bajarilmoqda')),
                        DropdownMenuItem(value: 'done', child: Text('Bajarildi')),
                      ],
                      onChanged: (v) => status = v ?? 'open',
                    ),
                  ],
                  if (type == 'agenda.put')
                    TextField(
                      controller: duration,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Vaqt (soniya)'),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Bekor qilish')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Saqlash')),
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
        title: const Text('Yangi so‘rov'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: question,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Savol'),
            ),
            TextField(
              controller: options,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Variantlar — har biri yangi qatorda'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Bekor qilish')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Boshlash')),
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
        title: const Text('Javob'),
        content: TextField(controller: text, maxLines: 4, maxLength: 2000),
        actions: [TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Javob berildi'))],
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
    child: Text(
      text,
      style: const TextStyle(color: Colors.white54),
      textAlign: TextAlign.center,
    ),
  );
  Widget _items(String collection, String type, String title, IconData icon, {bool hostOnly = false}) {
    final state = widget.session.meetingState;
    final items = state.items(collection);
    final canEdit = !hostOnly || widget.session.isHost;
    return Column(
      children: [
        Expanded(
          child: items.isEmpty
              ? _empty('Hozircha ${title.toLowerCase()} yo‘q.')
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
                            'done' => 'Bajarildi',
                            'in_progress' => 'Bajarilmoqda',
                            _ => 'Ochiq',
                          }}';
                    }
                    if (collection == 'agenda') {
                      subtitle = '${item['duration_secs']} soniya';
                      if (active) {
                        final start = ((state.data['active_agenda'] as Map)['started_at'] as num).toInt();
                        final remaining =
                            (item['duration_secs'] as num).toInt() -
                            (DateTime.now().millisecondsSinceEpoch ~/ 1000 - start);
                        subtitle = remaining < 0
                            ? 'Vaqt tugadi'
                            : "Qoldi: ${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}";
                      }
                    }
                    return ListTile(
                      leading: Icon(
                        active ? Icons.play_circle_outline : icon,
                        color: active ? Colors.tealAccent : Colors.white54,
                      ),
                      title: Text(item['text'] as String),
                      subtitle: subtitle.isEmpty ? null : Text(subtitle),
                      onTap: canEdit ? () => _edit(type, title, item: item) : null,
                      trailing: collection == 'agenda' && widget.session.isHost
                          ? IconButton(
                              tooltip: 'Mavzuni boshlash',
                              onPressed: _busy ? null : () => _action({'type': 'agenda.start', 'id': item['id']}),
                              icon: const Icon(Icons.play_arrow),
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
              icon: const Icon(Icons.add),
              label: Text('$title qo‘shish'),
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
              ? _empty('Savollarni shu yerga yozing.')
              : ListView(
                  children: [
                    for (final q in items)
                      ListTile(
                        title: Text(q['text'] as String),
                        subtitle: q['answered'] == true ? Text(q['answer'] as String) : null,
                        leading: IconButton(
                          tooltip: 'Ovoz berish',
                          onPressed: _busy ? null : () => _action({'type': 'question.vote', 'id': q['id']}),
                          icon: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.thumb_up_outlined, size: 18),
                              Text('${(q['votes'] as List).length}'),
                            ],
                          ),
                        ),
                        trailing: widget.session.isHost && q['answered'] != true
                            ? IconButton(
                                tooltip: 'Javob berish',
                                icon: const Icon(Icons.reply),
                                onPressed: () => _answer(q),
                              )
                            : q['answered'] == true
                            ? const Icon(Icons.check_circle_outline, color: Colors.tealAccent)
                            : null,
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _busy ? null : () => _edit('question.add', 'Savol'),
            icon: const Icon(Icons.add),
            label: const Text('Savol berish'),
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
              ? _empty('Ovoz berish so‘rovlari shu yerda ko‘rinadi.')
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
                              '${(p['votes'] as Map).length} ovoz · ${p['closed'] == true ? 'Yakunlangan' : 'Ochiq'}',
                              style: const TextStyle(color: Colors.white54),
                            ),
                            if (widget.session.isHost && p['closed'] != true)
                              TextButton(
                                onPressed: () => _action({'type': 'poll.close', 'id': p['id']}),
                                child: const Text('So‘rovni yakunlash'),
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
              icon: const Icon(Icons.add),
              label: const Text('So‘rov yaratish'),
            ),
          ),
      ],
    );
  }

  Widget _people() {
    final session = widget.session;
    final state = session.meetingState;
    final mode = (state.data['drawing_policy'] as Map?)?['mode'] ?? 'presenter';
    return ListView(
      children: [
        if (session.isHost) ...[
          SwitchListTile(
            title: const Text('Xonani qulflash'),
            subtitle: const Text('Yangi mehmonlar kira olmaydi'),
            value: state.data['room_locked'] == true,
            onChanged: _busy ? null : (v) => _action({'type': 'room.lock', 'locked': v}),
          ),
          SwitchListTile(
            title: const Text('Kutish xonasi'),
            subtitle: const Text('Mehmonlarni mezbon qabul qiladi'),
            value: state.data['lobby_enabled'] == true,
            onChanged: _busy ? null : (v) => _action({'type': 'lobby.configure', 'enabled': v}),
          ),
          SwitchListTile(
            title: const Text('Ekranni ulashishni cheklash'),
            subtitle: const Text('Faqat mezbon va taklif qilinganlar taqdimot boshlaydi'),
            value: state.data['presentation_policy'] == 'host_or_invited',
            onChanged: _busy
                ? null
                : (v) => _action({'type': 'presentation.policy', 'mode': v ? 'host_or_invited' : 'everyone'}),
          ),
          for (final guest in session.waitingParticipants)
            ListTile(
              leading: const Icon(Icons.hourglass_top),
              title: Text(guest['name'] as String),
              subtitle: const Text('Ruxsat kutilmoqda'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Qabul qilish',
                    onPressed: _busy ? null : () => _action({'type': 'lobby.admit', 'id': guest['id']}),
                    icon: const Icon(Icons.check, color: Colors.tealAccent),
                  ),
                  IconButton(
                    tooltip: 'Rad etish',
                    onPressed: _busy ? null : () => _action({'type': 'lobby.reject', 'id': guest['id']}),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: _busy ? null : () => _action({'type': 'participant.mute', 'participant_id': 'all'}),
            icon: const Icon(Icons.mic_off_outlined),
            label: const Text('Barchani ovozsiz qilish'),
          ),
        ],
        if (session.isHost) ...[
          const ListTile(title: Text('Kim chiza oladi?')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonFormField<String>(
              key: ValueKey(mode),
              initialValue: mode,
              items: const [
                DropdownMenuItem(value: 'presenter', child: Text('Faqat taqdimotchi')),
                DropdownMenuItem(value: 'everyone', child: Text('Barcha qatnashchilar')),
                DropdownMenuItem(value: 'selected', child: Text('Tanlangan qatnashchilar')),
              ],
              onChanged: _busy ? null : (v) => _action({'type': 'drawing.policy', 'mode': v, 'participant_ids': []}),
            ),
          ),
        ],
        for (final p in session.participants)
          ListTile(
            title: Text('${p.name}${p.isLocal ? ' (siz)' : ''}'),
            subtitle: Text(
              '${p.role == RtcRole.host ? 'Mezbon' : 'Ishtirokchi'}${(state.data['feedback'] as Map?)?[p.id] == 'understood'
                  ? ' · Tushundim'
                  : (state.data['feedback'] as Map?)?[p.id] == 'confused'
                  ? ' · Tushunmadim'
                  : ''}',
            ),
            leading: Icon(
              state.items('hands').any((v) => v['participant_id'] == p.id) ? Icons.front_hand : Icons.person_outline,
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
                    tooltip: 'Qatnashchini boshqarish',
                    onSelected: (v) async {
                      try {
                        if (v == 'remove') await session.removeParticipant(p.id);
                        if (v == 'mute') await _action({'type': 'participant.mute', 'participant_id': p.id});
                        if (v == 'present') await _action({'type': 'presentation.offer', 'participant_id': p.id});
                        if (v == 'hand') await _action({'type': 'hand.set', 'participant_id': p.id, 'raised': false});
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(const SnackBar(content: Text('Amal bajarilmadi.')));
                        }
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'mute', child: Text('Ovozsiz qilish')),
                      PopupMenuItem(value: 'present', child: Text('Taqdimotni topshirish')),
                      PopupMenuItem(value: 'hand', child: Text('Qo‘lini tushirish')),
                      PopupMenuItem(value: 'remove', child: Text('Uchrashuvdan chiqarish')),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData.dark(useMaterial3: true).copyWith(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff169c89), brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xff182127),
    ),
    child: ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) => DefaultTabController(
        length: 7,
        child: Material(
          color: const Color(0xff182127),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Uchrashuv vositalari', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Eksport',
                      icon: const Icon(Icons.download_outlined),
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
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(const SnackBar(content: Text('Eksport bajarilmadi.')));
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'json', child: Text('Uchrashuv JSON')),
                        PopupMenuItem(value: 'csv', child: Text('Vazifalar CSV')),
                      ],
                    ),
                    IconButton(tooltip: 'Panelni yopish', onPressed: widget.onClose, icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: 'Qaydlar'),
                  Tab(text: 'Agenda'),
                  Tab(text: 'Vazifalar'),
                  Tab(text: 'Qarorlar'),
                  Tab(text: 'Savollar'),
                  Tab(text: 'So‘rovlar'),
                  Tab(text: 'Odamlar'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _items('notes', 'note.put', 'Qayd', Icons.notes),
                    _items('agenda', 'agenda.put', 'Mavzu', Icons.list_alt, hostOnly: true),
                    _items('tasks', 'task.put', 'Vazifa', Icons.task_alt),
                    _items('decisions', 'decision.put', 'Qaror', Icons.gavel_outlined),
                    _questions(),
                    _polls(),
                    _people(),
                  ],
                ),
              ),
              if (_busy) const LinearProgressIndicator(minHeight: 2),
            ],
          ),
        ),
      ),
    ),
  );
}
