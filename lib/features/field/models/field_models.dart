import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import 'permissions.dart';

/// A text in English and Arabic.
class T {
  const T(this.en, this.ar);

  /// The same words in both languages, for what a person typed.
  const T.same(String text) : en = text, ar = text;

  final String en;
  final String ar;
}

/// The four field roles, from the bottom of the chain to the top.
enum Role {
  amir(T('Amir', 'الأمير')),
  cm(T('Camp Manager', 'مدير المخيم')),
  sup(T('Supervisor', 'المشرف')),
  gm(T('General Manager', 'المدير العام'));

  const Role(this.label);

  final T label;

  /// Who gets what this role cannot solve; null is the GPM.
  Role? get superior => this == gm ? null : Role.values[index + 1];

  List<String> get defaultPermissions => switch (this) {
    gm => Permission.gm,
    sup => Permission.supervisor,
    cm => Permission.campManager,
    amir => Permission.amir,
  };
}

const gpmLabel = T('GPM', 'GPM');

/// The name of a role in the chain; null is the GPM.
T roleLabel(Role? role) => role?.label ?? gpmLabel;

enum Program {
  cahiziye(T('Cahiziye', 'الجاهزية'), AppColors.sky, 'camp'),
  imtithal(T('Imtithal', 'الامتثال'), AppColors.amber, 'imtithal'),
  quality(T('Q&Q', 'الجودة'), AppColors.green, 'quality');

  const Program(this.label, this.color, this.icon);

  final T label;
  final Color color;
  final String icon;
}

enum Severity {
  critical(T('Critical', 'حرج'), AppColors.red),
  high(T('High', 'مرتفع'), AppColors.amber),
  normal(T('Normal', 'عادي'), AppColors.sky),
  low(T('Low', 'منخفض'), AppColors.slate);

  const Severity(this.label, this.color);

  final T label;
  final Color color;
}

class Person {
  const Person({
    required this.id,
    required this.name,
    required this.role,
    required this.place,
    required this.region,
    required this.camp,
    required this.photo,
    required this.online,
    required this.phone,
    required this.scores,
    this.tents = const {},
    this.total,
  });

  final String id;
  final T name;

  /// Null for the GPM.
  final Role? role;
  final T place;
  final String region;
  final String? camp;

  /// The tents of an Amir.
  final Set<String> tents;

  /// A bundled sample or an address.
  final String? photo;
  final bool online;
  final String phone;
  final Map<Program, int> scores;

  /// The score of all programmes together; their mean if it is not given.
  final int? total;

  int get score =>
      total ??
      (scores.isEmpty
          ? 0
          : (scores.values.fold(0, (a, b) => a + b) / scores.length).round());

  String get initials => name.en
      .split(' ')
      .map((w) => w.replaceFirst('Al-', ''))
      .where((w) => w.isNotEmpty)
      .map((w) => w.characters.first)
      .take(2)
      .join();

  ImageProvider? get image {
    final p = photo;
    if (p == null) return null;
    return p.contains(':')
        ? _network(p)
        : AssetImage('assets/images/avatars/$p.jpg');
  }
}

// A browser shows the picture also when the storage does not let it be read.
ImageProvider _network(String url) =>
    NetworkImage(url, webHtmlElementStrategy: WebHtmlElementStrategy.fallback);

/// A region, camp, block or tent with its score.
class Place {
  const Place(this.id, this.name, this.score, [String? short])
    : short = short ?? id;

  final String id;

  /// The number alone, where there is little room.
  final String short;
  final T name;
  final int score;
}

class Score {
  const Score(this.total, this.programs);

  final int total;
  final Map<Program, int> programs;
}

class Firm {
  const Firm(this.name, this.contact, this.phone);

  final T name;
  final T contact;
  final String phone;
}

/// A photo or a short video: a bundled sample, what the camera took, or one
/// that is kept in the backend.
class Shot {
  const Shot.asset(String this.asset)
    : bytes = null,
      url = null,
      isVideo = false;
  const Shot.photo(Uint8List this.bytes)
    : asset = null,
      url = null,
      isVideo = false;
  const Shot.video([this.bytes]) : asset = null, url = null, isVideo = true;
  const Shot.url(String this.url, {this.isVideo = false})
    : asset = null,
      bytes = null;

  final String? asset;
  final String? url;
  final Uint8List? bytes;
  final bool isVideo;

  /// Null for a video, which has no still.
  ImageProvider? get image {
    final a = asset, b = bytes, u = url;
    if (isVideo) return null;
    if (a != null) return AssetImage('assets/images/photos/$a.webp');
    if (b != null) return MemoryImage(b);
    if (u != null) return _network(u);
    return null;
  }
}

enum IssueStatus { open, working, inReview, solved }

/// One step of the blocked chain: who could not solve it, and why.
class Block {
  const Block(this.role, this.reason, this.time);

  final Role role;
  final T reason;
  final T time;
}

