import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/cloud_session.dart';
import 'sync_code.dart';

/// What a build needs to reach its owner's Firebase project. All three values
/// come from outside the repository and end up inside the APK.
class CloudConfig {
  const CloudConfig({
    required this.apiKey,
    required this.projectId,
    required this.syncCode,
  });

  /// Read when the app is built, see docs/CLOUD_SETUP.md.
  static const CloudConfig fromBuild = CloudConfig(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    syncCode: String.fromEnvironment('SYNC_CODE'),
  );

  final String apiKey;
  final String projectId;

  /// The folder the poems live in, in ASCII digits.
  final String syncCode;

  bool get isSet =>
      apiKey.isNotEmpty &&
      projectId.isNotEmpty &&
      SyncCode.normalize(syncCode) == syncCode;
}

/// A request the cloud refused or never received.
class CloudException implements Exception {
  const CloudException(this.code);

  static const String network = 'NETWORK';
  static const String wrongCode = 'WRONG_CODE';

  /// Firebase's own error name, such as `EMAIL_EXISTS`.
  final String code;

  @override
  String toString() => 'CloudException: $code';
}

/// One poem as the cloud holds it. [data] is null once the poem was deleted.
class CloudRecord {
  const CloudRecord({required this.id, required this.updatedAt, this.data});

  final String id;
  final int updatedAt;

  /// The poem's JSON as a single string, so that no character of it is ever
  /// converted on the way.
  final String? data;
}

/// Firebase Authentication and Cloud Firestore through their REST interfaces,
/// which need no native setup and work on the free plan.
class FirebaseApi {
  FirebaseApi({
    required this._config,
    required this._client,
    this._clock = DateTime.now,
  });

  static const Duration _timeout = Duration(seconds: 20);
  static final RegExp _errorName = RegExp(r'^[A-Z][A-Z0-9_]+(?=$|\s|:)');

  final CloudConfig _config;
  final http.Client _client;
  final DateTime Function() _clock;

  /// Whether [typed] is the code this app was built with.
  bool opens(String typed) => SyncCode.normalize(typed) == _config.syncCode;

  /// A Firebase account with no name, address or password, made only to get a
  /// token.
  Future<CloudSession> signInAnonymously() async {
    final body = await _send(
      'POST',
      Uri.https(
        'identitytoolkit.googleapis.com',
        '/v1/accounts:signUp',
        <String, String>{'key': _config.apiKey},
      ),
      json: <String, dynamic>{'returnSecureToken': true},
    );
    return _session(
      idToken: body['idToken'],
      refreshToken: body['refreshToken'],
      lifetime: body['expiresIn'],
    );
  }

  Future<CloudSession> refresh(CloudSession session) async {
    final body = await _send(
      'POST',
      Uri.https('securetoken.googleapis.com', '/v1/token', <String, String>{
        'key': _config.apiKey,
      }),
      form: <String, String>{
        'grant_type': 'refresh_token',
        'refresh_token': session.refreshToken,
      },
    );
    return _session(
      idToken: body['id_token'],
      refreshToken: body['refresh_token'],
      lifetime: body['expires_in'],
    );
  }

  /// Every poem record under the code, deletions included.
  Future<List<CloudRecord>> poems(CloudSession session) async {
    final records = <CloudRecord>[];
    String? page;
    do {
      final body = await _send(
        'GET',
        _document(session, 'poems', <String, String>{
          'pageSize': '300',
          'pageToken': ?page,
        }),
        token: session.idToken,
      );
      for (final item in body['documents'] as List<dynamic>? ?? <dynamic>[]) {
        final record = _record(item);
        if (record != null) records.add(record);
      }
      page = body['nextPageToken'] as String?;
    } while (page != null);
    return records;
  }

  Future<void> putPoem(CloudSession session, CloudRecord record) {
    final data = record.data;
    return _put(session, 'poems/${record.id}', <String, dynamic>{
      'updatedAt': <String, String>{'integerValue': '${record.updatedAt}'},
      if (data != null)
        'data': <String, String>{'stringValue': data}
      else
        'deleted': <String, bool>{'booleanValue': true},
    });
  }

  Future<void> putPdf(
    CloudSession session,
    String id,
    List<int> bytes,
    int updatedAt,
  ) => _put(session, 'pdfs/$id', <String, dynamic>{
    'updatedAt': <String, String>{'integerValue': '$updatedAt'},
    'pdf': <String, String>{'bytesValue': base64Encode(bytes)},
  });

  Future<void> deletePdf(CloudSession session, String id) async {
    await _send(
      'DELETE',
      _document(session, 'pdfs/$id'),
      token: session.idToken,
    );
  }

  CloudSession _session({
    required Object? idToken,
    required Object? refreshToken,
    required Object? lifetime,
  }) {
    if (idToken is! String || refreshToken is! String) {
      throw const CloudException('BAD_RESPONSE');
    }
    return CloudSession(
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAt: _clock().add(
        Duration(seconds: int.tryParse('$lifetime') ?? 3600),
      ),
    );
  }

  Uri _document(
    CloudSession session,
    String path, [
    Map<String, String>? query,
  ]) => Uri.https(
    'firestore.googleapis.com',
    '/v1/projects/${_config.projectId}/databases/(default)/documents'
        '/vaults/${_config.syncCode}/$path',
    query,
  );

  Future<void> _put(
    CloudSession session,
    String path,
    Map<String, dynamic> fields,
  ) async {
    await _send(
      'PATCH',
      _document(session, path),
      token: session.idToken,
      json: <String, dynamic>{'fields': fields},
    );
  }

  static CloudRecord? _record(Object? item) {
    if (item is! Map<String, dynamic>) return null;
    final name = item['name'];
    final fields = item['fields'];
    if (name is! String || fields is! Map<String, dynamic>) return null;
    final updatedAt = int.tryParse(
      '${(fields['updatedAt'] as Map<String, dynamic>?)?['integerValue']}',
    );
    if (updatedAt == null) return null;
    return CloudRecord(
      id: name.substring(name.lastIndexOf('/') + 1),
      updatedAt: updatedAt,
      data:
          (fields['data'] as Map<String, dynamic>?)?['stringValue'] as String?,
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, {
    String? token,
    Map<String, dynamic>? json,
    Map<String, String>? form,
  }) async {
    final request = http.Request(method, uri);
    if (token != null) request.headers['authorization'] = 'Bearer $token';
    if (json != null) {
      request.headers['content-type'] = 'application/json; charset=utf-8';
      request.bodyBytes = utf8.encode(jsonEncode(json));
    }
    if (form != null) request.bodyFields = form;

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(_timeout),
      ).timeout(_timeout);
    } on TimeoutException {
      throw const CloudException(CloudException.network);
    } on http.ClientException {
      throw const CloudException(CloudException.network);
    }

    Object? body;
    try {
      final text = utf8.decode(response.bodyBytes);
      body = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    } on FormatException {
      body = null;
    }
    if (response.statusCode >= 400) {
      throw CloudException(_errorCode(body, response.statusCode));
    }
    if (body is! Map<String, dynamic>) {
      // A sign in page of a public network, for example.
      throw const CloudException(CloudException.network);
    }
    return body;
  }

  static String _errorCode(Object? body, int status) {
    final error = body is Map<String, dynamic> ? body['error'] : null;
    if (error is! Map<String, dynamic>) return 'HTTP_$status';
    final message = '${error['message']}';
    if (message.contains('API key not valid')) return 'API_KEY_INVALID';
    return _errorName.stringMatch(message) ??
        error['status'] as String? ??
        'HTTP_$status';
  }
}
