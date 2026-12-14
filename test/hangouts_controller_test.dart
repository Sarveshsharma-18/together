import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:together/src/core/providers.dart';
import 'package:together/src/hangouts/application/feed_provider.dart';
import 'package:together/src/hangouts/application/hangouts_controller.dart';
import 'package:together/src/hangouts/domain/hangout.dart';
import 'package:together/src/hangouts/domain/hangout_rules.dart';

import 'helpers.dart';

void main() {
  late FakeHangoutRepository repo;
  late ProviderContainer container;

  Future<HangoutsController> setUpWith(List<Hangout> hangouts) async {
    repo = FakeHangoutRepository(hangouts);
    container = ProviderContainer.test(
      overrides: [
        hangoutRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => now),
        currentUserIdProvider.overrideWithValue('me'),
      ],
    );
    await container.read(hangoutsControllerProvider.future);
    return container.read(hangoutsControllerProvider.notifier);
  }

  Hangout current(String id) => container
      .read(hangoutsControllerProvider)
      .requireValue
      .firstWhere((h) => h.id == id);

  test('join updates spots left before the repository answers', () async {
    final controller = await setUpWith([hangout(maxPeople: 4)]);
    repo.gate = Completer();

    final pending = controller.join('h1');

    expect(current('h1').spotsLeft, 2);
    expect(current('h1').hasJoined('me'), isTrue);

    repo.gate!.complete();
    expect(await pending, isNull);
    expect(current('h1').spotsLeft, 2);
    expect(repo.server['h1']!.hasJoined('me'), isTrue);
  });

  test('leave frees the spot right away', () async {
    final controller =
        await setUpWith([hangout(maxPeople: 2, attendees: {'host', 'me'})]);

    expect(await controller.leave('h1'), isNull);

    expect(current('h1').spotsLeft, 1);
    expect(current('h1').hasJoined('me'), isFalse);
  });

  test('a full hangout is refused without calling the repository', () async {
    final controller =
        await setUpWith([hangout(maxPeople: 2, attendees: {'host', 'a'})]);

    expect(await controller.join('h1'), MembershipError.full);

    expect(repo.joinCalls, 0);
    expect(current('h1').hasJoined('me'), isFalse);
  });

  test('if someone else took the last spot first, shows the real state',
      () async {
    final controller =
        await setUpWith([hangout(maxPeople: 2, attendees: {'host'})]);
    // Another student joins on the server after this device loaded the feed.
    repo.server['h1'] = HangoutRules.join(repo.server['h1']!, 'rival', now);

    final error = await controller.join('h1');

    expect(error, MembershipError.full);
    expect(current('h1').hasJoined('me'), isFalse);
    expect(current('h1').hasJoined('rival'), isTrue);
    expect(current('h1').isFull, isTrue);
  });

  test('rolls back when the repository fails', () async {
    final controller = await setUpWith([hangout(maxPeople: 4)]);
    repo.failWith = Exception('offline');

    expect(await controller.join('h1'), MembershipError.unavailable);

    expect(current('h1').hasJoined('me'), isFalse);
    expect(current('h1').spotsLeft, 3);
  });

  test('a second tap while the first is in flight is ignored', () async {
    final controller = await setUpWith([hangout(maxPeople: 4)]);
    repo.gate = Completer();

    final first = controller.join('h1');
    final second = controller.join('h1');
    repo.gate!.complete();
    await Future.wait([first, second]);

    expect(repo.joinCalls, 1);
    expect(current('h1').spotsLeft, 2);
  });

  test('the feed reflects a join without being told', () async {
    final controller = await setUpWith([hangout(maxPeople: 4)]);
    final sub = container.listen(feedViewProvider, (_, _) {});

    await controller.join('h1');

    expect(sub.read().requireValue.upcoming.single.spotsLeft, 2);
  });
}
