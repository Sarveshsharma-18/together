import '../domain/hangout.dart';

/// Sample hangouts from other students, relative to [now] so the feed is
/// never empty in a demo. One is nearly full and one is full, to show both.
List<Hangout> seedHangouts(DateTime now) {
  DateTime inMinutes(int m) => now.add(Duration(minutes: m));
  final stamp = now.millisecondsSinceEpoch;

  return [
    Hangout(
      id: 'seed_chai_$stamp',
      title: 'Chai and samosa',
      place: 'Tapri near Gate 2',
      startsAt: inMinutes(20),
      maxPeople: 4,
      hostId: 'aanya',
      attendeeIds: {'aanya', 'rohan'},
      category: HangoutCategory.chai,
    ),
    Hangout(
      id: 'seed_football_$stamp',
      title: 'Pickup football, need 1 more',
      place: 'Main ground',
      startsAt: inMinutes(45),
      maxPeople: 10,
      hostId: 'kabir',
      attendeeIds: {
        'kabir',
        'dev',
        'ishaan',
        'meera',
        'arjun',
        'zoya',
        'vikram',
        'tara',
        'neel',
      },
      category: HangoutCategory.sports,
    ),
    Hangout(
      id: 'seed_badminton_$stamp',
      title: 'Badminton doubles',
      place: 'Sports complex, court 3',
      startsAt: inMinutes(70),
      maxPeople: 4,
      hostId: 'priya',
      attendeeIds: {'priya', 'sana', 'kunal', 'aditya'},
      category: HangoutCategory.sports,
    ),
    Hangout(
      id: 'seed_dsa_$stamp',
      title: 'DSA study session: graphs',
      place: 'Library, 2nd floor',
      startsAt: inMinutes(120),
      maxPeople: 6,
      hostId: 'nikhil',
      attendeeIds: {'nikhil'},
      category: HangoutCategory.study,
    ),
    Hangout(
      id: 'seed_maggi_$stamp',
      title: 'Late-night Maggi run',
      place: 'Hostel B common room',
      startsAt: inMinutes(260),
      maxPeople: 8,
      hostId: 'ritika',
      attendeeIds: {'ritika', 'om', 'farah'},
      category: HangoutCategory.food,
    ),
  ];
}
