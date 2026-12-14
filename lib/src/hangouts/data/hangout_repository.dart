import '../domain/hangout.dart';

/// The source of truth for hangouts.
///
/// [join] and [leave] decide on the server side (or its local stand-in),
/// not on the device: two people can tap Join on the last spot at the same
/// moment, and only the source of truth can pick one. They throw a
/// `MembershipException` carrying the latest hangout when they refuse.
///
/// A Supabase version would implement [join] as a Postgres function that
/// locks the row (`select ... for update`), checks the count and inserts
/// the membership in one transaction.
abstract interface class HangoutRepository {
  Future<List<Hangout>> fetchAll();

  Future<Hangout> create(HangoutDraft draft, {required String hostId});

  Future<Hangout> join(String hangoutId, String userId);

  Future<Hangout> leave(String hangoutId, String userId);
}
