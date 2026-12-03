import 'dart:convert';
import 'dart:io';

import '../models/poem.dart';

/// Thrown when the saved poems cannot be read.
class PoemStorageException implements Exception {
  const PoemStorageException(this.message);

  final String message;

  @override
  String toString() => 'PoemStorageException: $message';
}

/// A poem as another device last left it. [poem] is null once it was deleted.
class PoemChange {
  const PoemChange({required this.id, required this.updatedAt, this.poem});

  final String id;
  final int updatedAt;
  final Poem? poem;
}

/// Stores the poems of this device in one UTF-8 JSON file, and remembers what
/// was deleted so that a cloud copy cannot bring it back.
class PoemRepository {
  PoemRepository({required this._directory, this._clock = DateTime.now});

  static const String fileName = 'poems.json';
  static const String deletionsFileName = 'deletions.json';

  final Future<Directory> Function() _directory;
  final DateTime Function() _clock;
  Future<void> _lastWrite = Future<void>.value();

  /// All saved poems, the most recently saved first.
  Future<List<Poem>> loadAll() async {
    final file = await _file(fileName);
    if (!await file.exists()) return <Poem>[];
    try {
      final data = jsonDecode(await file.readAsString()) as List<dynamic>;
      return <Poem>[
        for (final item in data) Poem.fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException catch (error) {
      // The file is left untouched so that nothing is lost.
      throw PoemStorageException(error.message);
    } on TypeError catch (error) {
      throw PoemStorageException(error.toString());
    }
  }

  /// When each deleted poem was deleted, by id.
  Future<Map<String, int>> loadDeletions() async {
    final file = await _file(deletionsFileName);
    if (!await file.exists()) return <String, int>{};
    try {
      final data =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return data.cast<String, int>();
    } on FormatException {
      // Losing this list can only bring a deleted poem back, never lose one.
      return <String, int>{};
    } on TypeError {
      return <String, int>{};
    }
  }

  /// Saves a poem. Its time stamp moves only when something in it changed.
  Future<void> save(Poem poem) => _inTurn(() async {
    final poems = await loadAll();
    final deletions = await loadDeletions();
    final index = poems.indexWhere((saved) => saved.id == poem.id);
    final old = index < 0 ? null : poems.removeAt(index);
    final stamp = old != null && _sameContent(old, poem)
        ? old.updatedAt
        : _after(old?.updatedAt ?? deletions[poem.id]);
    poems.insert(0, poem.stamped(stamp));
    await _writePoems(poems);
    if (deletions.remove(poem.id) != null) await _writeDeletions(deletions);
  });

  Future<void> delete(String id) => _inTurn(() async {
    final poems = await loadAll();
    final index = poems.indexWhere((saved) => saved.id == id);
    if (index < 0) return;
    final old = poems.removeAt(index);
    await _writePoems(poems);
    final deletions = await loadDeletions();
    deletions[id] = _after(old.updatedAt);
    await _writeDeletions(deletions);
  });

  /// Takes over the changes that are newer than what is here. Returns true
  /// when the poems changed.
  Future<bool> merge(List<PoemChange> changes) => _inTurn(() async {
    if (changes.isEmpty) return false;
    final poems = await loadAll();
    final deletions = await loadDeletions();
    var poemsChanged = false;
    var deletionsChanged = false;
    for (final change in changes) {
      final index = poems.indexWhere((saved) => saved.id == change.id);
      final here = index < 0 ? deletions[change.id] : poems[index].updatedAt;
      // Edited here while the cloud was being read.
      if (here != null && here >= change.updatedAt) continue;
      final poem = change.poem;
      if (poem == null) {
        if (index >= 0) {
          poems.removeAt(index);
          poemsChanged = true;
        }
        deletions[change.id] = change.updatedAt;
        deletionsChanged = true;
      } else {
        if (index < 0) {
          poems.add(poem);
        } else {
          poems[index] = poem;
        }
        poemsChanged = true;
        deletionsChanged |= deletions.remove(change.id) != null;
      }
    }
    if (poemsChanged) await _writePoems(_newestFirst(poems));
    if (deletionsChanged) await _writeDeletions(deletions);
    return poemsChanged;
  });

  /// A stamp for now that is also later than [previous], even if another
  /// device's clock runs ahead.
  int _after(int? previous) {
    final now = _clock().millisecondsSinceEpoch;
    return previous == null || now > previous ? now : previous + 1;
  }

  static bool _sameContent(Poem a, Poem b) =>
      jsonEncode(a.stamped(0).toJson()) == jsonEncode(b.stamped(0).toJson());

  static List<Poem> _newestFirst(List<Poem> poems) {
    final ordered = poems.indexed.toList()
      ..sort((a, b) {
        final byTime = b.$2.updatedAt.compareTo(a.$2.updatedAt);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return <Poem>[for (final (_, poem) in ordered) poem];
  }

  /// Runs one change at a time, so two saves never overwrite each other.
  Future<T> _inTurn<T>(Future<T> Function() change) {
    final result = _lastWrite.then((_) => change());
    _lastWrite = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<File> _file(String name) async {
    final directory = await _directory();
    return File('${directory.path}${Platform.pathSeparator}$name');
  }

  Future<void> _writePoems(List<Poem> poems) => _write(
    fileName,
    <Map<String, dynamic>>[for (final p in poems) p.toJson()],
  );

  Future<void> _writeDeletions(Map<String, int> deletions) =>
      _write(deletionsFileName, deletions);

  Future<void> _write(String name, Object content) async {
    final file = await _file(name);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(content), flush: true);
    await temporary.rename(file.path);
  }
}
