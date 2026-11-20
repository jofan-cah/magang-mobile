import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/belast_api.dart';
import '../../../core/env.dart';
import '../../auth/provider/auth_provider.dart';
import '../../dashboard/provider/dashboard_provider.dart';

final todayTicketsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final auth = ref.watch(authProvider);
  final nisn = auth.userNisn;
  if (nisn == null || nisn.isEmpty) return [];

  // Ambil URL dari placement company, fallback ke belast default
  final dashboard = ref.watch(dashboardProvider);
  final apiUrl    = dashboard.ticketApiUrl ?? Env.belastUrl;

  return ref.read(ticketApiProvider(apiUrl)).getTodayTickets(
    nisn,
    name: auth.userName,
  );
});
