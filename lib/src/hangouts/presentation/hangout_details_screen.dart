import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../people/person.dart';
import '../application/feed_provider.dart';
import '../domain/hangout.dart';
import 'countdown.dart';
import 'hangout_card.dart';
import 'hangout_vibe.dart';
import 'membership_actions.dart';
import 'time_format.dart';

/// Everything about one hangout: when it starts (live), who's going, and
/// the join or leave button. Follows the hangout by id, so a join here or on
/// the feed shows up in both.
class HangoutDetailsScreen extends ConsumerWidget {
  const HangoutDetailsScreen({super.key, required this.hangoutId});

  final String hangoutId;

  static Future<void> open(BuildContext context, String hangoutId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HangoutDetailsScreen(hangoutId: hangoutId),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hangout = ref.watch(hangoutByIdProvider(hangoutId));
    if (hangout == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This hangout no longer exists.')),
      );
    }

    final me = ref.watch(currentUserIdProvider);
    final vibe = HangoutVibe.of(hangout.category);
    final theme = Theme.of(context);

    // Host first, then you, then everyone else.
    final people = [
      hangout.hostId,
      if (hangout.hasJoined(me) && !hangout.isHostedBy(me)) me,
      ...hangout.attendeeIds.where((id) => id != hangout.hostId && id != me),
    ];

    return Scaffold(
      bottomNavigationBar: _ActionBar(hangout: hangout, me: me),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 250,
            backgroundColor: vibe.color,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: _Hero(hangout: hangout, vibe: vibe),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            sliver: SliverList.list(
              children: [
                _CountdownCard(hangout: hangout, color: vibe.color),
                const SizedBox(height: 14),
                _Capacity(hangout: hangout, color: vibe.color),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text('Who\'s going', style: theme.textTheme.titleLarge),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: vibe.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${hangout.attendeeIds.length}/${hangout.maxPeople}',
                        style: TextStyle(
                          color: vibe.color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final id in people)
                  _PersonTile(
                    key: ValueKey('person-$id'),
                    person: ref.watch(personProvider(id)),
                    isHost: id == hangout.hostId,
                    isYou: id == me,
                  ),
                for (var i = 0; i < hangout.spotsLeft; i++)
                  const _OpenSpotTile(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.hangout, required this.vibe});

  final Hangout hangout;
  final HangoutVibe vibe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(vibe.color, Colors.white, 0.15)!,
            Color.lerp(vibe.color, Colors.black, 0.25)!,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Big faded icon as decoration.
          Positioned(
            right: -30,
            top: 20,
            child: Icon(
              vibe.icon,
              size: 200,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Hero(
                        tag: 'vibe-${hangout.id}',
                        child: VibeTile(vibe: vibe, size: 48),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          hangout.category.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    hangout.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hangout.place,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.hangout, required this.color});

  final Hangout hangout;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Countdown(
          target: hangout.startsAt,
          builder: (context, left) {
            if (left == Duration.zero) {
              return Row(
                children: [
                  Icon(Icons.celebration_rounded, color: color),
                  const SizedBox(width: 10),
                  Text('Happening now', style: theme.textTheme.titleLarge),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 18, color: color),
                    const SizedBox(width: 6),
                    Text(
                      'STARTS IN',
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'at ${clockTime(hangout.startsAt)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _TimeBox(value: left.inHours, unit: 'hrs', color: color),
                    _Colon(color: color),
                    _TimeBox(value: left.inMinutes % 60, unit: 'min', color: color),
                    _Colon(color: color),
                    _TimeBox(value: left.inSeconds % 60, unit: 'sec', color: color),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({required this.value, required this.unit, required this.color});

  final int value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value.toString().padLeft(2, '0'),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              unit,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Colon extends StatelessWidget {
  const _Colon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          ':',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: color.withValues(alpha: 0.5),
          ),
        ),
      );
}

class _Capacity extends StatelessWidget {
  const _Capacity({required this.hangout, required this.color});

  final Hangout hangout;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final left = hangout.spotsLeft;
    final fill = hangout.attendeeIds.length / hangout.maxPeople;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  switch (left) {
                    0 => 'Full',
                    1 => '1 spot left',
                    _ => '$left spots left',
                  },
                  key: ValueKey('detail-spots-${hangout.id}'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: left == 0 ? scheme.error : null,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${hangout.attendeeIds.length} of ${hangout.maxPeople} going',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: fill.clamp(0.0, 1.0)),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 10,
                  color: left == 0 ? scheme.error : color,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    super.key,
    required this.person,
    required this.isHost,
    required this.isYou,
  });

  final Person person;
  final bool isHost;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = isYou ? scheme.primary : personColor(person.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: color,
            child: Text(
              isYou ? 'You' : person.initial,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: isYou ? 13 : 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isYou ? 'You' : person.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  person.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.verified_rounded,
                        size: 13, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 3),
                    Text(
                      'Joined ${person.hangoutsJoined} hangouts',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isHost) const _Tag(label: 'Host', icon: Icons.star_rounded),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.tertiary;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenSpotTile extends StatelessWidget {
  const _OpenSpotTile();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant, width: 1.5),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: scheme.surfaceContainerHighest,
            child: Icon(Icons.person_add_alt_1_rounded,
                color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Text(
            'Open spot',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.hangout, required this.me});

  final Hangout hangout;
  final String me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hosting = hangout.isHostedBy(me);
    final joined = hangout.hasJoined(me);
    const size = Size.fromHeight(56);

    final Widget button;
    if (hosting) {
      button = FilledButton.tonalIcon(
        onPressed: null,
        style: FilledButton.styleFrom(minimumSize: size),
        icon: const Icon(Icons.star_rounded),
        label: const Text('You\'re hosting this'),
      );
    } else if (joined) {
      button = OutlinedButton.icon(
        key: const ValueKey('detail-leave'),
        onPressed: () => changeMembership(context, ref, hangout.id, join: false),
        style: OutlinedButton.styleFrom(minimumSize: size),
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Leave hangout'),
      );
    } else {
      button = FilledButton.icon(
        key: const ValueKey('detail-join'),
        onPressed: hangout.isFull
            ? null
            : () => changeMembership(context, ref, hangout.id, join: true),
        style: FilledButton.styleFrom(minimumSize: size),
        icon: Icon(hangout.isFull ? Icons.block_rounded : Icons.add_rounded),
        label: Text(hangout.isFull ? 'Hangout is full' : 'Join hangout'),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: button,
      ),
    );
  }
}
