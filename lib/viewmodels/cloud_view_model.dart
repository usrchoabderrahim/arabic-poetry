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

/// The account and the state of the cloud copy.
class CloudViewModel extends ChangeNotifier {
  /// Without a [backend] the build has no key and everything stays on the
  /// device.
  CloudViewModel({this._backend, this._clock = DateTime.now});

  static const Duration _expiryMargin = Duration(minutes: 2);

  /// Errors after which the saved session is of no further use.
  static const Set<String> _endsSession = <String>{
    'TOKEN_EXPIRED',
    'INVALID_REFRESH_TOKEN',
    'USER_DISABLED',
    'USER_NOT_FOUND',
  };

  final CloudBackend? _backend;
  final DateTime Function() _clock;

  CloudSession? _session;
  Future<void>? _restored;
  Future<bool>? _running;
  bool _again = false;
  bool _isBusy = false;
  String? _error;
  DateTime? _lastSync;

  bool get isConfigured => _backend != null;
  bool get isSignedIn => _session != null;
  String? get email => _session?.email;
  bool get isBusy => _isBusy;
  String? get error => _error;
  DateTime? get lastSync => _lastSync;

  /// Reads the saved session once.
  Future<void> start() => _restored ??= _restore();

  Future<bool> signIn(String email, String password) =>
      _enter(email, password, (api) => api.signIn);

  Future<bool> signUp(String email, String password) =>
      _enter(email, password, (api) => api.signUp);

  /// Leaves the account. The poems stay on the device.
  Future<void> signOut() async {
    await _forget();
    _error = null;
    notifyListeners();
  }

  /// Synchronises when signed in. Returns true when local poems changed.
  Future<bool> syncNow() async {
    final backend = _backend;
    if (backend == null) return false;
    await start();
    if (_session == null) return false;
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

  Future<void> _restore() async {
    _session = await _backend?.sessions.load();
    notifyListeners();
  }

  Future<bool> _enter(
    String email,
    String password,
    Future<CloudSession> Function(String, String) Function(FirebaseApi) method,
  ) async {
    final backend = _backend;
    if (backend == null || _isBusy) return false;
    await start();
    if (email.trim().isEmpty || password.isEmpty) {
      _error = StringsAr.fillBoth;
      notifyListeners();
      return false;
    }
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final session = await method(backend.api)(email.trim(), password);
      await backend.sessions.save(session);
      _session = session;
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

  Future<bool> _synchronise(CloudBackend backend) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    var changed = false;
    try {
      do {
        _again = false;
        final session = await _freshSession(backend);
        if (session == null) break;
        if (await backend.sync.run(session)) changed = true;
        _lastSync = _clock();
      } while (_again);
    } on CloudException catch (error) {
      if (_endsSession.contains(error.code)) await _forget();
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

  Future<CloudSession?> _freshSession(CloudBackend backend) async {
    final session = _session;
    if (session == null || !session.expiresWithin(_expiryMargin, _clock())) {
      return session;
    }
    final renewed = await backend.api.refresh(session);
    // Signed out while waiting.
    if (_session == null) return null;
    await backend.sessions.save(renewed);
    return _session = renewed;
  }

  Future<void> _forget() async {
    _session = null;
    _lastSync = null;
    await _backend?.sessions.clear();
  }
}
