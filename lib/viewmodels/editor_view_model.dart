import 'package:flutter/foundation.dart';

import '../core/strings_ar.dart';
import '../models/frame_style.dart';
import '../models/parse_result.dart';
import '../models/poem.dart';
import '../repositories/poem_repository.dart';
import '../services/poem_parser.dart';

/// State of the poem being written or edited.
class EditorViewModel extends ChangeNotifier {
  EditorViewModel({
    required this._repository,
    this._parser = const PoemParser(),
    Poem? poem,
    DateTime Function() now = DateTime.now,
  }) : isNew = poem == null,
       _isStored = poem != null,
       _id = poem?.id ?? now().microsecondsSinceEpoch.toString(),
       _title = poem?.title ?? '',
       _poetName = poem?.poetName ?? '',
       _date = poem?.date ?? _dayOf(now()),
       _sourceText = poem?.sourceText ?? '',
       _frameStyle = poem?.frameStyle ?? FrameStyle.simple,
       // New poems start stretched; a saved poem keeps what was chosen for it.
       _useKashida = poem?.useKashida ?? true {
    _parsed = _parser.parse(_sourceText);
  }

  static DateTime _dayOf(DateTime moment) =>
      DateTime(moment.year, moment.month, moment.day);

  final PoemRepository _repository;
  final PoemParser _parser;
  final String _id;

  /// True when the editor was opened on an empty page.
  final bool isNew;

  String _title;
  String _poetName;
  DateTime _date;
  String _sourceText;
  FrameStyle _frameStyle;
  bool _useKashida;
  bool _hasChanges = false;
  bool _isStored;
  late ParseResult _parsed;

  String get title => _title;
  String get poetName => _poetName;
  DateTime get date => _date;
  String get sourceText => _sourceText;
  FrameStyle get frameStyle => _frameStyle;
  bool get useKashida => _useKashida;
  bool get hasChanges => _hasChanges;
  ParseResult get parsed => _parsed;

  static final RegExp _diacritic = RegExp(r'[\u064B-\u0652\u0670]');

  /// True when the poem carries tashkeel, which the PDF may misplace.
  bool get hasDiacritics => _diacritic.hasMatch(_sourceText);

  /// Why the poem cannot be exported yet, or null when it can.
  String? get exportBlocker {
    if (!_parsed.isValid) return StringsAr.exportInvalid;
    if (_parsed.verseCount == 0) return StringsAr.exportEmpty;
    return null;
  }

  void updateTitle(String value) => _change(value != _title, () {
    _title = value;
  });

  void updatePoetName(String value) => _change(value != _poetName, () {
    _poetName = value;
  });

  void updateDate(DateTime value) => _change(value != _date, () {
    _date = value;
  });

  void updateSourceText(String value) => _change(value != _sourceText, () {
    _sourceText = value;
    _parsed = _parser.parse(value);
  });

  void selectFrame(FrameStyle value) => _change(value != _frameStyle, () {
    _frameStyle = value;
  });

  void toggleKashida(bool value) => _change(value != _useKashida, () {
    _useKashida = value;
  });

  Poem buildPoem() => Poem(
    id: _id,
    title: _title,
    poetName: _poetName,
    date: _date,
    verses: _parsed.verses,
    sourceText: _sourceText,
    frameStyle: _frameStyle,
    useKashida: _useKashida,
  );

  /// Saves the poem. Returns false when the device refused the write.
  Future<bool> save() async {
    // Writing back an untouched poem could overwrite a newer copy that
    // arrived from the cloud while it was open.
    if (_isStored && !_hasChanges) return true;
    try {
      await _repository.save(buildPoem());
    } on Exception {
      return false;
    }
    _hasChanges = false;
    _isStored = true;
    notifyListeners();
    return true;
  }

  void _change(bool differs, VoidCallback apply) {
    if (!differs) return;
    apply();
    _hasChanges = true;
    notifyListeners();
  }
}
