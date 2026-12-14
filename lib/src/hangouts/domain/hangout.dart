import 'package:flutter/foundation.dart';

import 'hangout_category.dart';

export 'hangout_category.dart';

/// A spontaneous meetup on campus.
///
/// The host counts as an attendee, so a hangout for 4 people created by one
/// person starts with 3 spots left.
@immutable
class Hangout {
  Hangout({
    required this.id,
    required this.title,
    required this.place,
    required this.startsAt,
    required this.maxPeople,
    required this.hostId,
    required Iterable<String> attendeeIds,
    this.category = HangoutCategory.other,
  }) : attendeeIds = Set.unmodifiable(attendeeIds);

  final String id;
  final String title;
  final String place;
  final DateTime startsAt;
  final int maxPeople;
  final String hostId;
  final Set<String> attendeeIds;
  final HangoutCategory category;

  int get spotsLeft {
    final left = maxPeople - attendeeIds.length;
    return left < 0 ? 0 : left;
  }

  bool get isFull => spotsLeft == 0;

  bool hasJoined(String userId) => attendeeIds.contains(userId);

  bool isHostedBy(String userId) => hostId == userId;

  bool hasStarted(DateTime now) => !startsAt.isAfter(now);

  Hangout copyWith({Set<String>? attendeeIds}) => Hangout(
    id: id,
    title: title,
    place: place,
    startsAt: startsAt,
    maxPeople: maxPeople,
    hostId: hostId,
    attendeeIds: attendeeIds ?? this.attendeeIds,
    category: category,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'place': place,
    'startsAt': startsAt.toUtc().toIso8601String(),
    'maxPeople': maxPeople,
    'hostId': hostId,
    'attendeeIds': attendeeIds.toList(),
    'category': category.name,
  };

  factory Hangout.fromJson(Map<String, Object?> json) => Hangout(
    id: json['id'] as String,
    title: json['title'] as String,
    place: json['place'] as String,
    startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
    maxPeople: json['maxPeople'] as int,
    hostId: json['hostId'] as String,
    attendeeIds: (json['attendeeIds'] as List).cast<String>(),
    // Saved before types existed: guess from the title.
    category: json['category'] == null
        ? HangoutCategory.guess(json['title'] as String)
        : HangoutCategory.fromName(json['category'] as String),
  );

  @override
  String toString() =>
      'Hangout($id, "$title", ${attendeeIds.length}/$maxPeople)';
}

/// What the user fills in on the create screen, before it has an id or host.
@immutable
class HangoutDraft {
  const HangoutDraft({
    required this.title,
    required this.place,
    required this.startsAt,
    required this.maxPeople,
    this.category = HangoutCategory.other,
  });

  final String title;
  final String place;
  final DateTime startsAt;
  final int maxPeople;
  final HangoutCategory category;
}
