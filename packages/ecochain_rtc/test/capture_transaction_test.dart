import 'dart:async';
import 'package:ecochain_rtc/src/internal/capture_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){
  test('commit failure rolls sender back and releases new capture',()async{
    final calls=<String>[];
    await expectLater(replaceCapture<String>(capture:()async=>'new',isCurrent:()=>true,attach:(v)async{calls.add('attach $v');},commit:()async{throw StateError('rejected');},rollback:()async{calls.add('rollback');},release:(v)async{calls.add('release $v');}),throwsStateError);
    expect(calls,['attach new','rollback','release new']);
  });
  test('leave while capture opens never attaches and releases stale resource',()async{
    final captured=Completer<String>(); var alive=true;final calls=<String>[];
    final result=replaceCapture<String>(capture:()=>captured.future,isCurrent:()=>alive,attach:(v)async{calls.add('attach');},commit:()async{},rollback:()async{calls.add('rollback');},release:(v)async{calls.add('release');});
    alive=false;captured.complete('new');
    expect(await result,isNull);expect(calls,['release']);
  });
  test('successful capture ownership transfers without releasing resource',()async{
    final calls=<String>[];
    final result=await replaceCapture<String>(capture:()async=>'new',isCurrent:()=>true,attach:(v)async{calls.add('attach');},commit:()async{calls.add('commit');},rollback:()async{calls.add('rollback');},release:(v)async{calls.add('release');});
    expect(result,'new');expect(calls,['attach','commit']);
  });
}
