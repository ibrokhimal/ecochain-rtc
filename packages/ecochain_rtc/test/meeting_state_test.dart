import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('workspace is deeply immutable and scopes presentation objects', () {
    final input = <String, dynamic>{
      'instance_id': 'one',
      'revision': 3,
      'presentation': {'id': 'p', 'presenter_id': 'a', 'paused': false, 'page': 0},
      'drawing_policy': {'mode': 'everyone'},
      'objects': [
        {
          'id': 'o',
          'presentation_id': 'p',
          'author_id': 'a',
          'revision': 1,
          'deleted': false,
          'page': 0,
          'points': [
            [0.1, 0.2],
          ],
          'tool': 'pen',
          'color': 0xffff0000,
          'width': 0.004,
        },
      ],
    };
    final state = RtcMeetingState.fromJson(input);
    expect(state.revision, 3);
    expect(state.canDraw('b'), isTrue);
    expect(state.visibleObjects.single['id'], 'o');
    (input['objects'] as List).clear();
    expect(state.visibleObjects, hasLength(1));
    expect(() => state.data['revision'] = 8, throwsUnsupportedError);
    expect(() => (state.visibleObjects.single['points'] as List).clear(), throwsUnsupportedError);
  });
  test('stale snapshot ignored, new instance replaces old revision', () {
    final old = RtcMeetingState.fromJson({'instance_id': 'one', 'revision': 4});
    expect(old.accepts({'instance_id': 'one', 'revision': 3}), isFalse);
    expect(old.accepts({'instance_id': 'one', 'revision': 4}), isFalse);
    expect(old.accepts({'instance_id': 'two', 'revision': 0}), isTrue);
  });
  test('canonical patches merge collections and reject revision gaps', () {
    final old=RtcMeetingState.fromJson({'instance_id':'a','revision':1,'notes':[{'id':'n1','text':'keep'}]});
    final next=old.applyPatch({'instance_id':'a','revision':2,'patch':{'set':{},'collections':{'notes':{'upsert':[{'id':'n2','text':'new'}],'remove_ids':[]}}}});
    expect(next.items('notes').map((v)=>v['text']),['keep','new']);
    expect(old.items('notes'),hasLength(1));
    expect(()=>old.applyPatch({'instance_id':'a','revision':3,'patch':{}}),throwsStateError);
  });

}
