import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TicketApi {
  TicketApi(this._dio);
  final Dio _dio;

  Future<List<Map<String, dynamic>>> getTodayTickets(String nisn, {String? name}) async {
    final resp = await _dio.get(
      '/magang/tickets/today',
      queryParameters: {
        'nisn': nisn,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    final data = (resp.data as Map<String, dynamic>)['data'];
    return (data as List).cast<Map<String, dynamic>>();
  }
}

Dio _buildTicketDio(String baseUrl) {
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Accept': 'application/json'},
  ));

  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(
      requestBody: false,
      responseBody: true,
      requestHeader: false,
      responseHeader: false,
      logPrint: (o) => debugPrint('[TICKET-API] $o'),
    ));
  }

  return dio;
}

// Provider yang dibuat dinamis berdasarkan URL dari placement
final ticketApiProvider = Provider.family<TicketApi, String>(
  (_, url) => TicketApi(_buildTicketDio(url)),
);
