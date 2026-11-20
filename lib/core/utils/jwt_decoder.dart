import 'dart:convert';

Map<String, dynamic> decodeJwtPayload(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return {};
  final payload = parts[1];
  final normalized = base64Url.normalize(payload);
  final decoded = utf8.decode(base64Url.decode(normalized));
  return json.decode(decoded) as Map<String, dynamic>;
}

bool isTokenExpired(String token) {
  final payload = decodeJwtPayload(token);
  final exp = payload['exp'];
  if (exp == null) return true;
  final expiry = DateTime.fromMillisecondsSinceEpoch((exp as int) * 1000);
  return DateTime.now().isAfter(expiry);
}
