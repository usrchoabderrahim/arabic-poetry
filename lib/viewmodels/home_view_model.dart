import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/strings_ar.dart';
import '../models/poem.dart';
import '../repositories/poem_repository.dart';
import 'cloud_view_model.dart';

/// State of the list of saved poems.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this._repository, this._cloud});

  final PoemRepository _repository;
  final CloudViewModel? _cloud;

  List<Poem> _poems = const <Poem>[];
  bool _isLoading = true;
  String? _error;

  List<Poem> get poems => _poems;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() => _runThenSync(() async {});

  Future<void> delete(Poem poem) =>
      _runThenSync(() => _repository.delete(poem.id));

  /// Puts back a poem that was just deleted.
  Future<void> restore(Poem poem) => _runThenSync(() => _repository.save(poem));

  Future<void> _runThenSync(Future<void> Function() change) async {
    await _run(change);
    // Not awaited: the screen never waits for the network.
    unawaited(_synchronise());
  }

  Future<void> _synchronise() async {
    if (await _cloud?.syncNow() ?? false) await _run(() async {});
  }

  Future<void> _run(Future<void> Function() change) async {
    try {
      await change();
      _poems = await _repository.loadAll();
      _error = null;
    } on Exception {
      _error = StringsAr.storageError;
    }
    _isLoading = false;
    notifyListeners();
  }
}
