import 'meeting_dialog.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'meet_design.dart';
import 'artifact_export.dart';
import 'strings.dart';

/// The fitted video rectangle, excluding letterbox bars.
Rect fittedVideoRect(Size area, Size video) {
  if (video.isEmpty || area.isEmpty) return Offset.zero & area;
  final scale = math.min(area.width / video.width, area.height / video.height);
  final size = Size(video.width * scale, video.height * scale);
  return Rect.fromLTWH((area.width - size.width) / 2, (area.height - size.height) / 2, size.width, size.height);
}

/// Maps a local position to normalized video coordinates; bars return null.
Offset? normalizeCanvasPoint(Offset point, Rect rect) =>
    rect.contains(point) ? Offset((point.dx - rect.left) / rect.width, (point.dy - rect.top) / rect.height) : null;

/// Shared drawing over video or a board; viewing transforms remain local.
class CollaborationCanvas extends StatefulWidget {
  /// Creates a drawing surface over a stage controlled by the caller.
  const CollaborationCanvas({
    super.key,
    required this.state,
    required this.participantId,
    required this.isHost,
    required this.onAction,
    required this.child,
    this.videoSize = const Size(1920, 1080),
    this.captureFrame,
    this.loadImage,
    this.addImage,
    this.pointers,
    this.names = const {},
  });

  /// Server-confirmed objects and drawing policy.
  final RtcMeetingState state;

  /// Local participant identifier used for ownership.
  final String? participantId;

  /// Whether host controls are visible.
  final bool isHost;

  /// Sends a validated action through the session.
  final Future<void> Function(Map<String, dynamic>) onAction;

  /// Video or whiteboard background, hidden while paused.
  final Widget child;

  /// Native image dimensions for letterbox mapping.
  final Size videoSize;

  /// Captures a native frame for image export.
  final Future<Uint8List?> Function()? captureFrame;

  /// Loads an authorized image attachment by its opaque file ID.
  final Future<Uint8List> Function(String)? loadImage;

  /// Selects and uploads an image; returns file metadata or null on cancellation.
  final Future<Map<String, dynamic>?> Function()? addImage;

  /// Incoming short-lived remote pointer positions.
  final Stream<Map<String, dynamic>>? pointers;

  /// Display names indexed by participant identifier.
  final Map<String, String> names;
  @override
  State<CollaborationCanvas> createState() => _CollaborationCanvasState();
}

class _CollaborationCanvasState extends State<CollaborationCanvas> {
  String _tool = 'view';
  Color _color = const Color(0xfff6c945);
  double _width = .004;
  List<Offset> _points = [];

  /// Objects sent to the server but not yet in [CollaborationCanvas.state].
  /// Drawn locally so a finished stroke stays on screen until its echo
  /// arrives instead of vanishing for a round trip.
  final List<Map<String, dynamic>> _pending = [];
  bool _busy = false;
  final _images = <String, ui.Image>{};
  final _loadingImages = <String>{};
  final _failedImages = <String>{};
  final _transform = TransformationController();
  final _pointerTimes = <String, DateTime>{};
  final _pointerData = <String, Map<String, dynamic>>{};
  StreamSubscription<Map<String, dynamic>>? _pointerEvents;
  Timer? _expire;
  DateTime _lastPointer = DateTime.fromMillisecondsSinceEpoch(0);
  final _history = <({String type, String id})>[];
  final _redo = <({String type, String id})>[];
  int _counter = 0;
  bool get _canDraw => widget.state.canDraw(widget.participantId, host: widget.isHost);
  bool get _manager => widget.isHost || widget.state.presenterId == widget.participantId;
  @override
  void initState() {
    super.initState();
    _loadImages();
    _pointerEvents = widget.pointers?.listen((event) {
      if (!mounted || event['presentation_id'] != widget.state.presentationId) return;
      final id = event['participant_id'] as String;
      setState(() {
        _pointerData[id] = event;
        _pointerTimes[id] = DateTime.now();
      });
    });
    _expire = Timer.periodic(const Duration(milliseconds: 300), (_) {
      final expired = _pointerTimes.keys
          .where((id) => DateTime.now().difference(_pointerTimes[id]!).inMilliseconds > 1200)
          .toList();
      if (expired.isNotEmpty && mounted) {
        setState(() {
          for (final id in expired) {
            _pointerData.remove(id);
            _pointerTimes.remove(id);
          }
        });
      }
    });
  }

