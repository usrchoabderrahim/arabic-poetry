import 'dart:convert';
import 'dart:io';

import '../models/cloud_session.dart';

/// Remembers who is signed in, in the app's private storage.
class SessionRepository {
  SessionRepository({required this._directory});

  static const String fileName = 'cloud_session.json';

  final Future<Directory> Function() _directory;

  Future<CloudSession?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      return CloudSession.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> save(CloudSession session) async {
    await (await _file()).writeAsString(
      jsonEncode(session.toJson()),
      flush: true,
    );
  }

  Future<void> clear() async {
    final file = await _file();
    if (await file.exists()) await file.delete();
  }

  Future<File> _file() async {
    final directory = await _directory();
    return File('${directory.path}${Platform.pathSeparator}$fileName');
  }
}
