import 'package:flutter_test/flutter_test.dart';
import 'package:together/src/hangouts/domain/hangout_rules.dart';

import 'helpers.dart';

Matcher throwsMembership(MembershipError error) => throwsA(
      isA<MembershipException>().having((e) => e.error, 'error', error),
    );

void main() {
  group('join', () {
    test('adds the user and takes one spot', () {
      final before = hangout(maxPeople: 4, attendees: {'host'});

      final after = HangoutRules.join(before, 'me', now);

      expect(after.hasJoined('me'), isTrue);
      expect(after.spotsLeft, 2);
      expect(before.spotsLeft, 3, reason: 'the original is not mutated');
    });

    test('can take the last spot, which makes it full', () {
      final after = HangoutRules.join(
        hangout(maxPeople: 2, attendees: {'host'}),
        'me',
        now,
      );

      expect(after.spotsLeft, 0);
      expect(after.isFull, isTrue);
    });

    test('refuses a full hangout', () {
      final full = hangout(maxPeople: 2, attendees: {'host', 'a'});

      expect(
        () => HangoutRules.join(full, 'me', now),
        throwsMembership(MembershipError.full),
      );
    });

    test('refuses joining twice', () {
      final joined = hangout(attendees: {'host', 'me'});

      expect(
        () => HangoutRules.join(joined, 'me', now),
        throwsMembership(MembershipError.alreadyJoined),
      );
    });

    test('refuses a hangout that has started', () {
      final started = hangout(startsIn: const Duration(minutes: -1));

      expect(
        () => HangoutRules.join(started, 'me', now),
        throwsMembership(MembershipError.alreadyStarted),
      );
    });

    test('the refusal carries the hangout it saw', () {
      final full = hangout(maxPeople: 2, attendees: {'host', 'a'});

      try {
        HangoutRules.join(full, 'me', now);
        fail('expected a MembershipException');
      } on MembershipException catch (e) {
        expect(e.latest, same(full));
      }
    });
  });

  group('leave', () {
    test('removes the user and frees a spot', () {
      final after = HangoutRules.leave(
        hangout(maxPeople: 2, attendees: {'host', 'me'}),
        'me',
      );

      expect(after.hasJoined('me'), isFalse);
      expect(after.spotsLeft, 1);
    });

    test('refuses someone who has not joined', () {
      expect(
        () => HangoutRules.leave(hangout(), 'me'),
        throwsMembership(MembershipError.notJoined),
      );
    });

    test('refuses the host', () {
      expect(
        () => HangoutRules.leave(hangout(attendees: {'host'}), 'host'),
        throwsMembership(MembershipError.hostCannotLeave),
      );
    });
  });

  test('spots left never goes below zero', () {
    // Possible if the host lowers capacity later; it must not show "-1".
    expect(hangout(maxPeople: 2, attendees: {'host', 'a', 'b'}).spotsLeft, 0);
  });

  group('feed window', () {
    test('includes what starts in the next 6 hours only', () {
      bool inFeed(Duration d) =>
          HangoutRules.isInFeedWindow(hangout(startsIn: d), now);

      expect(inFeed(const Duration(minutes: 10)), isTrue);
      expect(inFeed(const Duration(hours: 6)), isTrue);
      expect(inFeed(const Duration(hours: 6, minutes: 1)), isFalse);
      expect(inFeed(Duration.zero), isFalse);
      expect(inFeed(const Duration(minutes: -5)), isFalse);
    });
  });
}
