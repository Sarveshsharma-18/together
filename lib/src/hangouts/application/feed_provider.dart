import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../domain/hangout.dart';
import '../domain/hangout_rules.dart';
import 'hangouts_controller.dart';

/// Everything the feed screen shows, worked out in one place.
@immutable
class FeedView {
  const FeedView({
    required this.upcoming,
    required this.visible,
    required this.filter,
    required this.nextUp,
    required this.nextUpIsMine,
  });

  /// Hangouts in the feed window, soonest first, ignoring the filter.
  final List<Hangout> upcoming;

  /// [upcoming] narrowed to [filter].
  final List<Hangout> visible;

  final HangoutCategory? filter;

  /// What to count down to: your own next hangout if you've joined or are
  /// hosting any, otherwise the next one on campus. Ignores the filter.
  final Hangout? nextUp;
  final bool nextUpIsMine;

  int countOf(HangoutCategory category) =>
      upcoming.where((h) => h.category == category).length;
}

/// Pure, so it's easy to test without Riverpod.
FeedView buildFeedView({
  required List<Hangout> all,
  required DateTime now,
  required String me,
  required HangoutCategory? filter,
}) {
  final upcoming = all.where((h) => HangoutRules.isInFeedWindow(h, now)).toList()
    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  final mine = upcoming.where((h) => h.hasJoined(me)).firstOrNull;

  return FeedView(
    upcoming: upcoming,
    visible: filter == null
        ? upcoming
        : upcoming.where((h) => h.category == filter).toList(),
    filter: filter,
    nextUp: mine ?? upcoming.firstOrNull,
    nextUpIsMine: mine != null,
  );
}

/// The type chosen in the filter bar; null shows everything.
final categoryFilterProvider =
    NotifierProvider<CategoryFilter, HangoutCategory?>(CategoryFilter.new);

class CategoryFilter extends Notifier<HangoutCategory?> {
  @override
  HangoutCategory? build() => null;

  /// Selects [category], or clears the filter if it's already selected.
  void toggle(HangoutCategory? category) =>
      state = state == category ? null : category;
}

/// The feed screen's state, derived from [hangoutsControllerProvider], so a
/// join or leave anywhere shows up here without extra wiring.
///
/// One provider instead of a chain of derived ones on purpose: Riverpod 3
/// pauses the feed while another screen covers it, and resuming a chain of
/// derived providers during the route transition triggers a "setState during
/// build" error in flutter_riverpod 3.3.
final feedViewProvider = Provider<AsyncValue<FeedView>>((ref) {
  final now = ref.watch(nowProvider);
  final me = ref.watch(currentUserIdProvider);
  final filter = ref.watch(categoryFilterProvider);
  return ref.watch(hangoutsControllerProvider).whenData(
        (all) => buildFeedView(all: all, now: now, me: me, filter: filter),
      );
});

/// One hangout by id, kept up to date with joins and leaves.
final hangoutByIdProvider = Provider.family<Hangout?, String>((ref, id) {
  final all = ref.watch(hangoutsControllerProvider).value ?? const [];
  return all.where((h) => h.id == id).firstOrNull;
});
