import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'errors.dart';
import 'meeting_state.dart';

/// Instance-scoped encrypted archive and image API, also usable after leaving.
class RtcArchiveClient {
  /// Creates access using the archive token negotiated during an admitted join.
  RtcArchiveClient({
    required Uri signalingUrl,
    required String instanceId,
    required String archiveToken,
    required String liveToken,
    String? manageToken,
  }) : _base = signalingUrl.replace(
         scheme: signalingUrl.scheme == 'wss' ? 'https' : 'http',
         path: '/v1/archives/$instanceId',
         query: null,
         fragment: null,
       ),
       _archiveToken = archiveToken,
       _liveToken = liveToken,
       _manageToken = manageToken;
  final Uri _base;
  final String _archiveToken;
  final String _liveToken;
  final String? _manageToken;

  /// Whether the host can request processing and approve exported tasks.
  bool get canManage => _manageToken != null;

  /// Requests speaker-labelled transcription of a ready recording.
  Future<Map<String, dynamic>> transcribe(String recordingId) => _manage('transcripts', {'recording_id': recordingId});

  /// Generates a draft from a ready transcript or existing meeting notes.
  Future<Map<String, dynamic>> summarize({String? transcriptJobId}) =>
      _manage('summaries', {'transcript_job_id': transcriptJobId});

  /// Applies only the draft reviewed and edited by the host.
  Future<Map<String, dynamic>> confirmSummary({
    required String jobId,
    required int expectedRevision,
    required Map<String, dynamic> draft,
  }) => _manage('summaries/confirm', {
    'confirmed': true,
    'confirmation': {'job_id': jobId, 'expected_revision': expectedRevision, 'draft': draft},
  });

  /// Returns configured, allowed Jira destinations without exposing credentials.
  Future<Map<String, dynamic>> jiraProjects() => _manage('jira/projects', null);

  /// Saves the exact fields the host will review before creating a Jira issue.
  Future<Map<String, dynamic>> previewJira(Map<String, dynamic> fields) => _manage('jira/preview', fields);

  /// Submits a reviewed preview, or only reconciles an uncertain earlier result.
  Future<Map<String, dynamic>> submitJira(String jobId, {required String previewHash}) =>
      _manage('jira/${Uri.encodeComponent(jobId)}/submit', {'confirmed': true, 'preview_hash': previewHash});
  Future<Map<String, dynamic>> _manage(String path, Map<String, dynamic>? body) async {
    if (!canManage) throw const RtcException(RtcErrorCode.forbidden, 'host management scope required');
    final uri = Uri.parse('$_base/$path');
    final headers = {'authorization': 'Bearer $_manageToken', 'content-type': 'application/json'};
    final response =
        await (body == null
                ? http.get(uri, headers: headers)
                : http.post(uri, headers: headers, body: jsonEncode(body)))
            .timeout(const Duration(seconds: 100));
    _check(response);
    return (jsonDecode(response.body) as Map).cast<String, dynamic>();
  }

  /// Retrieves the durable canonical workspace after checking instance membership.
  Future<RtcMeetingState> read() async {
    final response = await http
        .get(_base, headers: {'authorization': 'Bearer $_archiveToken'})
        .timeout(const Duration(seconds: 15));
    _check(response);
    return RtcMeetingState.fromJson((jsonDecode(response.body) as Map).cast<String, dynamic>());
  }

  /// Downloads a previously uploaded PNG/JPEG using archive-only credentials.
  Future<Uint8List> image(String fileId) async {
    final client = http.Client();
    try {
      return await (() async {
        final request = http.Request('GET', Uri.parse('$_base/files/${Uri.encodeComponent(fileId)}'));
        request.headers['authorization'] = 'Bearer $_archiveToken';
        final response = await client.send(request);
        _check(http.Response('', response.statusCode));
        final mime = (response.headers['content-type'] ?? '').split(';').first.trim().toLowerCase();
        if (!['image/png', 'image/jpeg'].contains(mime)) {
          throw const RtcException(RtcErrorCode.forbidden, 'archive object is not an image');
        }
        const limit = 5 * 1024 * 1024;
        if ((response.contentLength ?? 0) > limit) {
          throw const RtcException(RtcErrorCode.limitExceeded, 'image exceeds 5 MiB');
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          if (bytes.length + chunk.length > limit) {
            throw const RtcException(RtcErrorCode.limitExceeded, 'image exceeds 5 MiB');
          }
          bytes.add(chunk);
        }
        return bytes.takeBytes();
      })().timeout(const Duration(seconds: 20));
    } finally {
      client.close();
    }
  }

  /// Uploads an image while the caller is still an authorized live drawer.
  Future<Map<String, dynamic>> uploadImage(Uint8List bytes) async {
    if (bytes.length > 5 * 1024 * 1024) throw const RtcException(RtcErrorCode.limitExceeded, 'image exceeds 5 MiB');
    final response = await http
        .post(
          Uri.parse('$_base/images'),
          headers: {'authorization': 'Bearer $_liveToken', 'content-type': 'application/octet-stream'},
          body: bytes,
        )
        .timeout(const Duration(seconds: 20));
    _check(response);
    return (jsonDecode(response.body) as Map).cast<String, dynamic>();
  }

  /// Creates a one-use browser handoff; archive credentials never appear in its URL.
  ///
  /// With [download], the player saves the composed meeting MP4 as soon as it opens.
  Future<Uri> playbackLink(String recordingId, {bool download = false}) async {
    final response = await http
        .post(
          Uri.parse('$_base/playback-link'),
          headers: {'authorization': 'Bearer $_archiveToken', 'content-type': 'application/json'},
          body: jsonEncode({'recording_id': recordingId}),
        )
        .timeout(const Duration(seconds: 15));
    _check(response);
    final uri = _base.resolve((jsonDecode(response.body) as Map)['url'] as String);
    if (uri.origin != _base.origin) throw const RtcException(RtcErrorCode.forbidden, 'invalid playback origin');
    if (!download) return uri;
    return uri.replace(queryParameters: {...uri.queryParameters, 'download': '1'});
  }

  void _check(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw RtcException(switch (response.statusCode) {
      401 => RtcErrorCode.unauthorized,
      403 => RtcErrorCode.forbidden,
      413 => RtcErrorCode.limitExceeded,
      _ => RtcErrorCode.unavailable,
    }, 'archive request failed (${response.statusCode})');
  }
}
