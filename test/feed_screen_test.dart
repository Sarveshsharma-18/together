import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:together/src/app.dart';
import 'package:together/src/core/providers.dart';
import 'package:together/src/hangouts/application/hangouts_controller.dart';
import 'package:together/src/hangouts/domain/hangout.dart';

import 'helpers.dart';

void main() {
  Future<FakeHangoutRepository> pumpApp(WidgetTester tester) async {
    // A tall phone screen, so both cards are visible above the button.
    tester.view
      ..physicalSize = const Size(430, 2200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = FakeHangoutRepository([
      hangout(id: 'open', maxPeople: 2, attendees: {'host'}),
      hangout(
        id: 'full',
        maxPeople: 2,
        attendees: {'host', 'a'},
        startsIn: const Duration(hours: 1),
      ),
      Hangout(
        id: 'chai',
        title: 'Chai and samosa',
        place: 'Tapri near Gate 2',
        startsAt: now.add(const Duration(hours: 2)),
        maxPeople: 4,
        hostId: 'aanya',
        attendeeIds: const {'aanya', 'rohan'},
        category: HangoutCategory.chai,
      ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hangoutRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const TogetherApp(),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  Finder inCard(String id, Finder finder) => find.descendant(
        of: find.byKey(ValueKey('hangout-$id')),
        matching: finder,
      );

  testWidgets('join and leave update spots left', (tester) async {
    await pumpApp(tester);
    expect(inCard('open', find.text('1 spot left')), findsOneWidget);
    expect(inCard('open', find.text('1 of 2 going')), findsOneWidget);

    await tester.tap(inCard('open', find.text('Join')));
    await tester.pumpAndSettle();

    expect(inCard('open', find.text('Full')), findsOneWidget);
    expect(inCard('open', find.text('2 of 2 going')), findsOneWidget);
    expect(inCard('open', find.text('You\'re in')), findsOneWidget);

    await tester.tap(inCard('open', find.text('Leave')));
    await tester.pumpAndSettle();

    expect(inCard('open', find.text('1 spot left')), findsOneWidget);
    expect(inCard('open', find.text('You\'re in')), findsNothing);
  });

  testWidgets('a full hangout has a disabled button', (tester) async {
    await pumpApp(tester);

    final button = tester.widget<ButtonStyleButton>(
      inCard('full', find.byKey(const ValueKey('full'))),
    );
    expect(button.onPressed, isNull);
    expect(inCard('full', find.text('Join')), findsNothing);
  });

  testWidgets('tapping a card shows who is going, and you can join there',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(inCard('chai', find.text('Chai and samosa')));
    await tester.pumpAndSettle();

    expect(find.text('Aanya Sharma'), findsOneWidget);
    expect(find.text('Rohan Mehta'), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Open spot'), findsNWidgets(2));
    expect(find.text('STARTS IN'), findsOneWidget);
    expect(find.text('2 spots left'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('detail-join')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('person-me')), findsOneWidget);
    expect(find.text('1 spot left'), findsOneWidget);
    expect(find.text('Open spot'), findsOneWidget);

    // Back on the feed, the card shows the join too.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(inCard('chai', find.text('You\'re in')), findsOneWidget);
  });

  testWidgets('the type filter narrows the feed', (tester) async {
    await pumpApp(tester);
    expect(find.byKey(const ValueKey('hangout-open')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-chai')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('hangout-chai')), findsOneWidget);
    expect(find.byKey(const ValueKey('hangout-open')), findsNothing);
    expect(find.byKey(const ValueKey('hangout-full')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('filter-music')),
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('filter-bar')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.byKey(const ValueKey('filter-music')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter-music')));
    await tester.pumpAndSettle();
    expect(find.text('Show all'), findsOneWidget);

    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hangout-open')), findsOneWidget);
  });

  testWidgets('the next-up banner opens the soonest hangout', (tester) async {
    await pumpApp(tester);
    final banner = find.byKey(const ValueKey('next-up'));
    expect(
      find.descendant(of: banner, matching: find.text('NEXT ON CAMPUS')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: banner, matching: find.text('30:00')),
      findsOneWidget,
    );

    await tester.tap(banner);
    await tester.pumpAndSettle();

    expect(find.text('STARTS IN'), findsOneWidget);
    expect(find.text('Join hangout'), findsOneWidget);
  });
}
