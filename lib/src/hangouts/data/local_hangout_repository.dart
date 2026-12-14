import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/hangout.dart';
import '../domain/hangout_rules.dart';
import 'hangout_repository.dart';
import 'seed_hangouts.dart';

/// Keeps hangouts on the device with shared_preferences.
///
/// It applies the same [HangoutRules] a backend would, so the app behaves
/// the same way when this is swapped for a remote implementation.
class LocalHangoutRepository implements HangoutRepository {
  LocalHangoutRepository({
    required SharedPreferences prefs,
    required DateTime Function() clock,
    this.latency = Duration.zero,
  })  : _prefs = prefs,
        _clock = clock;

  static const storageKey = 'hangouts.v1';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  /// Fake network delay, so the optimistic UI is visible in the demo.
  final Duration latency;

  List<Hangout>? _cache;

  @override
  Future<List<Hangout>> fetchAll() async {
    await _delay();
    return List.unmodifiable(await _load());
  }

  @override
  Future<Hangout> create(HangoutDraft draft, {required String hostId}) async {
    await _delay();
    final problems = HangoutRules.validateDraft(draft, _clock());
    if (problems.isNotEmpty) throw ArgumentError(problems.join(' '));

    final hangout = Hangout(
      id: 'h_${_clock().microsecondsSinceEpoch}',
      title: draft.title.trim(),
      place: draft.place.trim(),
      startsAt: draft.startsAt,
      maxPeople: draft.maxPeople,
      hostId: hostId,
      attendeeIds: {hostId},
      category: draft.category,
    );
    await _save([...await _load(), hangout]);
    return hangout;
  }

  @override
  Future<Hangout> join(String hangoutId, String userId) =>
      _update(hangoutId, (h) => HangoutRules.join(h, userId, _clock()));

  @override
  Future<Hangout> leave(String hangoutId, String userId) =>
      _update(hangoutId, (h) => HangoutRules.leave(h, userId));

  Future<Hangout> _update(
    String hangoutId,
    Hangout Function(Hangout) change,
  ) async {
    await _delay();
    final all = await _load();
    final index = all.indexWhere((h) => h.id == hangoutId);
    if (index == -1) {
      throw const MembershipException(MembershipError.notFound);
    }
    // Throws MembershipException with the current hangout if refused.
    final updated = change(all[index]);
    await _save([...all]..[index] = updated);
    return updated;
  }

  Future<List<Hangout>> _load() async {
    if (_cache != null) return _cache!;
    final now = _clock();
    final raw = _prefs.getString(storageKey);
    var hangouts = raw == null
        ? <Hangout>[]
        : (jsonDecode(raw) as List)
            .map((e) => Hangout.fromJson((e as Map).cast<String, Object?>()))
            // Drop what has already happened; it never shows again.
            .where((h) => h.startsAt.isAfter(now))
            .toList();
    // Keep the demo alive: if nothing is coming up, add sample hangouts.
    if (!hangouts.any((h) => HangoutRules.isInFeedWindow(h, now))) {
      hangouts = [...hangouts, ...seedHangouts(now)];
    }
    await _save(hangouts);
    return hangouts;
  }

  Future<void> _save(List<Hangout> hangouts) async {
    _cache = hangouts;
    await _prefs.setString(
      storageKey,
      jsonEncode(hangouts.map((h) => h.toJson()).toList()),
    );
  }

  Future<void> _delay() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);
}
