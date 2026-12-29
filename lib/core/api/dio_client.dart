import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app_version.dart';
import '../env.dart';
import '../storage/secure_storage.dart';

Dio buildDio(SecureStorageService storage) {
  final dio = Dio(BaseOptions(
    baseUrl: Env.apiUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'Accept': 'application/json',
      'X-App-Version': AppVersion.version,
      'X-App-Build': '${AppVersion.buildNumber}',
      'X-App-Platform': Platform.isIOS ? 'ios' : 'android',
    },
  ));

  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      requestHeader: false,
      responseHeader: false,
      logPrint: (o) => debugPrint('[API] $o'),
    ));
  }

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await storage.getToken();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    },
    onError: (error, handler) async {
      if (error.response?.statusCode == 401) await storage.clearToken();
      handler.next(error);
    },
  ));

  return dio;
}

final dioProvider = Provider<Dio>((ref) => buildDio(ref.read(secureStorageProvider)));
