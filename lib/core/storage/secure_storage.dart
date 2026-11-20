import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _tokenKey = 'access_token';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
  Future<String?> getToken()           => _storage.read(key: _tokenKey);
  Future<void> clearToken()            => _storage.delete(key: _tokenKey);
  Future<void> clearAll()              => _storage.deleteAll();
}

final secureStorageProvider = Provider<SecureStorageService>((_) => SecureStorageService());
