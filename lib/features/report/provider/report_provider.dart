import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/magang_api.dart';
import '../../../shared/models/report.dart';

class ReportState {
  const ReportState({this.items = const [], this.isLoading = false, this.error});
  final List<MagangReport> items;
  final bool isLoading;
  final String? error;
}

class ReportNotifier extends StateNotifier<ReportState> {
  ReportNotifier(this._api) : super(const ReportState());
  final MagangApi _api;

  Future<void> load({String? status}) async {
    state = const ReportState(isLoading: true);
    try {
      final resp = await _api.getMyReports(status: status);
      final list = (resp['data'] as List? ?? [])
          .map((e) => MagangReport.fromJson(e as Map<String, dynamic>))
          .toList();
      state = ReportState(items: list);
    } catch (_) {
      state = const ReportState(error: 'Gagal memuat laporan.');
    }
  }
}

final reportProvider =
    StateNotifierProvider<ReportNotifier, ReportState>((ref) {
  return ReportNotifier(ref.read(magangApiProvider));
});
