import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/jwt_decoder.dart';
import '../models/auth_state.dart';

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._api, this._storage) : super(const AuthState());

  final MagangApi _api;
  final SecureStorageService _storage;

  Future<void> checkAuth() async {
    final token = await _storage.getToken();
    if (token == null) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }
    if (isTokenExpired(token)) {
      await _storage.clearToken();
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }
    _setFromToken(token);

    // Fallback: kalau nisn tidak ada di JWT (token lama), fetch dari API
    if (state.userNisn == null || state.userNisn!.isEmpty) {
      await _fetchAndPatchNisn();
    }
  }

  // identifier = email atau NISN
  Future<String?> login(String identifier, String password) async {
    try {
      final resp = await _api.login(identifier: identifier, password: password);
      final data = resp['data'] as Map<String, dynamic>;
      final token = data['token'] as String;
      await _storage.saveToken(token);
      _setFromToken(token);

      // Fallback: kalau nisn tidak ada di JWT (token lama), fetch dari API
      if (state.userNisn == null || state.userNisn!.isEmpty) {
        await _fetchAndPatchNisn();
      }
      return null;
    } on DioException catch (e) {
      final msg = _parseError(e);
      state = state.copyWith(status: AuthStatus.unauthenticated, error: msg);
      return msg;
    } catch (_) {
      const msg = 'Terjadi kesalahan. Coba lagi.';
      state = state.copyWith(status: AuthStatus.unauthenticated, error: msg);
      return msg;
    }
  }

  Future<void> logout() async {
    await _storage.clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void _setFromToken(String token) {
    final claims = decodeJwtPayload(token);
    state = state.copyWith(
      status:    AuthStatus.authenticated,
      userName:  claims['name']  as String?,
      userEmail: claims['email'] as String?,
      userNisn:  claims['nisn']  as String?,
      clearError: true,
    );
  }

  Future<void> _fetchAndPatchNisn() async {
    try {
      final resp   = await _api.me();
      final student = (resp['data'] as Map<String, dynamic>?) ?? {};
      final nisn   = student['nisn'] as String?;
      if (nisn != null && nisn.isNotEmpty) {
        state = state.copyWith(userNisn: nisn);
      }
    } catch (_) {
      // Gagal fetch tidak masalah — fitur ticket saja yang tidak tampil
    }
  }

  String _parseError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Koneksi timeout. Periksa jaringan kamu.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Tidak dapat terhubung ke server.';
    }
    final data = e.response?.data;
    if (data is Map && data['message'] != null) return data['message'] as String;
    if (e.response?.statusCode == 401) return 'Email/NISN atau password salah.';
    return 'Terjadi kesalahan. Coba lagi.';
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(magangApiProvider), ref.read(secureStorageProvider));
});
