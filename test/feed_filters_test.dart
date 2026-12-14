import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:together/src/core/providers.dart';
import 'package:together/src/hangouts/application/feed_provider.dart';
import 'package:together/src/hangouts/application/hangouts_controller.dart';
import 'package:together/src/hangouts/domain/hangout.dart';
import 'package:together/src/hangouts/presentation/time_format.dart';

import 'helpers.dart';

void main() {
  Future<ProviderContainer> containerWith(List<Hangout> hangouts) async {
    final container = ProviderContainer.test(
      overrides: [
        hangoutRepositoryProvider
            .overrideWithValue(FakeHangoutRepository(hangouts)),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    await container.read(hangoutsControllerProvider.future);
    return container;
  }

  List<String> ids(List<Hangout> list) => [for (final h in list) h.id];

  group('type filter', () {
    test('shows only the chosen type, and toggles back to all', () async {
      final c = await containerWith([
        hangout(id: 'chai', category: HangoutCategory.chai),
        hangout(id: 'football', category: HangoutCategory.sports),
        hangout(id: 'cricket', category: HangoutCategory.sports),
      ]);
      final filter = c.read(categoryFilterProvider.notifier);

      filter.toggle(HangoutCategory.sports);
      expect(c.read(feedViewProvider).requireValue.countOf(HangoutCategory.sports), 2);
      expect(ids(c.read(feedViewProvider).requireValue.visible),
          unorderedEquals(['football', 'cricket']));

      filter.toggle(HangoutCategory.sports);
      expect(c.read(feedViewProvider).requireValue.visible, hasLength(3));
    });

    test('a type with no hangouts gives an empty list', () async {
      final c = await containerWith([hangout(category: HangoutCategory.chai)]);

      c.read(categoryFilterProvider.notifier).toggle(HangoutCategory.music);

      expect(c.read(feedViewProvider).requireValue.visible, isEmpty);
    });
  });

  group('next up', () {
    test('is your own next hangout when you have one', () async {
      final c = await containerWith([
        hangout(id: 'soonest', startsIn: const Duration(minutes: 10)),
        hangout(
          id: 'mine',
          attendees: {'host', 'me'},
          startsIn: const Duration(hours: 2),
        ),
      ]);

      final view = c.read(feedViewProvider).requireValue;
      expect(view.nextUp?.id, 'mine');
      expect(view.nextUpIsMine, isTrue);
    });

    test('otherwise the soonest on campus', () async {
      final c = await containerWith([
        hangout(id: 'later', startsIn: const Duration(hours: 2)),
        hangout(id: 'soonest', startsIn: const Duration(minutes: 10)),
      ]);

      final view = c.read(feedViewProvider).requireValue;
      expect(view.nextUp?.id, 'soonest');
      expect(view.nextUpIsMine, isFalse);
    });

    test('ignores the type filter', () async {
      final c = await containerWith([
        hangout(id: 'chai', category: HangoutCategory.chai),
      ]);
      c.read(categoryFilterProvider.notifier).toggle(HangoutCategory.study);

      expect(c.read(feedViewProvider).requireValue.nextUp?.id, 'chai');
    });

    test('follows a join', () async {
      final c = await containerWith([
        hangout(id: 'a', startsIn: const Duration(minutes: 10)),
        hangout(id: 'b', startsIn: const Duration(hours: 1)),
      ]);

      await c.read(hangoutsControllerProvider.notifier).join('b');

      expect(c.read(feedViewProvider).requireValue.nextUp?.id, 'b');
    });
  });

  group('category', () {
    test('is guessed from the title', () {
      expect(HangoutCategory.guess('Chai at the tapri'), HangoutCategory.chai);
      expect(HangoutCategory.guess('Pickup CRICKET'), HangoutCategory.sports);
      expect(HangoutCategory.guess('DSA revision'), HangoutCategory.study);
      expect(HangoutCategory.guess('Board games?'), HangoutCategory.sports);
      expect(HangoutCategory.guess('Hang out'), HangoutCategory.other);
    });

    test('round-trips through JSON, and old saves get a guess', () {
      final h = hangout(category: HangoutCategory.music);
      expect(Hangout.fromJson(h.toJson()).category, HangoutCategory.music);

      final old = h.toJson()..remove('category');
      // The helper's title is "Chai".
      expect(Hangout.fromJson(old).category, HangoutCategory.chai);
    });
  });

  test('countdown clock format', () {
    expect(countdownClock(const Duration(minutes: 19, seconds: 42)), '19:42');
    expect(countdownClock(const Duration(seconds: 5)), '00:05');
    expect(
      countdownClock(const Duration(hours: 1, minutes: 5, seconds: 12)),
      '1:05:12',
    );
  });
}
