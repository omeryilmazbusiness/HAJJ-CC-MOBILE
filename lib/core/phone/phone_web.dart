import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'phone.dart';

Phone realPhone() => _WebPhone();

/// `web/phone.js`.
@JS('hajjPhone')
external _Js get _js;

extension type _Js._(JSObject _) implements JSObject {
  external JSPromise<_Value?> read(String key);
  external JSPromise<JSAny?> write(
    String key,
    String json,
    JSArray<JSUint8Array> files,
  );
  external JSPromise<JSAny?> remove(String key);
  external JSPromise<JSArray<JSString>> keys(String prefix);
  external void keepStore();
  external String language();
  external String notifyState();
  external JSPromise<JSAny?> allow();
  external JSPromise<_Sub> subscribe(String key);
  external JSPromise<JSAny?> unsubscribe();
  external String installable();
  external JSPromise<JSBoolean> install();
  external void listen(JSFunction f);
}

extension type _Value._(JSObject _) implements JSObject {
  external String get json;
  external JSArray<JSUint8Array> get files;
}

extension type _Sub._(JSObject _) implements JSObject {
  external String get endpoint;
  external String get p256dh;
  external String get auth;
}

class _WebPhone implements Phone {
  _WebPhone() {
    _events.onListen = () =>
        _js.listen(((JSString e) => _events.add(e.toDart)).toJS);
  }

  final _events = StreamController<String>();
  @override
  late final Stream<String> events = _events.stream.asBroadcastStream();

  @override
  Future<Kept?> read(String key) async {
    final v = await _js.read(key).toDart;
    if (v == null) return null;
    return (json: v.json, files: [for (final f in v.files.toDart) f.toDart]);
  }

  @override
  Future<void> write(
    String key,
    String json, [
    List<Uint8List> files = const [],
  ]) => _js.write(key, json, [for (final f in files) f.toJS].toJS).toDart;

  @override
  Future<void> remove(String key) => _js.remove(key).toDart;

  @override
  Future<List<String>> keys(String prefix) async => [
    for (final k in (await _js.keys(prefix).toDart).toDart) k.toDart,
  ];

  @override
  void keepStore() => _js.keepStore();

  @override
  String get language => _js.language();

  @override
  NotifyState get notifyState => switch (_js.notifyState()) {
    'granted' => NotifyState.allowed,
    'denied' => NotifyState.refused,
    'default' => NotifyState.ask,
    'install' => NotifyState.installFirst,
    _ => NotifyState.no,
  };

  @override
  Future<NotifyState> allowNotify() async {
    await _js.allow().toDart;
    return notifyState;
  }

  @override
  Future<Subscription> subscribe(String key) async {
    final s = await _js.subscribe(key).toDart;
    return (endpoint: s.endpoint, p256dh: s.p256dh, auth: s.auth);
  }

  @override
  Future<void> unsubscribe() => _js.unsubscribe().toDart;

  @override
  Install get install => switch (_js.installable()) {
    'ios' => Install.byHand,
    'prompt' => Install.oneTap,
    _ => Install.no,
  };

  @override
  Future<bool> installNow() async => (await _js.install().toDart).toDart;
}
