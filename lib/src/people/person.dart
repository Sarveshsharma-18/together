import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';

/// A student's public profile, as shown to people in the same hangout.
@immutable
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.course,
    required this.year,
    this.hangoutsJoined = 0,
  });

  final String id;
  final String name;
  final String course;
  final int year;

  /// How many hangouts they've shown up to: a light signal of reliability.
  final int hangoutsJoined;

  String get initial => name.isEmpty ? '?' : name[0].toUpperCase();

  String get subtitle => '$course · ${_ordinal(year)} year';

  static String _ordinal(int n) => switch (n) {
        1 => '1st',
        2 => '2nd',
        3 => '3rd',
        _ => '${n}th',
      };
}

/// Mock profiles for the sample hangouts. A real app would load these from
/// the backend along with the hangout.
const _directory = <String, Person>{
  'me': Person(id: 'me', name: 'You', course: 'B.Tech CSE', year: 2, hangoutsJoined: 6),
  'aanya': Person(id: 'aanya', name: 'Aanya Sharma', course: 'B.Des', year: 3, hangoutsJoined: 14),
  'rohan': Person(id: 'rohan', name: 'Rohan Mehta', course: 'B.Tech ECE', year: 2, hangoutsJoined: 9),
  'kabir': Person(id: 'kabir', name: 'Kabir Singh', course: 'BBA', year: 4, hangoutsJoined: 22),
  'dev': Person(id: 'dev', name: 'Dev Patel', course: 'B.Tech ME', year: 1, hangoutsJoined: 3),
  'ishaan': Person(id: 'ishaan', name: 'Ishaan Rao', course: 'B.Tech CSE', year: 3, hangoutsJoined: 11),
  'meera': Person(id: 'meera', name: 'Meera Iyer', course: 'B.Sc Physics', year: 2, hangoutsJoined: 7),
  'arjun': Person(id: 'arjun', name: 'Arjun Nair', course: 'B.Tech CSE', year: 4, hangoutsJoined: 18),
  'zoya': Person(id: 'zoya', name: 'Zoya Khan', course: 'BA Economics', year: 1, hangoutsJoined: 2),
  'vikram': Person(id: 'vikram', name: 'Vikram Joshi', course: 'B.Tech Civil', year: 3, hangoutsJoined: 8),
  'tara': Person(id: 'tara', name: 'Tara Bose', course: 'B.Des', year: 2, hangoutsJoined: 5),
  'neel': Person(id: 'neel', name: 'Neel Gupta', course: 'BBA', year: 2, hangoutsJoined: 4),
  'priya': Person(id: 'priya', name: 'Priya Verma', course: 'B.Tech IT', year: 3, hangoutsJoined: 16),
  'sana': Person(id: 'sana', name: 'Sana Ali', course: 'B.Sc Maths', year: 1, hangoutsJoined: 3),
  'kunal': Person(id: 'kunal', name: 'Kunal Desai', course: 'B.Tech CSE', year: 2, hangoutsJoined: 10),
  'aditya': Person(id: 'aditya', name: 'Aditya Kumar', course: 'B.Tech ECE', year: 4, hangoutsJoined: 12),
  'nikhil': Person(id: 'nikhil', name: 'Nikhil Reddy', course: 'B.Tech CSE', year: 3, hangoutsJoined: 19),
  'ritika': Person(id: 'ritika', name: 'Ritika Das', course: 'BA English', year: 2, hangoutsJoined: 8),
  'om': Person(id: 'om', name: 'Om Prakash', course: 'B.Tech ME', year: 1, hangoutsJoined: 1),
  'farah': Person(id: 'farah', name: 'Farah Sheikh', course: 'B.Com', year: 3, hangoutsJoined: 6),
};

/// Looks up a student's profile. Unknown ids get a placeholder, so a
/// missing profile never breaks the screen.
final personProvider = Provider.family<Person, String>((ref, id) {
  final person = _directory[id];
  if (person != null) return person;
  if (id == ref.watch(currentUserIdProvider)) return _directory['me']!;
  final name = id.isEmpty ? 'Student' : '${id[0].toUpperCase()}${id.substring(1)}';
  return Person(id: id, name: name, course: 'Student', year: 1);
});
