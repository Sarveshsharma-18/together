import 'dart:async';

import 'package:together/src/hangouts/data/hangout_repository.dart';
import 'package:together/src/hangouts/domain/hangout.dart';
import 'package:together/src/hangouts/domain/hangout_rules.dart';

final now = DateTime(2026, 12, 14, 16, 0);

Hangout hangout({
  String id = 'h1',
  int maxPeople = 4,
  Set<String> attendees = const {'host'},
  String hostId = 'host',
  Duration startsIn = const Duration(minutes: 30),
  HangoutCategory category = HangoutCategory.other,
}) =>
    Hangout(
      id: id,
      title: 'Chai',
      place: 'Canteen',
      startsAt: now.add(startsIn),
      maxPeople: maxPeople,
      hostId: hostId,
      attendeeIds: attendees,
      category: category,
    );

/// An in-memory repository the test controls: it can hold a request open
/// (to look at the optimistic state), or act on a different server state
/// (to simulate someone else taking the last spot first).
class FakeHangoutRepository implements HangoutRepository {
  FakeHangoutRepository(List<Hangout> hangouts)
      : server = {for (final h in hangouts) h.id: h};

  final Map<String, Hangout> server;
  Completer<void>? gate;
  Object? failWith;
  int joinCalls = 0;

  @override
  Future<List<Hangout>> fetchAll() async => server.values.toList();

  @override
  Future<Hangout> create(HangoutDraft draft, {required String hostId}) async {
    final h = Hangout(
      id: 'new',
      title: draft.title,
      place: draft.place,
      startsAt: draft.startsAt,
      maxPeople: draft.maxPeople,
      hostId: hostId,
      attendeeIds: {hostId},
      category: draft.category,
    );
    return server[h.id] = h;
  }

  @override
  Future<Hangout> join(String id, String userId) {
    joinCalls++;
    return _apply(id, (h) => HangoutRules.join(h, userId, now));
  }

  @override
  Future<Hangout> leave(String id, String userId) =>
      _apply(id, (h) => HangoutRules.leave(h, userId));

  Future<Hangout> _apply(String id, Hangout Function(Hangout) change) async {
    await gate?.future;
    if (failWith case final e?) throw e;
    return server[id] = change(server[id]!);
  }
}
