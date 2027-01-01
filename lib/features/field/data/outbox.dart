import 'dart:convert';
import 'dart:typed_data';

import '../../../core/phone/phone.dart';
import '../models/field_models.dart';
import 'field_api.dart';

/// What somebody did that the backend does not know of yet.
enum Work { report, take, fix, block, finish, read }

class Waiting {
  Waiting({
    required this.id,
    required this.work,
    required this.about,
    required this.title,
    required this.at,
    this.data = const {},
    this.shots = const [],
    List<Json>? sent,
    this.posted = 0,
    this.refused,
  }) : sent = sent ?? [];

  final String id;
  final Work work;

  /// The issue, task or announcement.
  final String about;
  final T title;
  final DateTime at;
  final Json data;
  final List<Shot> shots;

  /// The files that are in the storage already, in the order of [shots].
  final List<Json> sent;

  /// How many of them the task has as its proof.
  int posted;

  /// Why the backend does not take it, so that somebody has to decide.
  T? refused;

  String get _key => '${at.millisecondsSinceEpoch}'.padLeft(15, '0');

  Json toJson() => {
    'id': id,
    'work': work.name,
    'about': about,
    'title': [title.en, title.ar],
    'at': at.toUtc().toIso8601String(),
    'data': data,
    'videos': [for (final s in shots) s.isVideo],
    'sent': sent,
    'posted': posted,
    if (refused case final r?) 'refused': [r.en, r.ar],
  };

  static Waiting fromJson(Json j, List<Uint8List> files) {
    T words(Object? v) => T((v as List)[0] as String, v[1] as String);
    final videos = (j['videos'] as List).cast<bool>();
    return Waiting(
      id: j['id'] as String,
      work: Work.values.byName(j['work'] as String),
      about: j['about'] as String,
      title: words(j['title']),
      at: DateTime.parse(j['at'] as String),
      data: j['data'] as Json,
      shots: [
        for (final (i, f) in files.indexed)
          videos[i] ? Shot.video(f) : Shot.photo(f),
      ],
      sent: (j['sent'] as List).cast<Json>(),
      posted: j['posted'] as int,
      refused: j['refused'] == null ? null : words(j['refused']),
    );
  }
}

/// Keeps what waits on the phone, for the one who did it. Somebody else who
/// signs in on the same phone does not see it.
class Outbox {
  Outbox(this._phone, String user)
    : _items = 'out:$user:',
      _files = 'files:$user:';

  final Phone _phone;
  final String _items;
  final String _files;

  Future<List<Waiting>> read() async {
    final out = <Waiting>[];
    for (final key in await _phone.keys(_items)) {
      final kept = await _phone.read(key);
      if (kept == null) continue;
      final j = jsonDecode(kept.json) as Json;
      final files = await _phone.read('$_files${j['id']}');
      out.add(Waiting.fromJson(j, files?.files ?? const []));
    }
    return out;
  }

  Future<void> add(Waiting w) async {
    _phone.keepStore();
    if (w.shots.isNotEmpty) {
      await _phone.write('$_files${w.id}', '', [
        for (final s in w.shots) s.bytes!,
      ]);
    }
    await update(w);
  }

  /// Writes how far it is; its files stay as they are.
  Future<void> update(Waiting w) =>
      _phone.write('$_items${w._key}:${w.id}', jsonEncode(w.toJson()));

  Future<void> remove(Waiting w) async {
    await _phone.remove('$_items${w._key}:${w.id}');
    await _phone.remove('$_files${w.id}');
  }
}
