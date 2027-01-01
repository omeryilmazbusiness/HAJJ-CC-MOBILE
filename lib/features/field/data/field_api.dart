import 'dart:typed_data';

import '../../auth/data/auth_api_client.dart';
import '../models/field_models.dart';

typedef Json = Map<String, dynamic>;

/// The routes of HAJJ-CC-BE that the field screens use, as they answer.
class FieldApi {
  const FieldApi(this._client);

  final AuthApiClient _client;

  static const _v1 = '/api/v1';
  static const _pageSize = 200;

  Future<Json> _one(String method, String path, [Json? body]) async =>
      await _client.send(method, '$_v1$path', body: body) ?? const {};

  static List<Json> _items(Json page, [String key = 'items']) =>
      (page[key] as List<dynamic>? ?? const []).cast<Json>();

  Future<List<Json>> _all(String path, [Map<String, String>? query]) async {
    final out = <Json>[];
    String? after;
    do {
      final q = Uri(
        queryParameters: {...?query, 'limit': '$_pageSize', 'after': ?after},
      ).query;
      final page = await _one('GET', '$path?$q');
      out.addAll(_items(page));
      after = page['next_cursor'] as String?;
    } while (after != null);
    return out;
  }

  static Map<String, String>? _since(DateTime? t) =>
      t == null ? null : {'changed_since': t.toUtc().toIso8601String()};

  // Reading ----------------------------------------------------------------

  Future<Json> me() => _one('GET', '/me');
  Future<Json> company() => _one('GET', '/company');
  Future<List<Json>> superiors() async =>
      _items(await _one('GET', '/me/superiors'));
  Future<List<Json>> users() => _all('/users');
  Future<List<Json>> sectors() => _all('/sectors');
  Future<List<Json>> regions() => _all('/regions');
  Future<List<Json>> camps() => _all('/camps');
  Future<List<Json>> tents() async => _items(await _one('GET', '/tents/brief'));
  Future<Json> progress() => _one('GET', '/tasks/progress?by=tent');
  Future<List<Json>> issues([DateTime? since]) =>
      _all('/qms/issues', _since(since));
  Future<Json> issue(String id) => _one('GET', '/qms/issues/$id');
  Future<List<Json>> tasks([DateTime? since]) => _all('/tasks', _since(since));
  Future<Json> task(String id) => _one('GET', '/tasks/$id');
  Future<List<Json>> units(String task) async =>
      _items(await _one('GET', '/tasks/$task/units'));
  Future<List<Json>> evidence(String task) async =>
      _items(await _one('GET', '/tasks/$task/evidence'));
  Future<List<Json>> feed() async =>
      _items(await _one('GET', '/announcements/feed?limit=50'));

  // Issues -----------------------------------------------------------------

  Future<void> startIssue(String id) => _one('POST', '/qms/issues/$id/start');

  Future<void> submitIssue(String id, String note, List<Json> photos) =>
      _one('POST', '/qms/issues/$id/submit', {'note': note, 'photos': photos});

  Future<void> blockIssue(String id, String note) =>
      _one('POST', '/qms/issues/$id/block', {'note': note});

  Future<Json> createIssue(Json issue) => _one('POST', '/qms/issues', issue);

  // Tasks ------------------------------------------------------------------

  Future<void> addEvidence(String task, String unit, Json photo) => _one(
    'POST',
    '/tasks/$task/units/$unit/evidence',
    {'kind': 'photo', ...photo},
  );

  Future<void> sendUnit(String task, String unit) =>
      _one('POST', '/tasks/$task/units/$unit/submit-test');

  Future<void> returnUnit(String task, String unit, String note) =>
      _one('POST', '/tasks/$task/units/$unit/return', {'note': note});

  Future<void> verifyUnit(String task, String unit) =>
      _one('POST', '/tasks/$task/units/$unit/verify');

  // Announcements and me ---------------------------------------------------

  Future<void> acknowledge(String id) async {
    await _one('POST', '/announcements/$id/acknowledge');
  }

  Future<Json> publish(Json announcement) =>
      _one('POST', '/announcements', {...announcement, 'publish': true});
  Future<void> setPhoto(Uint8List picture) =>
      _client.send('PUT', '$_v1/me/photo', bytes: picture);

  // This phone -------------------------------------------------------------

  Future<String> pushKey() async =>
      (await _one('GET', '/push/key'))['key'] as String;
  Future<void> saveDevice(String id, Json device) =>
      _one('PUT', '/me/devices/$id', device);
  Future<void> removeDevice(String id) => _one('DELETE', '/me/devices/$id');

  // Files ------------------------------------------------------------------

  /// Puts what the camera took into the storage and answers where it is, as
  /// an issue or the evidence of a [unit] of a [task] names it.
  Future<Json> upload(Shot s, {String? task, String? unit}) async {
    final bytes = s.bytes!;
    final type = contentTypeOf(bytes, video: s.isVideo);
    final slot = await _one('POST', '/media/uploads', {
      'purpose': task != null
          ? 'work_evidence'
          : s.isVideo
          ? 'video'
          : 'photo',
      'content_type': type,
      'task_id': ?task,
      'unit_id': ?unit,
    });
    await _client.upload(
      Uri.parse(slot['upload_url'] as String),
      bytes,
      (slot['headers'] as Json? ?? const {}).cast<String, String>(),
    );
    return {'object_key': slot['object_key'], 'content_type': type};
  }

  /// What the file is, by its first bytes: cameras and browsers do not always
  /// say it.
  static String contentTypeOf(Uint8List b, {required bool video}) {
    bool at(int i, String text) =>
        b.length >= i + text.length &&
        String.fromCharCodes(b, i, i + text.length) == text;
    if (video) {
      if (b.length > 3 && b[0] == 0x1A && b[1] == 0x45) return 'video/webm';
      return at(4, 'ftypqt') ? 'video/quicktime' : 'video/mp4';
    }
    if (b.length > 3 && b[0] == 0x89 && at(1, 'PNG')) return 'image/png';
    if (at(0, 'RIFF') && at(8, 'WEBP')) return 'image/webp';
    if (at(4, 'ftyphe') || at(4, 'ftypmif1')) return 'image/heic';
    return 'image/jpeg';
  }
}
