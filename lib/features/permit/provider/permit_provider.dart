import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/magang_api.dart';
import '../../../shared/models/permit.dart';

class PermitState {
  const PermitState({this.items = const [], this.isLoading = false, this.error});
  final List<MagangPermit> items;
  final bool isLoading;
  final String? error;
}

class PermitNotifier extends StateNotifier<PermitState> {
  PermitNotifier(this._api) : super(const PermitState());
  final MagangApi _api;

  Future<void> load({String? status}) async {
    state = const PermitState(isLoading: true);
    try {
      final resp = await _api.getMyPermits(status: status);
      final list = (resp['data'] as List? ?? [])
          .map((e) => MagangPermit.fromJson(e as Map<String, dynamic>))
          .toList();
      state = PermitState(items: list);
    } catch (_) {
      state = const PermitState(error: 'Gagal memuat data ijin.');
    }
  }
}

final permitProvider =
    StateNotifierProvider<PermitNotifier, PermitState>((ref) {
  return PermitNotifier(ref.read(magangApiProvider));
});
