import 'dart:async';
import 'dart:typed_data';

import 'phone_memory.dart' if (dart.library.js_interop) 'phone_web.dart';

/// Something in the store of the phone: words, and files where there are some.
typedef Kept = ({String json, List<Uint8List> files});

/// What a browser hands out for push messages (RFC 8291).
typedef Subscription = ({String endpoint, String p256dh, String auth});

/// Whether notifications can come.
enum NotifyState {
  /// Not on this phone.
  no,

  /// An iPhone only takes them from the Home Screen.
  installFirst,

  /// Nobody has asked yet.
  ask,

  /// The person, or the phone, said no. Only its settings change that.
  refused,
  allowed,
}

/// How the app gets onto the Home Screen: by hand (iPhone), with one tap, or
/// not (any more).
enum Install { byHand, oneTap, no }

/// What the app needs of the phone beyond drawing.
abstract class Phone {
  /// The phone this runs on.
  factory Phone.real() => realPhone();

  // A store that outlives the app ------------------------------------------

  Future<Kept?> read(String key);

  /// Throws when nothing can be kept, such as in a private window.
  Future<void> write(String key, String json, [List<Uint8List> files]);
  Future<void> remove(String key);

  /// The keys that start with [prefix], sorted.
  Future<List<String>> keys(String prefix);

  /// Asks that the store is not cleared when space runs low.
  void keepStore();

  // Notifications ----------------------------------------------------------

  /// The language the phone is set to, such as `tr-TR`.
  String get language;
  NotifyState get notifyState;

  /// Asks the person. Has to run straight from a tap.
  Future<NotifyState> allowNotify();
  Future<Subscription> subscribe(String key);
  Future<void> unsubscribe();

  Install get install;
  Future<bool> installNow();

  /// `wake` when there may be news, or what to open, such as `issue:<id>`.
  Stream<String> get events;
}
