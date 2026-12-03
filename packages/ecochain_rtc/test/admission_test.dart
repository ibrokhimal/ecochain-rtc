import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'fake_server.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>debugDefaultTargetPlatformOverride=TargetPlatform.macOS);
  tearDown(()=>debugDefaultTargetPlatformOverride=null);
  test('waiting session does not create media and leaving cancels admission wait',()async{
    final server=await FakeServer.start();
    server.onRequest=(request,_)=>FakeServer.ok(request,request['type']=='join'?{'waiting':true,'waiting_id':'LO_1','heartbeat_interval_ms':2000}:{});
    final session=RtcSession();
    final connecting=session.connect(RtcConnectOptions(url:server.url,token:'t',allowInsecureLocalhost:true,microphone:false,camera:false));
    final ended=expectLater(connecting,completes);
    await Future<void>.delayed(const Duration(milliseconds:100));
    expect(session.waitingForAdmission,isTrue);expect(session.localParticipant,isNull);
    expect(server.received.any((m)=>m['type']=='publisher.offer'),isFalse);
    await session.leave();await ended;
    expect(session.waitingForAdmission,isFalse);expect(session.isActive,isFalse);
    session.dispose();await server.close();
  });
  test('admission event completes join without capturing before permission',()async{
    final server=await FakeServer.start();
    server.onRequest=(request,_)=>FakeServer.ok(request,request['type']=='join'?{'waiting':true,'waiting_id':'LO_1'}:{});
    final session=RtcSession();
    final connecting=session.connect(RtcConnectOptions(url:server.url,token:'t',allowInsecureLocalhost:true,microphone:false,camera:false));
    await Future<void>.delayed(const Duration(milliseconds:100));
    expect(session.waitingForAdmission,isTrue);
    server.push('lobby.admitted',{'session_id':'SE_1','resumed':true,'participant':{'participant_id':'PA_1','identity':'me','name':'Me','role':'participant','tracks':[]},'participants':[],'room':{'room_id':'r','max_video_subscriptions':9},'capabilities':['work_tools_v1','captions_v1'],'captions':{'id':'caption','status':'running'},'meeting':{'instance_id':'instance','revision':0}});
    await connecting;
    expect(session.waitingForAdmission,isFalse);expect(session.connectionState,RtcConnectionState.connected);
    expect(session.meetingState.instanceId,'instance');
    expect(session.supportsCaptions,isTrue);
    expect(session.captionsState['status'],'running');
    server.push('captions.segment',{'start_ms':0,'end_ms':1000,'name':'Speaker','text':'Hello'});
    await Future<void>.delayed(const Duration(milliseconds:50));
    expect(session.captionSegments.single['name'],'Speaker');
    expect(()=>session.captionSegments.single['text']='changed',throwsUnsupportedError);
    server.push('captions.changed',{'id':'new-caption','status':'starting'});
    await Future<void>.delayed(const Duration(milliseconds:50));
    expect(session.captionSegments,isEmpty);
    await session.leave();session.dispose();await server.close();
  });

}
