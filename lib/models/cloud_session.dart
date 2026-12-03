/// This phone's place in the cloud: the code its poems live under, and the
/// anonymous token Firebase asks for. Nothing identifies a person.
class CloudSession {
  const CloudSession({
    required this.code,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  /// A code that has not reached the cloud yet.
  factory CloudSession.offline(String code) => CloudSession(
    code: code,
    idToken: '',
    refreshToken: '',
    expiresAt: DateTime.fromMillisecondsSinceEpoch(0),
  );

  factory CloudSession.fromJson(Map<String, dynamic> json) => CloudSession(
    code: json['code'] as String,
    idToken: json['idToken'] as String,
    refreshToken: json['refreshToken'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
  );

  final String code;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool get hasToken => refreshToken.isNotEmpty;

  bool expiresWithin(Duration margin, DateTime now) =>
      expiresAt.difference(now) < margin;

  CloudSession withCode(String code) => CloudSession(
    code: code,
    idToken: idToken,
    refreshToken: refreshToken,
    expiresAt: expiresAt,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'code': code,
    'idToken': idToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt.toIso8601String(),
  };
}