/// What the GPM answered: sent back, or a solution.
class Reply {
  const Reply({required this.by, required this.text, required this.isSolution});

  final T by;
  final T text;
  final bool isSolution;
}

class Issue {
  const Issue({
    required this.id,
    required this.title,
    required this.detail,
    required this.icon,
    required this.severity,
    required this.status,
    required this.holder,
    required this.region,
    required this.camp,
    required this.block,
    required this.spot,
    required this.firm,
    required this.reporter,
    required this.ago,
    required this.used,
    required this.left,
    required this.photo,
    this.code,
    this.fix = const [],
    this.note,
    this.blocks = const [],
    this.reply,
    this.campName,
    this.shots = const [],
  });

  final String id;
  final T title;
  final T detail;
  final String icon;
  final Severity severity;
  final IssueStatus status;

  /// Who has to act on it now; null is the GPM.
  final Role? holder;
  final String region;
  final String camp;
  final String block;
  final T spot;

  /// The code under the QR of the thing, if it was scanned.
  final String? code;
  final String firm;

  /// Empty when a pilgrim reported it with a QR code.
  final String reporter;
  final T ago;

  /// Share of the response time that is gone, in percent.
  final int used;
  final T left;
  final Shot photo;
  final List<Shot> fix;
  final String? note;
  final List<Block> blocks;
  final Reply? reply;

  /// What people call the camp, where [camp] is an id.
  final String? campName;
  String get campLabel => campName ?? camp;

  /// Everything the report shows, [photo] too.
  final List<Shot> shots;

  bool get isActive =>
      status == IssueStatus.open || status == IssueStatus.working;

  Issue copyWith({
    IssueStatus? status,
    Role? Function()? holder,
    List<Shot>? fix,
    String? note,
    List<Block>? blocks,
    Reply? Function()? reply,
    T? left,
    Shot? photo,
    List<Shot>? shots,
  }) => Issue(
    id: id,
    title: title,
    detail: detail,
    icon: icon,
    severity: severity,
    status: status ?? this.status,
    holder: holder != null ? holder() : this.holder,
    region: region,
    camp: camp,
    block: block,
    spot: spot,
    code: code,
    firm: firm,
    reporter: reporter,
    ago: ago,
    used: used,
    left: left ?? this.left,
    photo: photo ?? this.photo,
    fix: fix ?? this.fix,
    note: note ?? this.note,
    blocks: blocks ?? this.blocks,
    reply: reply != null ? reply() : this.reply,
    campName: campName,
    shots: shots ?? this.shots,
  );
}

enum TaskStatus { open, toCheck, done }

/// Something to tick, or one tent of a task that covers many.
class Check {
  const Check(this.label, this.done, {this.id, this.note});

  final T label;
  final bool done;
  final String? id;

  /// Why it stands still, or that it waits to be checked.
  final T? note;
}

class FieldTask {
  const FieldTask({
    required this.id,
    required this.title,
    required this.program,
    required this.status,
    required this.assignee,
    required this.checker,
    required this.region,
    required this.camp,
    required this.block,
    required this.place,
    required this.due,
    required this.late,
    required this.progress,
    required this.checklist,
    this.photos = const [],
    this.back,
  });

  final String id;
  final T title;
  final Program program;
  final TaskStatus status;
  final String assignee;

  /// The person who checks it, or `gpm`; empty when nobody does yet.
  final String checker;
  final String region;
  final String camp;
  final String block;
  final T place;
  final T due;
  final bool late;
  final int progress;
  final List<Check> checklist;
  final List<Shot> photos;

  /// Why the work came back, in the words of who checked it.
  final String? back;

  int get ticked => checklist.where((c) => c.done).length;
  int get unticked => checklist.length - ticked;

  FieldTask copyWith({
    TaskStatus? status,
    T? due,
    bool? late,
    int? progress,
    List<Check>? checklist,
    List<Shot>? photos,
  }) => FieldTask(
    id: id,
    title: title,
    program: program,
    status: status ?? this.status,
    assignee: assignee,
    checker: checker,
    region: region,
    camp: camp,
    block: block,
    place: place,
    due: due ?? this.due,
    late: late ?? this.late,
    progress: progress ?? this.progress,
    checklist: checklist ?? this.checklist,
    photos: photos ?? this.photos,
    back: back,
  );
}

class News {
  const News({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.urgent,
    required this.read,
  });

  final String id;
  final T title;
  final T body;
  final T time;
  final bool urgent;
  final bool read;

  News asRead() => News(
    id: id,
    title: title,
    body: body,
    time: time,
    urgent: urgent,
    read: true,
  );
}

/// A kind of problem an Amir reports with one tap.
class Problem {
  const Problem(this.icon, this.label, this.severity, this.firm, this.item);

  final String icon;
  final T label;
  final Severity severity;
  final String firm;

  /// The thing in the backend's list, so the right contractor is found.
  final String item;
}

/// A ready reason for "Blocked".
class Reason {
  const Reason(this.icon, this.label);

  final String icon;
  final T label;
}
