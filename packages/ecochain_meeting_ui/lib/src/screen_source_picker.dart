import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'meet_design.dart';
import 'strings.dart';

/// Cancellation never starts capture. The caller shares only the returned source.
Future<RtcScreenSource?> showScreenSourcePicker(
  BuildContext context, {
  required Future<List<RtcScreenSource>> Function() load,
}) => showDialog<RtcScreenSource>(
  context: context,
  builder: (_) => _SourcePicker(load: load),
);

class _SourcePicker extends StatefulWidget {
  const _SourcePicker({required this.load});
  final Future<List<RtcScreenSource>> Function() load;
  @override
  State<_SourcePicker> createState() => _SourcePickerState();
}

class _SourcePickerState extends State<_SourcePicker> {
  List<RtcScreenSource> _sources = [];
  String? _selected;
  bool _windows = false, _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.load();
      if (mounted) {
        setState(() {
          _sources = result;
          if (!result.any((s) => s.id == _selected)) _selected = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Oynalar ro‘yxatini ochib bo‘lmadi. Ekran yozish ruxsatini tekshiring.',
            'Не удалось получить список окон. Проверьте разрешение на запись экрана.',
            'Could not list the windows. Check the screen recording permission.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sources = _sources.where((s) => s.isWindow == _windows).toList();
    return AlertDialog(
      title: Text(tr('Nimani ulashamiz?', 'Что показать?', 'What do you want to share?')),
      content: SizedBox(
        width: 740,
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text(tr('Monitorlar', 'Мониторы', 'Screens')),
                        icon: Icon(MeetIcons.monitor, size: 16),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(tr('Oynalar', 'Окна', 'Windows')),
                        icon: Icon(MeetIcons.window, size: 16),
                      ),
                    ],
                    selected: {_windows},
                    onSelectionChanged: (v) => setState(() => _windows = v.single),
                  ),
                ),
                IconButton(
                  tooltip: tr('Yangilash', 'Обновить', 'Refresh'),
                  onPressed: _loading ? null : _reload,
                  icon: const Icon(MeetIcons.refresh, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text(_error!))
                  : sources.isEmpty
                  ? Center(
                      child: Text(
                        tr('Ulashish uchun manba topilmadi.', 'Нечего показать.', 'Nothing to share was found.'),
                      ),
                    )
                  : GridView.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 260,
                        childAspectRatio: 1.45,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: sources.length,
                      itemBuilder: (context, i) {
                        final s = sources[i];
                        final selected = _selected == s.id;
                        return Semantics(
                          selected: selected,
                          button: true,
                          label: s.name,
                          child: InkWell(
                            onTap: () => setState(() => _selected = s.id),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: selected ? MeetColors.of(context).accent : MeetColors.of(context).border,
                                  width: selected ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: s.thumbnail == null
                                        ? Icon(
                                            s.isWindow ? MeetIcons.window : MeetIcons.monitor,
                                            size: 36,
                                            color: MeetColors.of(context).textTertiary,
                                          )
                                        : Image.memory(
                                            s.thumbnail!,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                                          ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Bekor qilish', 'Отмена', 'Cancel'))),
        FilledButton(
          onPressed: _loading || _selected == null
              ? null
              : () => Navigator.pop(context, _sources.firstWhere((s) => s.id == _selected)),
          child: Text(tr('Ulashish', 'Показать', 'Share')),
        ),
      ],
    );
  }
}
