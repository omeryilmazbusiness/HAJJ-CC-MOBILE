import 'package:flutter/foundation.dart';

import '../../../core/phone/phone.dart';
import '../data/outbox.dart';
import '../models/field_models.dart';
import '../models/permissions.dart';
import 'sample_field_controller.dart';

enum LoadState { loading, ready, failed }

/// Why a step was not taken, in words for the person.
class FieldFailure implements Exception {
  const FieldFailure(this.message);

  final T message;

  @override
  String toString() => 'FieldFailure(${message.en})';
}

/// State of the field screens for one signed-in role. The data comes from the
/// backend ([LiveFieldController]) or is a sample ([SampleFieldController]).
///
/// Offers an action only when the role holds the backend permission for it:
/// - take an issue, send its fix for the GPM's approval, or mark it blocked
///   so it goes one level up (`qms.issue.manage`);
/// - finish a task with a photo (`task.submit_test`), check the team's work
///   (`task.verify`);
/// - report an issue (`qms.issue.create`);
/// - publish an announcement (`announcement.publish`).
///
/// An action answers false when it is not possible, and throws a
/// [FieldFailure] when the backend did not take it.
abstract class FieldController extends ChangeNotifier {
  FieldController.base({required this.role, required this.permissions});

  factory FieldController({required Role role, List<String>? permissions}) =
      SampleFieldController;

  final Role role;
  Set<String> permissions;
  String? _place;

  bool can(String permission) => permissions.contains(permission);
  bool get isAmir => role == Role.amir;

  // Source -----------------------------------------------------------------

  /// Whether the data is real. Hides what has no backend yet.
  bool get isLive;
  LoadState get load => LoadState.ready;

  /// The last try to read news failed; what is shown may be old.
  bool get isStale => false;
  Future<void> refresh() async {}

  /// What was done here and the backend does not have yet, the oldest first.
  List<Waiting> get waiting => const [];

  /// Whether something about this issue, task or announcement still waits.
  bool waits(String id) => waiting.any((w) => w.about == id);

  /// Tries again what the backend refused.
  Future<void> sendAgain(Waiting w) async {}
  Future<void> forget(Waiting w) async {}

  /// The phone that this runs on; null on sample data.
  Phone? get phone => null;

  /// Whether this person wants notifications on this phone.
  bool get notifies => false;

  /// Asks for them, or stops them. Has to run straight from a tap.
  Future<void> setNotifies(bool on) async {}

  /// Makes sure that what a notification was about can be shown.
  Future<bool> bring(String kind, String id) async => false;

  /// Reads what only the page of one task shows.
  Future<void> openTask(String id) async {}

  @protected
  Iterable<Issue> get allIssues;
  @protected
  Iterable<FieldTask> get allTasks;
  List<News> get news;

  // People and places ------------------------------------------------------

  Person get me;

  /// The person this role reports to; null when nobody is known.
  Person? get boss;
  Person? person(String id);
  List<Person> get team;
  Firm? firmOf(Issue i);

  /// Who gets what I cannot solve; null is the GPM.
  Role? get next => role.superior;

  /// What lies one level below: regions, camps, and blocks or tents.
  List<Place> get places;
  List<Place> campsOf(Place region);

  /// Where I can report something; the choice is left out when it is one.
  List<Place> get reportPlaces => const [];
  Score get score;

  /// How a programme stood lately, the oldest first.
  List<int> trend(Program program);

  /// The chosen region, camp, block or tent; null is all of them.
  Place? get place {
    for (final p in places) {
      if (p.id == _place) return p;
    }
    return null;
  }

  void selectPlace(String? id) {
    _place = id;
    notifyListeners();
  }

  bool _inPlace(String region, String camp, String block) =>
      _place == null ||
      _place ==
          switch (role) {
            Role.gm => region,
            Role.sup => camp,
            _ => block,
          };

  // Issues -----------------------------------------------------------------

  /// Every issue this role sees; [filtered] keeps the chosen place only.
  List<Issue> issues({bool filtered = false}) => [
    for (final i in allIssues)
      if (!filtered || _inPlace(i.region, i.camp, i.block)) i,
  ];

  Issue? issue(String id) {
    for (final i in allIssues) {
      if (i.id == id) return i;
    }
    return null;
  }

  bool isMine(Issue i) => i.isActive && i.holder == role;
  int get myIssueCount => issues().where(isMine).length;

  bool canAct(Issue i) =>
      !isAmir && isMine(i) && can(Permission.qmsIssueManage);

  /// Whether an Amir may still push their own report.
  bool canSendUp(Issue i) => false;
  bool get canReport => can(Permission.qmsIssueCreate);

  Future<bool> takeIssue(String id);

  /// Sends the fix to the GPM. Needs a photo of the fixed state; a video
  /// alone is not enough.
  Future<bool> sendFix(String id, List<Shot> shots, String note);

  /// Marks the issue blocked and hands it to the next one in the chain.
  Future<bool> block(String id, T reason);

  Future<Issue?> report({
    required Problem problem,
    required Severity severity,
    required List<Shot> shots,
    String place = '',
    String spot = '',
    String note = '',
  });

  // Tasks ------------------------------------------------------------------

  List<FieldTask> tasks({bool filtered = false}) => [
    for (final t in allTasks)
      if (!filtered || _inPlace(t.region, t.camp, t.block)) t,
  ];

  FieldTask? task(String id) {
    for (final t in allTasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<FieldTask> openTasksOf(Person p) => [
    for (final t in allTasks)
      if (t.assignee == p.id && t.status == TaskStatus.open) t,
  ];

  int openIssuesOf(Person p) => allIssues
      .where(
        (i) =>
            i.status != IssueStatus.solved &&
            switch (p.role) {
              Role.amir => i.reporter == p.id,
              Role.cm => i.camp == p.camp,
              _ => i.region == p.region,
            },
      )
      .length;

  /// Only the person doing the task finishes it.
  bool canFinish(FieldTask t) =>
      t.assignee == me.id &&
      t.status == TaskStatus.open &&
      can(Permission.taskSubmitTest);

  bool canVerify(FieldTask t);

  /// Whether every item of the list is a tent that needs its own photo.
  bool get ticksWithPhoto => false;
  bool canTick(FieldTask t, Check c);
  Future<bool> toggleCheck(String id, int index);

  /// Sends the photos of the whole task, or of the [check] of its list.
  Future<bool> finishTask(String id, List<Shot> shots, {Check? check});
  Future<bool> verifyTask(String id);

  /// The places of a task that somebody sent in to be checked.
  List<Check> toCheck(FieldTask t) => const [];

  /// Gives the work back with a word about what is missing. Without [places]
  /// all of it goes back.
  Future<bool> returnTask(String id, String note, {Set<String>? places});

  // Announcements ----------------------------------------------------------

  News? get unread {
    for (final n in news) {
      if (!n.read) return n;
    }
    return null;
  }

  bool get canPublish => can(Permission.announcementPublish);
  Future<bool> markRead(String id);
  Future<bool> publish({
    required String title,
    required String body,
    required bool urgent,
  });

  // Me ---------------------------------------------------------------------

  bool get canSetPhoto => false;
  Future<bool> setPhoto(Uint8List picture) async => false;
}
