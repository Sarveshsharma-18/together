import 'hangout.dart';

/// The business rules for hangouts, as pure functions.
///
/// They hold no state and do no I/O, so the same code can run for the
/// optimistic update on the device and inside the repository (the source of
/// truth), and they are easy to test.
abstract final class HangoutRules {
  /// The feed only shows what starts within this window.
  static const feedWindow = Duration(hours: 6);

  /// Hangouts must start a little in the future so people can get there.
  static const minLeadTime = Duration(minutes: 5);

  static const minPeople = 2;
  static const maxPeople = 20;
  static const maxTitleLength = 60;
  static const maxPlaceLength = 60;

  /// Adds [userId] to [hangout], or throws [MembershipException].
  static Hangout join(Hangout hangout, String userId, DateTime now) {
    if (hangout.hasJoined(userId)) {
      throw MembershipException(MembershipError.alreadyJoined, hangout);
    }
    if (hangout.hasStarted(now)) {
      throw MembershipException(MembershipError.alreadyStarted, hangout);
    }
    if (hangout.isFull) {
      throw MembershipException(MembershipError.full, hangout);
    }
    return hangout.copyWith(attendeeIds: {...hangout.attendeeIds, userId});
  }

  /// Removes [userId] from [hangout], or throws [MembershipException].
  static Hangout leave(Hangout hangout, String userId) {
    if (!hangout.hasJoined(userId)) {
      throw MembershipException(MembershipError.notJoined, hangout);
    }
    if (hangout.isHostedBy(userId)) {
      throw MembershipException(MembershipError.hostCannotLeave, hangout);
    }
    return hangout.copyWith(
      attendeeIds: {...hangout.attendeeIds}..remove(userId),
    );
  }

  /// Whether [hangout] belongs in the feed at [now].
  static bool isInFeedWindow(Hangout hangout, DateTime now) =>
      hangout.startsAt.isAfter(now) &&
      !hangout.startsAt.isAfter(now.add(feedWindow));

  static String? validateTitle(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Give it a name, like "Chai at the canteen"';
    if (v.length > maxTitleLength) return 'Keep it under $maxTitleLength characters';
    return null;
  }

  static String? validatePlace(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Where should people go?';
    if (v.length > maxPlaceLength) return 'Keep it under $maxPlaceLength characters';
    return null;
  }

  static String? validateStart(DateTime startsAt, DateTime now) {
    if (startsAt.isBefore(now.add(minLeadTime))) {
      return 'Pick a time at least ${minLeadTime.inMinutes} minutes from now';
    }
    if (startsAt.isAfter(now.add(feedWindow))) {
      return 'Hangouts are for the next ${feedWindow.inHours} hours';
    }
    return null;
  }

  static String? validateMaxPeople(int value) {
    if (value < minPeople || value > maxPeople) {
      return 'Between $minPeople and $maxPeople people';
    }
    return null;
  }

  /// All problems with [draft], empty if it can be created.
  static List<String> validateDraft(HangoutDraft draft, DateTime now) => [
        validateTitle(draft.title),
        validatePlace(draft.place),
        validateStart(draft.startsAt, now),
        validateMaxPeople(draft.maxPeople),
      ].whereType<String>().toList();
}

enum MembershipError {
  full('This hangout just filled up.'),
  alreadyJoined('You are already in.'),
  notJoined('You are not in this hangout.'),
  alreadyStarted('This hangout has already started.'),
  hostCannotLeave('You are hosting this one, so you can\'t leave it.'),
  notFound('This hangout no longer exists.'),
  unavailable('Couldn\'t reach the server. Try again.');

  const MembershipError(this.message);

  /// Short, user-facing explanation.
  final String message;
}

class MembershipException implements Exception {
  const MembershipException(this.error, [this.latest]);

  final MembershipError error;

  /// The hangout as the source of truth sees it, when known, so the caller
  /// can show the real spots left instead of its own guess.
  final Hangout? latest;

  @override
  String toString() => 'MembershipException(${error.name})';
}
