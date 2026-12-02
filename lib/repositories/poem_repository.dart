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

/// Stores the poems of this device in one UTF-8 JSON file.
class PoemRepository {
  PoemRepository({required this._directory});

  static const String fileName = 'poems.json';

  final Future<Directory> Function() _directory;
  Future<void> _lastWrite = Future<void>.value();

  /// All saved poems, the most recently saved first.
  Future<List<Poem>> loadAll() async {
    final file = await _file();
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

  Future<void> save(Poem poem) => _inTurn(() async {
    final poems = await loadAll();
    poems.removeWhere((saved) => saved.id == poem.id);
    poems.insert(0, poem);
    await _write(poems);
  });

  Future<void> delete(String id) => _inTurn(() async {
    final poems = await loadAll();
    poems.removeWhere((saved) => saved.id == id);
    await _write(poems);
  });

  /// Runs one change at a time, so two saves never overwrite each other.
  Future<void> _inTurn(Future<void> Function() change) {
    final result = _lastWrite.then((_) => change());
    _lastWrite = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<File> _file() async {
    final directory = await _directory();
    return File('${directory.path}${Platform.pathSeparator}$fileName');
  }

  Future<void> _write(List<Poem> poems) async {
    final file = await _file();
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode(<Map<String, dynamic>>[for (final p in poems) p.toJson()]),
      flush: true,
    );
    await temporary.rename(file.path);
  }
}
