import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../data/hangout_repository.dart';
import '../data/local_hangout_repository.dart';
import '../domain/hangout.dart';
import '../domain/hangout_rules.dart';

final hangoutRepositoryProvider = Provider<HangoutRepository>(
  (ref) => LocalHangoutRepository(
    prefs: ref.watch(sharedPreferencesProvider),
    clock: ref.watch(clockProvider),
    latency: const Duration(milliseconds: 300),
  ),
);

/// Every hangout the app knows about, and the actions that change them.
final hangoutsControllerProvider =
    AsyncNotifierProvider<HangoutsController, List<Hangout>>(
  HangoutsController.new,
);

class HangoutsController extends AsyncNotifier<List<Hangout>> {
  /// Hangouts with a join or leave on its way to the repository. A second
  /// tap on the same card is ignored until the first one settles.
  final _inFlight = <String>{};

  HangoutRepository get _repo => ref.read(hangoutRepositoryProvider);
  String get _me => ref.read(currentUserIdProvider);

  @override
  Future<List<Hangout>> build() => ref.watch(hangoutRepositoryProvider).fetchAll();

  Future<void> refresh() async {
    state = await AsyncValue.guard(_repo.fetchAll);
  }

  Future<Hangout> create(HangoutDraft draft) async {
    final created = await _repo.create(draft, hostId: _me);
    final current = state.value ?? const [];
    if (ref.mounted) state = AsyncData([...current, created]);
    return created;
  }

  /// Joins the hangout. Returns null on success, or why it failed.
  Future<MembershipError?> join(String hangoutId) => _changeMembership(
        hangoutId,
        optimistic: (h) => HangoutRules.join(h, _me, ref.read(clockProvider)()),
        confirm: () => _repo.join(hangoutId, _me),
      );

  /// Leaves the hangout. Returns null on success, or why it failed.
  Future<MembershipError?> leave(String hangoutId) => _changeMembership(
        hangoutId,
        optimistic: (h) => HangoutRules.leave(h, _me),
        confirm: () => _repo.leave(hangoutId, _me),
      );

  /// Applies [optimistic] right away so spots left update on tap, then asks
  /// the repository. If it disagrees (someone took the last spot first), the
  /// card is set to what the repository says; if it fails, it is rolled back.
  Future<MembershipError?> _changeMembership(
    String hangoutId, {
    required Hangout Function(Hangout) optimistic,
    required Future<Hangout> Function() confirm,
  }) async {
    final before = _find(hangoutId);
    if (before == null) return MembershipError.notFound;
    if (!_inFlight.add(hangoutId)) return null;

    try {
      try {
        _replace(optimistic(before));
      } on MembershipException catch (e) {
        // Refused locally, e.g. already full: nothing to send.
        return e.error;
      }

      try {
        _replace(await confirm());
        return null;
      } on MembershipException catch (e) {
        _replace(e.latest ?? before);
        return e.error;
      } catch (_) {
        _replace(before);
        return MembershipError.unavailable;
      }
    } finally {
      _inFlight.remove(hangoutId);
    }
  }

  Hangout? _find(String id) {
    for (final h in state.value ?? const <Hangout>[]) {
      if (h.id == id) return h;
    }
    return null;
  }

  void _replace(Hangout updated) {
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData([
      for (final h in current) h.id == updated.id ? updated : h,
    ]);
  }
}
