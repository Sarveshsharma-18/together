import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:together/src/hangouts/data/local_hangout_repository.dart';
import 'package:together/src/hangouts/domain/hangout.dart';
import 'package:together/src/hangouts/domain/hangout_rules.dart';

import 'helpers.dart';

void main() {
  Future<LocalHangoutRepository> repoWith(List<Hangout> stored) async {
    SharedPreferences.setMockInitialValues({
      LocalHangoutRepository.storageKey:
          jsonEncode(stored.map((h) => h.toJson()).toList()),
    });
    return LocalHangoutRepository(
      prefs: await SharedPreferences.getInstance(),
      clock: () => now,
    );
  }

  test('a join is saved and survives a restart', () async {
    final repo = await repoWith([hangout(maxPeople: 3)]);

    await repo.join('h1', 'me');

    final restarted = LocalHangoutRepository(
      prefs: await SharedPreferences.getInstance(),
      clock: () => now,
    );
    final saved = (await restarted.fetchAll()).single;
    expect(saved.hasJoined('me'), isTrue);
    expect(saved.spotsLeft, 1);
  });

  test('refuses to overfill, and reports the stored hangout', () async {
    final repo =
        await repoWith([hangout(maxPeople: 2, attendees: {'host', 'a'})]);

    await expectLater(
      repo.join('h1', 'me'),
      throwsA(isA<MembershipException>()
          .having((e) => e.error, 'error', MembershipError.full)
          .having((e) => e.latest?.attendeeIds, 'latest', {'host', 'a'})),
    );
  });

  test('the host is the first attendee of a new hangout', () async {
    final repo = await repoWith([hangout()]);

    final created = await repo.create(
      HangoutDraft(
        title: '  Study group ',
        place: 'Library',
        startsAt: now.add(const Duration(hours: 1)),
        maxPeople: 5,
      ),
      hostId: 'me',
    );

    expect(created.title, 'Study group');
    expect(created.attendeeIds, {'me'});
    expect(created.spotsLeft, 4);
  });

  test('refuses an invalid draft', () async {
    final repo = await repoWith([hangout()]);

    expect(
      () => repo.create(
        HangoutDraft(title: '', place: 'x', startsAt: now, maxPeople: 1),
        hostId: 'me',
      ),
      throwsArgumentError,
    );
  });
}
