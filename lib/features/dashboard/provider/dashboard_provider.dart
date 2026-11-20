import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/magang_api.dart';

class DashboardState {
  const DashboardState({this.data, this.isLoading = false, this.error});
  final Map<String, dynamic>? data;
  final bool isLoading;
  final String? error;

  String? get state        => data?['state'] as String?;
  Map<String, dynamic>? get student    => data?['student']   as Map<String, dynamic>?;
  Map<String, dynamic>? get placement  => data?['placement'] as Map<String, dynamic>?;
  List get announcements => (data?['announcements'] as List?) ?? [];

  Map<String, dynamic>? get stats => placement?['stats'] as Map<String, dynamic>?;
  int get hadirCount    => (stats?['hadir']    as num?)?.toInt() ?? 0;
  int get izinCount     => (stats?['izin']     as num?)?.toInt() ?? 0;
  int get progressPct   => (stats?['progress'] as num?)?.toInt() ?? 0;

  String? get ticketApiUrl {
    final url = (placement?['company'] as Map?)?['ticket_api_url'] as String?;
    final trimmed = url?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  DashboardNotifier(this._api) : super(const DashboardState());
  final MagangApi _api;

  Future<void> load() async {
    state = const DashboardState(isLoading: true);
    try {
      final resp = await _api.getDashboard();
      state = DashboardState(data: resp['data'] as Map<String, dynamic>?);
    } catch (e) {
      state = DashboardState(error: 'Gagal memuat dashboard.');
    }
  }
}

final dashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier(ref.read(magangApiProvider));
});
