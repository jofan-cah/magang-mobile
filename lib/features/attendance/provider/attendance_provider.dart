import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/magang_api.dart';
import '../../../shared/models/attendance.dart';

class AttendanceState {
  const AttendanceState({this.items = const [], this.isLoading = false, this.error});
  final List<MagangAttendance> items;
  final bool isLoading;
  final String? error;
}

class AttendanceNotifier extends StateNotifier<AttendanceState> {
  AttendanceNotifier(this._api) : super(const AttendanceState());
  final MagangApi _api;

  Future<void> load({String? month}) async {
    state = const AttendanceState(isLoading: true);
    try {
      final resp = await _api.getMyAttendance(month: month);
      final list = (resp['data'] as List? ?? [])
          .map((e) => MagangAttendance.fromJson(e as Map<String, dynamic>))
          .toList();
      state = AttendanceState(items: list);
    } catch (_) {
      state = const AttendanceState(error: 'Gagal memuat data absensi.');
    }
  }
}

final attendanceProvider =
    StateNotifierProvider<AttendanceNotifier, AttendanceState>((ref) {
  return AttendanceNotifier(ref.read(magangApiProvider));
});
