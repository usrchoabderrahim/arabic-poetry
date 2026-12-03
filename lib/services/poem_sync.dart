import 'dart:convert';
import 'dart:typed_data';

import '../models/cloud_session.dart';
import '../models/poem.dart';
import '../repositories/poem_repository.dart';
import 'firebase_api.dart';
import 'pdf_service.dart';
import 'poem_parser.dart';

/// Brings the poems of this device and of the cloud to the same state.
///
/// For each poem the newer change wins, a deletion included.
class PoemSync {
  PoemSync({
    required this._api,
    required this._repository,
    required this._pdf,
    this._parser = const PoemParser(),
  });

  /// A cloud document holds a little over one million bytes.
  static const int _largestPdf = 1000000;

  final FirebaseApi _api;
  final PoemRepository _repository;
  final PdfService _pdf;
  final PoemParser _parser;

  /// Returns true when the poems on this device changed.
  Future<bool> run(CloudSession session) async {
    final remote = <String, CloudRecord>{
      for (final record in await _api.poems(session)) record.id: record,
    };
    final local = <String, Poem>{
      for (final poem in await _repository.loadAll()) poem.id: poem,
    };
    final deletions = await _repository.loadDeletions();

    for (final poem in local.values) {
      final other = remote[poem.id];
      if (other == null || poem.updatedAt > other.updatedAt) {
        await _upload(session, poem);
      }
    }
    for (final MapEntry(key: id, value: deletedAt) in deletions.entries) {
      final other = remote[id];
      if (local.containsKey(id) || other == null) continue;
      if (deletedAt > other.updatedAt) {
        await _api.deletePdf(session, id);
        await _api.putPoem(session, CloudRecord(id: id, updatedAt: deletedAt));
      }
    }

    return _repository.merge(<PoemChange>[
      for (final record in remote.values)
        if (record.updatedAt >
            (local[record.id]?.updatedAt ?? deletions[record.id] ?? -1))
          ?_change(record),
    ]);
  }

  /// Sends the PDF first: if it fails, the poem is sent again next time.
  Future<void> _upload(CloudSession session, Poem poem) async {
    final pdf = await _document(poem);
    if (pdf != null && pdf.length <= _largestPdf) {
      await _api.putPdf(session, poem.id, pdf, poem.updatedAt);
    } else {
      await _api.deletePdf(session, poem.id);
    }
    await _api.putPoem(
      session,
      CloudRecord(
        id: poem.id,
        updatedAt: poem.updatedAt,
        data: jsonEncode(poem.toJson()),
      ),
    );
  }

  /// The poem's PDF, or null while it cannot be exported.
  Future<Uint8List?> _document(Poem poem) async {
    if (!_parser.parse(poem.sourceText).canExport) return null;
    try {
      return await _pdf.build(poem);
    } on Exception {
      // The poem itself must still reach the cloud.
      return null;
    }
  }

  static PoemChange? _change(CloudRecord record) {
    final data = record.data;
    if (data == null) {
      return PoemChange(id: record.id, updatedAt: record.updatedAt);
    }
    try {
      final poem = Poem.fromJson(jsonDecode(data) as Map<String, dynamic>);
      if (poem.id != record.id) return null;
      return PoemChange(
        id: record.id,
        updatedAt: record.updatedAt,
        poem: poem.stamped(record.updatedAt),
      );
    } on FormatException {
      return null;
    } on TypeError {
      // A record this version cannot read is left alone.
      return null;
    }
  }
}
