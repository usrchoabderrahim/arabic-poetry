import 'package:flutter/foundation.dart';

import '../core/strings_ar.dart';
import '../models/cloud_session.dart';
import '../repositories/poem_repository.dart';
import '../repositories/session_repository.dart';
import '../services/firebase_api.dart';
import '../services/poem_sync.dart';
import '../services/sync_code.dart';

/// What a build that has a cloud key needs.
class CloudBackend {
  const CloudBackend({
    required this.api,
    required this.sessions,
    required this.sync,
  });

  final FirebaseApi api;
  final SessionRepository sessions;
  final PoemSync sync;
}

/// The recovery code and the state of the cloud copy. Nobody signs in.
class CloudViewModel extends ChangeNotifier {
  /// Without a [backend] the build has no key and everything stays on the
  /// device.
  CloudViewModel({this._backend, this._clock = DateTime.now});

  static const Duration _expiryMargin = Duration(minutes: 2);

  /// Errors after which the saved token is of no further use.
  static const Set<String> _endsToken = <String>{
    'TOKEN_EXPIRED',
    'INVALID_REFRESH_TOKEN',
    'USER_DISABLED',
    'USER_NOT_FOUND',
  };

  final CloudBackend? _backend;
  final DateTime Function() _clock;

  CloudSession? _session;
  Future<void>? _started;
  Future<bool>? _running;
  bool _again = false;
  bool _isBusy = false;
  String? _error;
  DateTime? _lastSync;

  bool get isConfigured => _backend != null;
  bool get isBusy => _isBusy;
  String? get error => _error;
  DateTime? get lastSync => _lastSync;

  /// The recovery code, grouped for reading.
  String? get code {
    final session = _session;
    return session == null ? null : SyncCode.grouped(session.code);
  }

  /// Reads this phone's code, or makes one the first time. Needs no network.
  Future<void> start() => _started ??= _restore();

  /// Synchronises. Returns true when local poems changed.
  Future<bool> syncNow() async {
    final backend = _backend;
    if (backend == null) return false;
    try {
      await start();
    } on Exception {
      _started = null;
      _error = StringsAr.storageError;
      notifyListeners();
      return false;
    }
    final running = _running;
    if (running != null) {
      // Something may have changed since it began, so it goes round again.
      _again = true;
      return running;
    }
    return _running = _synchronise(backend).whenComplete(() {
      _running = null;
    });
  }

  /// Moves this phone to the cloud copy another phone made, so that its poems
  /// arrive here. Returns false when [typed] leads to nothing.
  Future<bool> useCode(String typed) async {
    final backend = _backend;
    if (backend == null || _isBusy) return false;
    final wanted = SyncCode.normalize(typed);
    if (wanted == null) {
      _error = StringsAr.cloudError(CloudException.badCode);
      notifyListeners();
      return false;
    }
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      await start();
      final candidate = (await _freshSession(backend)).withCode(wanted);
      final records = await backend.api.poems(candidate);
      // A mistyped code must not quietly start an empty copy.
      if (!records.any((record) => record.data != null)) {
        throw const CloudException(CloudException.emptyCode);
      }
      await backend.sessions.save(candidate);
      _session = candidate;
      _lastSync = null;
    } on CloudException catch (error) {
      _error = StringsAr.cloudError(error.code);
      return false;
    } on Exception {
      _error = StringsAr.storageError;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
    await syncNow();
    return true;
  }

  Future<void> _restore() async {
    final sessions = _backend?.sessions;
    if (sessions == null) return;
    var session = await sessions.load();
    if (session == null) {
      session = CloudSession.offline(SyncCode.generate());
      await sessions.save(session);
    }
    _session = session;
    notifyListeners();
  }

  Future<bool> _synchronise(CloudBackend backend) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    var changed = false;
    try {
      do {
        _again = false;
        if (await backend.sync.run(await _freshSession(backend))) {
          changed = true;
        }
        _lastSync = _clock();
      } while (_again);
    } on CloudException catch (error) {
      _error = StringsAr.cloudError(error.code);
    } on PoemStorageException {
      _error = StringsAr.storageError;
    } on Exception {
      _error = StringsAr.storageError;
    }
    _isBusy = false;
    notifyListeners();
    return changed;
  }

  /// The session with a token that still works. The code never changes here.
  Future<CloudSession> _freshSession(CloudBackend backend) async {
    final session = _session!;
    if (session.hasToken && !session.expiresWithin(_expiryMargin, _clock())) {
      return session;
    }
    CloudSession? renewed;
    if (session.hasToken) {
      try {
        renewed = await backend.api.refresh(session);
      } on CloudException catch (error) {
        if (!_endsToken.contains(error.code)) rethrow;
      }
    }
    renewed ??= await backend.api.signInAnonymously(session.code);
    await backend.sessions.save(renewed);
    return _session = renewed;
  }
}
