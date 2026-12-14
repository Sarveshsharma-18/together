import 'package:flutter/material.dart';

import '../domain/hangout_category.dart';

/// The icon and colour for each type of hangout.
class HangoutVibe {
  const HangoutVibe(this.icon, this.color);

  final IconData icon;
  final Color color;

  static HangoutVibe of(HangoutCategory category) => switch (category) {
        HangoutCategory.chai =>
          const HangoutVibe(Icons.local_cafe_rounded, Color(0xFFE8833A)),
        HangoutCategory.sports =>
          const HangoutVibe(Icons.sports_soccer_rounded, Color(0xFF1FA971)),
        HangoutCategory.study =>
          const HangoutVibe(Icons.menu_book_rounded, Color(0xFF5B5BD6)),
        HangoutCategory.food =>
          const HangoutVibe(Icons.ramen_dining_rounded, Color(0xFFE5487D)),
        HangoutCategory.music =>
          const HangoutVibe(Icons.music_note_rounded, Color(0xFF9B51E0)),
        HangoutCategory.outdoors =>
          const HangoutVibe(Icons.directions_walk_rounded, Color(0xFF0E9CB5)),
        HangoutCategory.other =>
          const HangoutVibe(Icons.groups_rounded, Color(0xFFFF5B2E)),
      };
}

/// A stable colour for a person, from their id.
Color personColor(String id) {
  const palette = [
    Color(0xFFFF7A59), Color(0xFF5B5BD6), Color(0xFF1FA971),
    Color(0xFFE5487D), Color(0xFF0E9CB5), Color(0xFF9B51E0),
    Color(0xFFE0A100),
  ];
  return palette[id.codeUnits.fold(0, (a, b) => a + b) % palette.length];
}
