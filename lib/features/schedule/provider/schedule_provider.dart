import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/magang_api.dart';
import '../../../shared/models/schedule.dart';

class ScheduleState {
  const ScheduleState({this.items = const [], this.isLoading = false, this.error});
  final List<MagangSchedule> items;
  final bool isLoading;
  final String? error;
}

class ScheduleNotifier extends StateNotifier<ScheduleState> {
  ScheduleNotifier(this._api) : super(const ScheduleState());
  final MagangApi _api;

  Future<void> load({String? month}) async {
    state = const ScheduleState(isLoading: true);
    try {
      final resp = await _api.getMySchedule(month: month);
      final list = (resp['data'] as List? ?? [])
          .map((e) => MagangSchedule.fromJson(e as Map<String, dynamic>))
          .toList();
      state = ScheduleState(items: list);
    } catch (_) {
      state = const ScheduleState(error: 'Gagal memuat jadwal.');
    }
  }
}

final scheduleProvider =
    StateNotifierProvider<ScheduleNotifier, ScheduleState>((ref) {
  return ScheduleNotifier(ref.read(magangApiProvider));
});
