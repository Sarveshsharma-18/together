/// What kind of hangout it is. Used for filtering the feed.
enum HangoutCategory {
  chai('Chai & coffee', ['chai', 'coffee', 'tea', 'samosa', 'tapri', 'cafe']),
  sports('Sports', [
    'football', 'cricket', 'badminton', 'basketball', 'volleyball', 'tennis',
    'game', 'gym', 'match', 'pickup',
  ]),
  study('Study', [
    'study', 'dsa', 'library', 'exam', 'assignment', 'revision', 'notes',
    'code', 'project',
  ]),
  food('Food', [
    'maggi', 'food', 'dinner', 'lunch', 'breakfast', 'pizza', 'biryani',
    'momos', 'eat', 'snack',
  ]),
  music('Music & movies', [
    'music', 'jam', 'guitar', 'movie', 'film', 'karaoke', 'dance',
  ]),
  outdoors('Outdoors', ['walk', 'trek', 'sunset', 'cycle', 'ride', 'run']),
  other('Other', []);

  const HangoutCategory(this.label, this._keywords);

  final String label;
  final List<String> _keywords;

  /// A best guess from the title, used to pre-select the type on the create
  /// screen. The host can change it.
  static HangoutCategory guess(String title) {
    final words = title.toLowerCase();
    for (final c in values) {
      if (c._keywords.any(words.contains)) return c;
    }
    return other;
  }

  static HangoutCategory fromName(String? name) =>
      values.firstWhere((c) => c.name == name, orElse: () => other);
}
