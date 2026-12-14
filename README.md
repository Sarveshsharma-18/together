# Together: join a hangout

A Flutter take-home for PRAiGO. College students see the hangouts starting on
campus in the next few hours, like chai in 20 minutes, a pickup game or a study
session. They can join with one tap or start their own.

<p align="center">
  <img src="docs/demo.gif" width="320" alt="Demo: browse the feed, join, filter by type, see who's going, leave, and start a hangout">
</p>

<p align="center">
  <a href="docs/demo.mp4"><b>Full-quality video (MP4, 71 s)</b></a>
</p>

## What it does

- **Feed** of hangouts in the next 6 hours, split into *Starting soon* and
  *Later today*. Each card shows the title, place, start time and spots left,
  plus a capacity bar and who's going.
- **Join and leave** with one tap. Spots left update right away, and nobody
  can join a full hangout.
- **Filter by type** (Chai & coffee, Sports, Study, Food, Music & movies,
  Outdoors, Other). The filter bar stays pinned while you scroll.
- **Next up**: a banner with a live countdown to your next hangout, or to the
  next one on campus if you haven't joined any. Tap it to open the details.
- **Details** for any hangout: a second-by-second countdown, spots left, who's
  going (name, course, year, host) and the open spots.
- **Create** a hangout with title, place, type, start time and maximum number
  of people, with a live preview of the card. The type is suggested from the
  title.
- Light and dark themes, following the phone's setting.

## Run it

Requires Flutter 3.38+ (Dart 3.10).

```bash
flutter pub get
flutter run            # pick Chrome, an emulator or a device
flutter test           # 36 tests
```

You don't need a backend or any keys. Hangouts are saved on the device with
`shared_preferences`. Whenever nothing is coming up, sample hangouts from other
students are added, so the feed is never empty in a demo. Student profiles are
sample data too. A 300 ms fake delay on saving makes the instant update on
Join visible.

## How it's built

```
lib/src/
  theme.dart                         colours, type, light and dark themes
  core/providers.dart                clock, current time, current user, prefs
  people/person.dart                 sample student profiles for "who's going"
  hangouts/
    domain/                          pure Dart: no Flutter, no Riverpod
      hangout.dart                   model: spotsLeft, isFull, hasJoined
      hangout_category.dart          types, and a guess from the title
      hangout_rules.dart             join/leave rules, feed window, validation
    data/
      hangout_repository.dart        interface: the source of truth
      local_hangout_repository.dart  shared_preferences implementation
      seed_hangouts.dart             sample data
    application/                     Riverpod state
      hangouts_controller.dart       AsyncNotifier: create, join, leave
      feed_provider.dart             what the feed shows: window, filter, next up
    presentation/                    screens and widgets
```

**State.** `hangoutsControllerProvider`, an `AsyncNotifier`, holds every
hangout. `feedViewProvider` works out what the feed shows from three inputs:
the hangouts, the type filter, and `nowProvider`, which ticks every 30 seconds.
It does this with a pure function, `buildFeedView`. So a join on the details
screen shows up on the feed, and a hangout drops out of the feed when it
starts, with no extra wiring. The details screen follows its hangout through
`hangoutByIdProvider`. Only the countdown widgets update every second.

**Join and leave.** The rules live in one place, `HangoutRules`, as pure
functions. A join runs them twice:

1. **On the device**, for an optimistic update: spots left change on tap. If
   the rules refuse, for example because the hangout is full, nothing is sent.
2. **In the repository**, which is the source of truth. If it refuses because
   someone else took the last spot first, it returns the hangout as it really
   is, and the card shows that with a message. If the call fails, the card goes
   back to how it was.

A second tap on the same card while a request is in flight is ignored. A full
hangout is refused at three layers: the disabled button, the controller and the
repository.

**Supabase.** Not built. `HangoutRepository` is where it would plug in. A
Supabase version would make `join` a Postgres function that locks the hangout
row, checks the count and adds the member in one transaction, so two people
can never both get the last spot. Realtime updates on the members table would
then push other people's joins into the controller.

## Tests

36 tests in `test/`:

- `hangout_rules_test.dart`: join, leave, full, already joined, already
  started, host can't leave, feed window.
- `hangouts_controller_test.dart`:
  - spots update before the repository answers
  - a full hangout never reaches the repository
  - losing the race for the last spot shows the real state
  - rollback when saving fails
  - double tap
- `local_hangout_repository_test.dart`: joins are still there after a restart,
  no overfilling, the host is the first attendee.
- `feed_filters_test.dart`:
  - the type filter
  - which hangout gets the countdown: yours first, ignores the filter, follows
    a join
  - type guessing
  - countdown format
- `feed_screen_test.dart`:
  - Join and Leave on a card
  - opening a card, seeing who's going and joining from there
  - filter chips
  - the next-up banner

## Screenshots

<p>
  <img src="docs/feed.png" width="200" alt="Feed">
  <img src="docs/details.png" width="200" alt="Hangout details: countdown and who's going">
  <img src="docs/filter.png" width="200" alt="Feed filtered by type">
  <img src="docs/create.png" width="200" alt="Start a hangout, with live preview">
  <img src="docs/feed_dark.png" width="200" alt="Feed in dark mode">
</p>

## Product note

**Who the first screen is for.** A student with a gap between classes, or a
free evening, who would rather do something with people than scroll alone. They
open the app to answer one question: what can I walk into in the next few
hours? So the feed shows only that, soonest first. Each card shows the three
things that decide it: where, when, and whether there's room. Joining takes one
tap.

**Left out on purpose:** sign-in and real profiles, chat, maps, notifications,
editing or cancelling a hangout, and anything more than 6 hours out. Each is
useful later, but none is needed to test whether students will post and join
spontaneous plans. A planning-ahead calendar would compete with the core idea
that it's happening soon.

**The number to watch in week one: the share of hangouts that get at least one
person to join before they start.** This is a two-sided product. A host who
posts "chai in 20" and gets nobody won't post again, and a feed of empty
hangouts makes joiners leave too. Downloads and posts can look healthy while
this number is low. That would mean the campus doesn't yet have enough people
in the app at the same time. If it's low, the fix is to concentrate the launch
on one hostel or one department, not to add features.

**The biggest risk: no-shows.** Joining costs one tap, so people join "maybe"
plans and don't come. The host waits at the tapri alone, the spot was held from
someone who would have come, and trust in every "3 going" drops.

**One change:** 15 minutes before the start, ask each person who joined to
confirm with one tap ("Still coming?"). Anyone who doesn't confirm by the start
is removed, and their spot reopens for others. Later, a visible "shows up"
record on profiles would make reliability matter socially. Safety is close
behind: before a real launch, sign-in should be limited to verified college
email addresses.
