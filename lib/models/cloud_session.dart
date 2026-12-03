/// The token of an anonymous Firebase account. Nothing identifies a person.
class CloudSession {
  const CloudSession({
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  factory CloudSession.fromJson(Map<String, dynamic> json) => CloudSession(
    idToken: json['idToken'] as String,
    refreshToken: json['refreshToken'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
  );

  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool expiresWithin(Duration margin, DateTime now) =>
      expiresAt.difference(now) < margin;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'idToken': idToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt.toIso8601String(),
  };
}
