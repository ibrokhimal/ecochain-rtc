import 'dart:convert';
import 'dart:io';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('image loading rejects recording media and oversized image bodies', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response.headers.contentType = request.uri.path.endsWith('video')
          ? ContentType('video', 'mp4')
          : ContentType('image', 'png');
      request.response.add(List.filled(request.uri.path.endsWith('video') ? 10 : 6 * 1024 * 1024, 0));
      await request.response.close();
    });
    final client = RtcArchiveClient(
      signalingUrl: Uri.parse('ws://127.0.0.1:${server.port}'),
      instanceId: 'instance',
      archiveToken: 'read',
      liveToken: 'live',
    );
    try {
      await expectLater(client.image('video'), throwsA(isA<RtcException>()));
      await expectLater(client.image('large'), throwsA(isA<RtcException>()));
    } finally {
      await server.close(force: true);
    }
  });
  test('archive reads and reviewed management requests use separate credentials', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final requests = <Map<String, dynamic>>[];
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      requests.add({
        'path': request.uri.path,
        'token': request.headers.value('authorization'),
        'body': body.isEmpty ? null : jsonDecode(body),
      });
      request.response.headers.contentType = ContentType.json;
      request.response.write(request.method == 'GET' && request.uri.path.endsWith('/instance') ? '{}' : '{"id":"job"}');
      await request.response.close();
    });
    final client = RtcArchiveClient(
      signalingUrl: Uri.parse('ws://127.0.0.1:${server.port}/ws'),
      instanceId: 'instance',
      archiveToken: 'read',
      liveToken: 'live',
      manageToken: 'manage',
    );
    expect(client.canManage, isTrue);
    await client.read();
    await client.summarize(transcriptJobId: 'transcript');
    await client.confirmSummary(
      jobId: 'summary',
      expectedRevision: 5,
      draft: {'summary': 'Reviewed', 'decisions': [], 'tasks': []},
    );
    await client.submitJira('jira', previewHash: 'reviewed-hash');
    expect(requests[0]['token'], 'Bearer read');
    expect(requests.skip(1).every((r) => r['token'] == 'Bearer manage'), isTrue);
    expect(requests[2]['body'], {
      'confirmed': true,
      'confirmation': {
        'job_id': 'summary',
        'expected_revision': 5,
        'draft': {'summary': 'Reviewed', 'decisions': [], 'tasks': []},
      },
    });
    expect(requests[3]['body'], {'confirmed': true, 'preview_hash': 'reviewed-hash'});
    final reader = RtcArchiveClient(
      signalingUrl: Uri.parse('ws://127.0.0.1:${server.port}'),
      instanceId: 'instance',
      archiveToken: 'read',
      liveToken: 'live',
    );
    expect(reader.canManage, isFalse);
    await expectLater(reader.summarize(), throwsA(isA<RtcException>()));
    expect(requests.length, 4);
    await server.close(force: true);
  });
  test('download playback link keeps the handoff fragment and asks for the composed MP4', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      request.response.write('{"url":"/v1/archives/instance/player?recording=rec#handoff=nonce"}');
      await request.response.close();
    });
    final client = RtcArchiveClient(
      signalingUrl: Uri.parse('ws://127.0.0.1:${server.port}'),
      instanceId: 'instance',
      archiveToken: 'read',
      liveToken: 'live',
    );
    try {
      final play = await client.playbackLink('rec');
      expect(play.queryParameters, {'recording': 'rec'});
      final download = await client.playbackLink('rec', download: true);
      expect(download.path, '/v1/archives/instance/player');
      expect(download.queryParameters, {'recording': 'rec', 'download': '1'});
      expect(download.fragment, 'handoff=nonce');
    } finally {
      await server.close(force: true);
    }
  });
}