  @override
  void didUpdateWidget(CollaborationCanvas old) {
    super.didUpdateWidget(old);
    if (old.state.presentationId != widget.state.presentationId || old.state.page != widget.state.page) {
      _points = [];
      _pending.clear();
      _redo.clear();
      _history.clear();
      _pointerData.clear();
      _transform.value = Matrix4.identity();
    }
    if (!_canDraw) _points = [];
    if (_pending.isNotEmpty) {
      final confirmed = {for (final o in widget.state.objects) o['id']};
      _pending.removeWhere((o) => confirmed.contains(o['id']));
    }
    _loadImages();
  }

  @override
  void dispose() {
    _pointerEvents?.cancel();
    _expire?.cancel();
    _transform.dispose();
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }

  void _loadImages() {
    final load = widget.loadImage;
    if (load == null) return;
    final needed = widget.state.visibleObjects.where((o) => o['tool'] == 'image').map((o) => o['file_id']).toSet();
    for (final id in _images.keys.where((id) => !needed.contains(id)).toList()) {
      _images.remove(id)?.dispose();
    }
    for (final object in widget.state.visibleObjects.where((o) => o['tool'] == 'image')) {
      final id = object['file_id'] as String;
      if (_images.containsKey(id) || _loadingImages.contains(id) || _failedImages.contains(id)) continue;
      _loadingImages.add(id);
      unawaited(() async {
        try {
          final bytes = await load(id);
          final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1280, allowUpscaling: false);
          final image = (await codec.getNextFrame()).image;
          codec.dispose();
          if (mounted && widget.state.visibleObjects.any((o) => o['file_id'] == id)) {
            setState(() => _images[id] = image);
          } else {
            image.dispose();
          }
        } catch (_) {
          _failedImages.add(id);
        } finally {
          _loadingImages.remove(id);
        }
      }());
    }
  }

  Future<void> _addImage() async {
    try {
      final metadata = await widget.addImage?.call();
      if (metadata == null || !mounted || !_canDraw) return;
      final object = _object([const Offset(.1, .1), const Offset(.75, .75)]);
      object['tool'] = 'image';
      object['file_id'] = metadata['file_id'];
      await _addObject(object);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Rasmni yuklab bo‘lmadi. PNG/JPEG va 5 MB chegarasini tekshiring.',
                'Не удалось загрузить изображение. Проверьте формат PNG/JPEG и лимит 5 МБ.',
                'Could not upload the image. Check that it is PNG/JPEG and under 5 MB.',
              ),
            ),
          ),
        );
      }
    }
  }

  /// Sends [action]. Exclusive actions are dropped while another one runs;
  /// new objects are not, so quick strokes are never lost.
  Future<bool> _run(Map<String, dynamic> action, {bool exclusive = true}) async {
    if (exclusive && _busy) return false;
    if (exclusive) setState(() => _busy = true);
    try {
      await widget.onAction(action);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Amal bajarilmadi. Ruxsat yoki yangilangan holatni tekshiring.',
                'Действие не выполнено. Проверьте права или обновлённое состояние.',
                'The action failed. Check your permissions or the updated state.',
              ),
            ),
          ),
        );
      }
      return false;
    } finally {
      if (exclusive && mounted) setState(() => _busy = false);
    }
  }

  Map<String, dynamic> _object(List<Offset> points) => {
    'id': '${widget.participantId}-${DateTime.now().microsecondsSinceEpoch}-${_counter++}',
    'tool': _tool,
    'points': [
      for (final p in points) [double.parse(p.dx.toStringAsFixed(4)), double.parse(p.dy.toStringAsFixed(4))],
    ],
    'color': _color.toARGB32(),
    'width': _width,
  };
  void _pointer(Offset point) {
    if (!_canDraw || DateTime.now().difference(_lastPointer).inMilliseconds < 80) return;
    _lastPointer = DateTime.now();
    unawaited(
      widget
          .onAction({
            'type': 'pointer',
            'presentation_id': widget.state.presentationId,
            'point': [point.dx, point.dy],
            'laser': _tool == 'laser',
          })
          .catchError((_) {}),
    );
  }

  void _start(Offset p) {
    if (!_canDraw || _busy) return;
    if (_tool == 'laser') {
      _pointer(p);
      return;
    }
    if (_tool == 'erase') {
      final hits = widget.state.visibleObjects.reversed.where((o) {
        if (o['author_id'] != widget.participantId && !_manager) return false;
        final points = (o['points'] as List)
            .map((v) => Offset((v[0] as num).toDouble(), (v[1] as num).toDouble()))
            .toList();
        for (var i = 0; i < points.length; i++) {
          if ((points[i] - p).distance < .025) return true;
          if (i > 0) {
            final ab = points[i] - points[i - 1];
            final len = ab.distanceSquared;
            final t = len == 0
                ? 0.0
                : (((p - points[i - 1]).dx * ab.dx + (p - points[i - 1]).dy * ab.dy) / len).clamp(0.0, 1.0);
            if ((p - (points[i - 1] + ab * t)).distance < .025) return true;
          }
        }
        return false;
      });
      if (hits.isNotEmpty) {
        _editObject(hits.first, 'object.remove');
      }
      return;
    }
    if (_tool == 'text' || _tool == 'sticky') {
      _addText(p);
      return;
    }
    setState(() => _points = [p]);
  }

  Future<void> _addText(Offset p) async {
    final controller = TextEditingController();
    final text = await showMeetingDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_tool == 'sticky' ? tr('Eslatma', 'Заметка', 'Sticky note') : tr('Matn', 'Текст', 'Text')),
        content: TextField(controller: controller, autofocus: true, maxLength: 1000, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Bekor qilish', 'Отмена', 'Cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(tr('Qo‘shish', 'Добавить', 'Add')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text != null && text.isNotEmpty && mounted && _canDraw) {
      final object = _object([p]);
      object['text'] = text;
      await _addObject(object);
    }
  }

  void _update(Offset p) {
    if (!_canDraw) return;
    if (_tool == 'laser') {
      _pointer(p);
      return;
    }
    if (_points.isEmpty) return;
    _pointer(p);
    setState(() {
      if (['arrow', 'rectangle', 'ellipse'].contains(_tool)) {
        _points = [_points.first, p];
      } else if (_points.length < 1800 && (p - _points.last).distance > .001) {
        _points.add(p);
      }
    });
  }

  void _end() {
    if (_points.isEmpty) return;
    final points = List<Offset>.of(_points);
    setState(() => _points = []);
    if (_canDraw) {
      unawaited(_addObject(_object(points)));
    }
  }

  Future<void> _addObject(Map<String, dynamic> object) async {
    setState(() => _pending.add(object));
    final added = await _run({
      'type': 'object.add',
      'presentation_id': widget.state.presentationId,
      'object': object,
    }, exclusive: false);
    if (!mounted) return;
    if (added) {
      _history.add((type: 'object.remove', id: object['id'] as String));
      _redo.clear();
    } else {
      setState(() => _pending.remove(object));
    }
  }

  Future<void> _editObject(Map<String, dynamic> object, String type) async {
    if (await _run({'type': type, 'id': object['id'], 'expected_revision': object['revision']})) {
      _history.add((type: type == 'object.remove' ? 'object.restore' : 'object.remove', id: object['id'] as String));
      _redo.clear();
    }
  }

  Future<void> _undo() async {
    if (_history.isEmpty) {
      final own = widget.state.visibleObjects.where((o) => o['author_id'] == widget.participantId).toList();
      if (own.isEmpty) return;
      _history.add((type: 'object.remove', id: own.last['id'] as String));
    }
    await _moveHistory(_history, _redo);
  }

  Future<void> _redoLast() => _moveHistory(_redo, _history);

  Future<void> _moveHistory(List<({String type, String id})> from, List<({String type, String id})> to) async {
    if (from.isEmpty) return;
    final entry = from.last;
    final objects = widget.state.objects.where(
      (o) => o['id'] == entry.id && o['presentation_id'] == widget.state.presentationId,
    );
    if (objects.isEmpty) return;
    if (await _run({'type': entry.type, 'id': entry.id, 'expected_revision': objects.first['revision']})) {
      from.removeLast();
      to.add((type: entry.type == 'object.remove' ? 'object.restore' : 'object.remove', id: entry.id));
    }
  }

  Future<void> _save() async {
    try {
      final bytes = widget.state.isBoard ? null : await widget.captureFrame?.call();
      if (!widget.state.isBoard && bytes == null) throw StateError('no frame');
      ui.Image? image;
      if (bytes != null) {
        final codec = await ui.instantiateImageCodec(bytes);
        image = (await codec.getNextFrame()).image;
        codec.dispose();
      }
      final size = image == null ? const Size(1920, 1080) : Size(image.width.toDouble(), image.height.toDouble());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(widget.state.isBoard ? const Color(0xfff9faf7) : Colors.black, BlendMode.src);
      if (image != null) canvas.drawImage(image, Offset.zero, Paint());
      if (widget.state.visibleObjects.any((o) => o['tool'] == 'image' && !_images.containsKey(o['file_id']))) {
        throw StateError('image is not loaded');
      }
      _AnnotationPainter(widget.state.visibleObjects, const [], null, const {}, const {}, _images).paint(canvas, size);
      final picture = recorder.endRecording();
      final output = await picture.toImage(size.width.toInt(), size.height.toInt());
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      output.dispose();
      picture.dispose();
      image?.dispose();
      if (data != null) await saveMeetingArtifact(data.buffer.asUint8List(), 'taqdimot.png', 'png');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Tasvirni saqlab bo‘lmadi.', 'Не удалось сохранить изображение.', 'Could not save the image.'),
            ),
          ),
        );
      }
    }
  }

  Widget _button(String tooltip, IconData icon, VoidCallback? action, {bool selected = false}) => IconButton(
    tooltip: tooltip,
    onPressed: action,
    isSelected: selected,
    style: selected
        ? IconButton.styleFrom(
            backgroundColor: MeetColors.of(context).accent,
            foregroundColor: MeetColors.of(context).onAccent,
          )
        : null,
    icon: Icon(icon, size: 20),
  );
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final draft = _points.isEmpty ? null : _object(_points);
    return Column(
      children: [
        if (state.presentation != null)
          Container(
            decoration: BoxDecoration(
              color: MeetColors.of(context).surfaceAlt,
              border: Border(bottom: BorderSide(color: MeetColors.of(context).divider)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              children: [
                _button(
                  tr('Ko‘rish va siljitish', 'Просмотр и перемещение', 'View and pan'),
                  Icons.pan_tool_alt_outlined,
                  () => setState(() => _tool = 'view'),
                  selected: _tool == 'view',
                ),
                for (final t in [
                  ('pen', tr('Qalam', 'Карандаш', 'Pen'), Icons.edit_outlined),
                  ('highlighter', tr('Marker', 'Маркер', 'Marker'), Icons.border_color),
                  ('arrow', tr('Strelka', 'Стрелка', 'Arrow'), Icons.north_east),
                  ('rectangle', tr('To‘rtburchak', 'Прямоугольник', 'Rectangle'), Icons.crop_square),
                  ('ellipse', tr('Aylana', 'Круг', 'Circle'), Icons.circle_outlined),
                  ('text', tr('Matn', 'Текст', 'Text'), Icons.title),
                  ('sticky', tr('Eslatma', 'Заметка', 'Sticky note'), Icons.sticky_note_2_outlined),
                  ('erase', tr('O‘chirg‘ich', 'Ластик', 'Eraser'), Icons.auto_fix_normal),
                  ('laser', tr('Lazer', 'Лазер', 'Laser'), Icons.ads_click),
                ])
                  _button(
                    t.$2,
                    t.$3,
                    _canDraw && !_busy ? () => setState(() => _tool = t.$1) : null,
                    selected: _tool == t.$1,
                  ),
                PopupMenuButton<Color>(
                  tooltip: tr('Rang', 'Цвет', 'Color'),
                  initialValue: _color,
                  onSelected: (c) => setState(() => _color = c),
                  icon: Icon(Icons.palette_outlined, color: _color),
                  itemBuilder: (_) => [
                    for (final c in [
                      const Color(0xfff6c945),
                      Colors.redAccent,
                      Colors.lightBlueAccent,
                      Colors.green,
                      Colors.black,
                      Colors.white,
                    ])
                      PopupMenuItem(
                        value: c,
                        child: Container(width: 60, height: 22, color: c),
                      ),
                  ],
                ),
                PopupMenuButton<double>(
                  tooltip: tr('Qalinlik', 'Толщина', 'Thickness'),
                  onSelected: (v) => setState(() => _width = v),
                  icon: const Icon(Icons.line_weight),
                  itemBuilder: (_) => [
                    for (final v in [.002, .004, .008, .015])
                      PopupMenuItem(value: v, child: Text('${(v * 1000).round()}')),
                  ],
                ),
                _button(tr('Orqaga qaytarish', 'Отменить', 'Undo'), Icons.undo, _canDraw && !_busy ? _undo : null),
                _button(
                  tr('Qayta bajarish', 'Повторить', 'Redo'),
                  Icons.redo,
                  _canDraw && !_busy && _redo.isNotEmpty ? _redoLast : null,
                ),
                _button(
                  tr('Barcha belgilarni tozalash', 'Очистить все пометки', 'Clear all marks'),
                  Icons.delete_sweep_outlined,
                  _manager && !_busy
                      ? () => _run({'type': 'object.clear', 'presentation_id': state.presentationId})
                      : null,
                ),
                if (!kIsWeb &&
                    (defaultTargetPlatform == TargetPlatform.macOS ||
                        defaultTargetPlatform == TargetPlatform.windows ||
                        defaultTargetPlatform == TargetPlatform.linux))
                  _button(
                    tr('PNG saqlash', 'Сохранить PNG', 'Save PNG'),
                    Icons.download_outlined,
                    state.paused ? null : _save,
                  ),
                if (widget.addImage != null)
                  _button(
                    tr('Rasm qo‘shish', 'Добавить изображение', 'Add image'),
                    Icons.add_photo_alternate_outlined,
                    _canDraw && !_busy ? _addImage : null,
                  ),
                _button(
                  tr('Masshtabni tiklash', 'Сбросить масштаб', 'Reset zoom'),
                  Icons.fit_screen,
                  () => _transform.value = Matrix4.identity(),
                ),
                if (_manager)
                  _button(
                    state.paused
                        ? tr('Davom etish', 'Продолжить', 'Resume')
                        : tr('Vaqtincha yashirish', 'Временно скрыть', 'Hide for now'),
                    state.paused ? Icons.play_arrow : Icons.pause,
                    () => _run({'type': 'presentation.pause', 'paused': !state.paused}),
                  ),
                if (state.isBoard && _manager) ...[
                  _button(
                    tr('Oldingi sahifa', 'Предыдущая страница', 'Previous page'),
                    Icons.chevron_left,
                    state.page > 0 ? () => _run({'type': 'board.page', 'page': state.page - 1}) : null,
                  ),
                  Text('${state.page + 1}', style: MeetText.of(context).label),
                  _button(
                    tr('Keyingi sahifa', 'Следующая страница', 'Next page'),
                    Icons.chevron_right,
                    state.page < 99 ? () => _run({'type': 'board.page', 'page': state.page + 1}) : null,
                  ),
                ],
              ],
            ),
          ),
        Expanded(
          child: state.paused
              ? ColoredBox(
                  color: MeetColors.of(context).background,
                  child: Center(
                    child: Text(
                      tr('Taqdimot vaqtincha to‘xtatildi', 'Презентация приостановлена', 'The presentation is paused'),
                      style: MeetText.of(context).secondary,
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, c) {
                    final rect = fittedVideoRect(c.biggest, widget.videoSize);
                    return ClipRect(
                      child: InteractiveViewer(
                        transformationController: _transform,
                        minScale: 1,
                        maxScale: 5,
                        panEnabled: _tool == 'view',
                        scaleEnabled: _tool == 'view',
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            widget.child,
                            Positioned.fromRect(
                              rect: rect,
                              child: GestureDetector(
                                behavior: _tool == 'view' ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
                                onPanStart: _tool == 'view'
                                    ? null
                                    : (d) => _start(
                                        Offset(
                                          (d.localPosition.dx / rect.width).clamp(0, 1),
                                          (d.localPosition.dy / rect.height).clamp(0, 1),
                                        ),
                                      ),
                                onPanUpdate: _tool == 'view'
                                    ? null
                                    : (d) => _update(
                                        Offset(
                                          (d.localPosition.dx / rect.width).clamp(0, 1),
                                          (d.localPosition.dy / rect.height).clamp(0, 1),
                                        ),
                                      ),
                                onPanEnd: _tool == 'view' ? null : (_) => _end(),
                                onPanCancel: () => setState(() => _points = []),
                                onTapUp: _tool == 'view'
                                    ? null
                                    : (d) {
                                        _start(
                                          Offset(
                                            (d.localPosition.dx / rect.width).clamp(0, 1),
                                            (d.localPosition.dy / rect.height).clamp(0, 1),
                                          ),
                                        );
                                        _end();
                                      },
                                child: CustomPaint(
                                  painter: _AnnotationPainter(
                                    [...state.visibleObjects, ..._pending],
                                    _points,
                                    draft,
                                    _pointerData,
                                    widget.names,
                                    _images,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _AnnotationPainter extends CustomPainter {
  _AnnotationPainter(this.objects, this.points, this.draft, this.pointers, this.names, this.images);
  final List<Map<String, dynamic>> objects;
  final List<Offset> points;
  final Map<String, dynamic>? draft;
  final Map<String, Map<String, dynamic>> pointers;

  /// Display names indexed by participant identifier.
  final Map<String, String> names;
  final Map<String, ui.Image> images;
  @override
  void paint(Canvas canvas, Size size) {
    for (final o in [...objects, ?draft]) {
      final ps = (o['points'] as List)
          .map((v) => Offset((v[0] as num).toDouble() * size.width, (v[1] as num).toDouble() * size.height))
          .toList();
      if (ps.isEmpty) continue;
      final color = Color((o['color'] as num).toInt());
      final width = (o['width'] as num).toDouble() * size.width;
      final paint = Paint()
        ..color = o['tool'] == 'highlighter' ? color.withValues(alpha: .35) : color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final rect = Rect.fromPoints(ps.first, ps.last);
      switch (o['tool']) {
        case 'image':
          final image = images[o['file_id']];
          if (image != null) {
            final fit = applyBoxFit(BoxFit.contain, Size(image.width.toDouble(), image.height.toDouble()), rect.size);
            final target = Alignment.center.inscribe(fit.destination, rect);
            canvas.drawImageRect(
              image,
              Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
              target,
              Paint(),
            );
          } else {
            canvas.drawRect(rect, Paint()..color = const Color(0xffc4cbd0));
          }
        case 'rectangle':
          canvas.drawRect(rect, paint);
        case 'ellipse':
          canvas.drawOval(rect, paint);
        case 'arrow':
          canvas.drawLine(ps.first, ps.last, paint);
          final angle = math.atan2(ps.last.dy - ps.first.dy, ps.last.dx - ps.first.dx);
          final length = math.max(12.0, width * 4);
          for (final a in [angle - .5, angle + .5]) {
            canvas.drawLine(ps.last, ps.last - Offset(math.cos(a) * length, math.sin(a) * length), paint);
          }
        case 'text':
        case 'sticky':
          final tp = TextPainter(
            text: TextSpan(
              text: o['text'] as String? ?? '',
              style: TextStyle(
                color: o['tool'] == 'sticky' ? Colors.black87 : color,
                fontSize: math.max(14, size.width * .018),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: math.max(1, size.width - ps.first.dx));
          if (o['tool'] == 'sticky') {
            canvas.drawRect(
              Rect.fromLTWH(ps.first.dx - 5, ps.first.dy - 5, tp.width + 10, tp.height + 10),
              Paint()..color = color,
            );
          }
          tp.paint(canvas, ps.first);
        default:
          if (ps.length == 1) {
            canvas.drawCircle(ps.first, width / 2, Paint()..color = paint.color);
          } else {
            final path = Path()..moveTo(ps.first.dx, ps.first.dy);
            for (final p in ps.skip(1)) {
              path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path, paint);
          }
      }
    }
    for (final e in pointers.entries) {
      final xy = e.value['point'] as List;
      final p = Offset((xy[0] as num).toDouble() * size.width, (xy[1] as num).toDouble() * size.height);
      canvas.drawCircle(p, e.value['laser'] == true ? 6 : 4, Paint()..color = Colors.redAccent);
      final label = TextPainter(
        text: TextSpan(
          text: names[e.key] ?? tr('Ishtirokchi', 'Участник', 'Participant'),
          style: const TextStyle(color: Colors.white, fontSize: 12, backgroundColor: Color(0xff27333d)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, p + const Offset(9, 3));
    }
  }

  @override
  bool shouldRepaint(covariant _AnnotationPainter old) => true;
}
