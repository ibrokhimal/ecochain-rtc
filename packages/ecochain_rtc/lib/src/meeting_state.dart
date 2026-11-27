/// Immutable authoritative workspace, retained independently of the meeting UI.
class RtcMeetingState {
  RtcMeetingState._(this.data);

  /// Copies and recursively freezes a server snapshot.
  factory RtcMeetingState.fromJson(Map<String, dynamic> json) =>
      RtcMeetingState._(_freeze(json) as Map<String, dynamic>);

  /// Empty state for servers without workplace capabilities.
  static final empty = RtcMeetingState.fromJson(const {});

  /// Deeply immutable protocol representation, also usable for exports.
  final Map<String, dynamic> data;
  /// Stable identifier of this meeting occurrence, independent of room name.
  String? get instanceId => data['instance_id'] as String?;
  /// Monotonic server workspace revision.
  int get revision => (data['revision'] as num?)?.toInt() ?? 0;
  /// Current screen or whiteboard presentation, if any.
  Map<String, dynamic>? get presentation => data['presentation'] as Map<String, dynamic>?;
  /// Identifier rotated when the source changes.
  String? get presentationId => presentation?['id'] as String?;
  /// Server-assigned participant who controls the presentation.
  String? get presenterId => presentation?['presenter_id'] as String?;
  /// Whether presentation content is hidden.
  bool get paused => presentation?['paused'] == true;
  /// Whether the shared stage is a whiteboard.
  bool get isBoard => presentation?['kind'] == 'board';
  /// Zero-based whiteboard page.
  int get page => (presentation?['page'] as num?)?.toInt() ?? 0;

  /// Reads an immutable workspace collection.
  List<Map<String, dynamic>> items(String key) =>
      List.unmodifiable((data[key] as List? ?? const []).cast<Map<String, dynamic>>());
  /// Drawing objects, including tombstones used by undo/redo.
  List<Map<String, dynamic>> get objects => items('objects');
  /// Live objects on the current presentation page.
  List<Map<String, dynamic>> get visibleObjects => List.unmodifiable(
    objects.where((o) => o['presentation_id'] == presentationId && o['page'] == page && o['deleted'] != true),
  );

  /// Equal or older revisions cannot replace current state after an async reply.
  bool accepts(Map<String, dynamic> next) =>
      instanceId != next['instance_id'] || ((next['revision'] as num?)?.toInt() ?? 0) > revision;

  /// Applies the next canonical delta; a gap requires a fresh server snapshot.
  RtcMeetingState applyPatch(Map<String,dynamic> change) {
    if(change['instance_id']!=instanceId || change['revision']!=revision+1) throw StateError('workspace revision gap');
    final patch=change['patch'] as Map;
    final next=Map<String,dynamic>.from(data);
    next.addAll((patch['set'] as Map? ?? const {}).cast<String,dynamic>());
    for(final entry in (patch['collections'] as Map? ?? const {}).entries) {
      final key=entry.key as String;final delta=entry.value as Map;
      final idKey=key=='hands'?'participant_id':'id';
      final removed=(delta['remove_ids'] as List? ?? const []).toSet();
      final upsert=(delta['upsert'] as List? ?? const []).cast<Map>();
      final updates={for(final item in upsert) item[idKey]:item};
      final list=<dynamic>[];
      for(final old in items(key)) {
        if(removed.contains(old[idKey]))continue;
        final update=updates.remove(old[idKey]);
        list.add(update==null?old:<String,dynamic>{...old,...update.cast<String,dynamic>()});
      }
      list.addAll(updates.values);
      next[key]=list;
    }
    next['revision']=change['revision'];
    return RtcMeetingState.fromJson(next);
  }

  /// Computes UI availability; the server independently authorizes every action.
  bool canDraw(String? participantId, {bool host = false}) {
    if (participantId == null || presentation == null || paused) return false;
    final policy = data['drawing_policy'] as Map? ?? const {};
    return host ||
        presenterId == participantId ||
        policy['mode'] == 'everyone' ||
        (policy['mode'] == 'selected' && (policy['participant_ids'] as List? ?? const []).contains(participantId));
  }

  static dynamic _freeze(dynamic value) {
    if (value is Map) return Map<String, dynamic>.unmodifiable(value.map((k, v) => MapEntry(k as String, _freeze(v))));
    if (value is List) return List<dynamic>.unmodifiable(value.map(_freeze));
    return value;
  }
}
