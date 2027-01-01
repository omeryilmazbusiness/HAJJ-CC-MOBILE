// Tells the service worker which files make up the app, so that it opens
// without a connection. Run after `flutter build web`.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final root = Directory(args.firstOrNull ?? 'build/web');
  final at = root.absolute.path.length + 1;
  // Licences, symbols and the variants of CanvasKit that this build does not
  // use are only fetched when somebody asks for them.
  bool needed(String path) =>
      path != 'sw.js' &&
      !path.startsWith('.') &&
      !path.endsWith('.symbols') &&
      !path.endsWith('.map') &&
      !path.endsWith('NOTICES') &&
      !path.endsWith('.txt') &&
      !path.contains('canvaskit/skwasm') &&
      !path.contains('canvaskit/wimp') &&
      !path.contains('canvaskit/experimental') &&
      !path.contains('canvaskit/webparagraph') &&
      // Of the demo accounts.
      !path.contains('assets/images/');
  final files = <List<String>>[];
  for (final f in root.absolute.listSync(recursive: true).whereType<File>()) {
    final path = f.path.substring(at);
    if (needed(path)) files.add([path, _hash(f.readAsBytesSync())]);
  }
  files.sort((a, b) => a.first.compareTo(b.first));
  if (!files.any((f) => f.first == 'main.dart.js')) {
    stderr.writeln('no build in ${root.path}');
    exit(1);
  }
  final sw = File('${root.path}/sw.js'), text = sw.readAsStringSync();
  final version = _hash(utf8.encode('$text${jsonEncode(files)}'));
  sw.writeAsStringSync(
    text
        .replaceFirst('const VERSION = "dev";', 'const VERSION = "$version";')
        .replaceFirst(
          'const FILES = [];',
          'const FILES = ${jsonEncode(files)};',
        ),
  );
  stdout.writeln('${files.length} files, version $version');
}

/// FNV-1a with 64 bits: enough to tell one version of a file from the next.
String _hash(List<int> bytes) {
  var h = 0xcbf29ce484222325;
  for (final b in bytes) {
    h = (h ^ b) * 0x100000001b3;
  }
  String half(int v) => (v & 0xffffffff).toRadixString(16).padLeft(8, '0');
  return half(h >> 32) + half(h);
}
