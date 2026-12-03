import 'package:flutter/foundation.dart';

import '../core/strings_ar.dart';
import '../models/cloud_session.dart';
import '../repositories/poem_repository.dart';
import '../repositories/session_repository.dart';
import '../services/firebase_api.dart';
import '../services/poem_sync.dart';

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

/// The state of the cloud copy. It runs by itself: nobody signs in.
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

  /// Reads the saved token once.
  Future<void> start() => _started ??= _restoreSession();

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

  /// Brings the poems back when [typed] is the owner's code. Returns true once
  /// this phone and the cloud hold the same poems.
  Future<bool> restore(String typed) async {
    final backend = _backend;
    if (backend == null) return false;
    if (!backend.api.opens(typed)) {
      _error = StringsAr.cloudError(CloudException.wrongCode);
      notifyListeners();
      return false;
    }
    await syncNow();
    return _error == null;
  }

  /// Forgets the last message, when its page is opened again.
  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    _session = await _backend?.sessions.load();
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

  /// A token that still works, renewed or made anew when needed.
  Future<CloudSession> _freshSession(CloudBackend backend) async {
    final session = _session;
    if (session != null && !session.expiresWithin(_expiryMargin, _clock())) {
      return session;
    }
    CloudSession? renewed;
    if (session != null) {
      try {
        renewed = await backend.api.refresh(session);
      } on CloudException catch (error) {
        if (!_endsToken.contains(error.code)) rethrow;
      }
    }
    renewed ??= await backend.api.signInAnonymously();
    await backend.sessions.save(renewed);
    return _session = renewed;
  }
}
