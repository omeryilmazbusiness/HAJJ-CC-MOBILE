import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'phone.dart';

Phone realPhone() => MemoryPhone();

/// A phone that forgets everything with the app: for tests, and where the app
/// does not run in a browser.
class MemoryPhone implements Phone {
  final kept = <String, Kept>{};
  final _events = StreamController<String>.broadcast();

  @override
  NotifyState notifyState = NotifyState.no;
  @override
  Install install = Install.no;

  void happens(String event) => _events.add(event);

  @override
  Future<Kept?> read(String key) async => kept[key];
  @override
  Future<void> write(
    String key,
    String json, [
    List<Uint8List> files = const [],
  ]) async => kept[key] = (json: json, files: files);
  @override
  Future<void> remove(String key) async => kept.remove(key);
  @override
  Future<List<String>> keys(String prefix) async =>
      kept.keys.where((k) => k.startsWith(prefix)).toList()..sort();
  @override
  void keepStore() {}

  @override
  String language = PlatformDispatcher.instance.locale.toLanguageTag();
  @override
  Future<NotifyState> allowNotify() async => notifyState = NotifyState.allowed;
  @override
  Future<Subscription> subscribe(String key) async =>
      (endpoint: 'https://push/$key', p256dh: 'p', auth: 'a');
  @override
  Future<void> unsubscribe() async {}
  @override
  Future<bool> installNow() async => false;
  @override
  Stream<String> get events => _events.stream;
}
