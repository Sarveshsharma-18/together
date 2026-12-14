import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../theme.dart';
import '../application/feed_provider.dart';
import '../application/hangouts_controller.dart';
import '../domain/hangout.dart';
import '../domain/hangout_rules.dart';
import 'countdown.dart';
import 'create_hangout_screen.dart';
import 'hangout_card.dart';
import 'hangout_details_screen.dart';
import 'hangout_vibe.dart';
import 'membership_actions.dart';
import 'time_format.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  static const _soon = Duration(hours: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(feedViewProvider);
    final now = ref.watch(nowProvider);
    final me = ref.watch(currentUserIdProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreate(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Start a hangout'),
      ),
      body: switch (view) {
        AsyncData(value: final view) => RefreshIndicator(
            onRefresh: () =>
                ref.read(hangoutsControllerProvider.notifier).refresh(),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _Header(hangouts: view.upcoming, now: now),
                ),
                if (view.nextUp case final next?)
                  SliverToBoxAdapter(
                    child: _NextUpBanner(
                      hangout: next,
                      mine: view.nextUpIsMine,
                      onTap: () => HangoutDetailsScreen.open(context, next.id),
                    ),
                  ),
                if (view.upcoming.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyFeed(onCreate: () => _openCreate(context)),
                  )
                else ...[
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _FilterBarDelegate(
                      view: view,
                      onSelect: ref.read(categoryFilterProvider.notifier).toggle,
                      background: Theme.of(context).colorScheme.surface,
                      topInset: MediaQuery.paddingOf(context).top,
                    ),
                  ),
                  if (view.visible.isEmpty)
                    SliverToBoxAdapter(
                      child: _NoMatches(
                        category: view.filter!,
                        onClear: () => ref
                            .read(categoryFilterProvider.notifier)
                            .toggle(null),
                        onCreate: () => _openCreate(context),
                      ),
                    )
                  else
                    ..._sections(context, ref, view.visible, now, me),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),
          ),
        AsyncError() => _ErrorState(
            onRetry: () => ref.invalidate(hangoutsControllerProvider),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  List<Widget> _sections(
    BuildContext context,
    WidgetRef ref,
    List<Hangout> hangouts,
    DateTime now,
    String me,
  ) {
    final soon = hangouts
        .where((h) => h.startsAt.difference(now) <= _soon)
        .toList();
    final later = hangouts
        .where((h) => h.startsAt.difference(now) > _soon)
        .toList();
    List<Widget> section(
      String title,
      IconData icon,
      List<Hangout> items, {
      int offset = 0,
    }) =>
        [
          SliverToBoxAdapter(child: _SectionTitle(title: title, icon: icon)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, i) => _Entrance(
                key: ValueKey('entrance-${items[i].id}'),
                index: offset + i,
                child: HangoutCard(
                  hangout: items[i],
                  currentUserId: me,
                  now: now,
                  onTap: () => HangoutDetailsScreen.open(context, items[i].id),
                  onJoin: () =>
                      changeMembership(context, ref, items[i].id, join: true),
                  onLeave: () =>
                      changeMembership(context, ref, items[i].id, join: false),
                ),
              ),
            ),
          ),
        ];

    return [
      if (soon.isNotEmpty)
        ...section('Starting soon', Icons.local_fire_department_rounded, soon),
      if (later.isNotEmpty)
        ...section('Later today', Icons.wb_twilight_rounded, later,
            offset: soon.length),
    ];
  }

  void _openCreate(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CreateHangoutScreen()),
    );
  }
}

/// A dark banner with a live countdown to the next hangout. Tapping it opens
/// the details.
class _NextUpBanner extends StatelessWidget {
  const _NextUpBanner({
    required this.hangout,
    required this.mine,
    required this.onTap,
  });

  final Hangout hangout;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vibe = HangoutVibe.of(hangout.category);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        key: const ValueKey('next-up'),
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: -36,
                top: -36,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: vibe.color.withValues(alpha: 0.25),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    VibeTile(vibe: vibe, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mine ? 'YOUR NEXT HANGOUT' : 'NEXT ON CAMPUS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: vibe.color,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hangout.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            hangout.place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Countdown(
                      target: hangout.startsAt,
                      builder: (context, left) => Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            left == Duration.zero ? 'Now' : countdownClock(left),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            'to go',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded,
                        color: Colors.white54),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The row of type filters, pinned under the header while scrolling.
class _FilterBarDelegate extends SliverPersistentHeaderDelegate {
  _FilterBarDelegate({
    required this.view,
    required this.onSelect,
    required this.background,
    required this.topInset,
  });

  final FeedView view;

  /// The status bar height. While pinned the bar sits under the status bar,
  /// so it reserves that space above the chips.
  final double topInset;
  final ValueChanged<HangoutCategory?> onSelect;
  final Color background;

  static const _height = 64.0;

  @override
  double get minExtent => _height + topInset;

  @override
  double get maxExtent => _height + topInset;

  @override
  bool shouldRebuild(_FilterBarDelegate old) =>
      old.view != view ||
      old.background != background ||
      old.topInset != topInset;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final selected = view.filter;
    return Container(
      color: background,
      padding: EdgeInsets.only(top: topInset),
      child: ListView(
        key: const ValueKey('filter-bar'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        children: [
          _FilterPill(
            label: 'All',
            count: view.upcoming.length,
            icon: Icons.apps_rounded,
            color: Theme.of(context).colorScheme.primary,
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final c in HangoutCategory.values)
            _FilterPill(
              key: ValueKey('filter-${c.name}'),
              label: c.label,
              count: view.countOf(c),
              icon: HangoutVibe.of(c).icon,
              color: HangoutVibe.of(c).color,
              selected: selected == c,
              onTap: () => onSelect(c),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? Colors.white : scheme.onSurface;
    final empty = count == 0 && !selected;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Opacity(
        opacity: empty ? 0.5 : 1,
        child: Material(
          color: selected ? color : scheme.surfaceContainerLowest,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? color : scheme.outlineVariant,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: selected ? Colors.white : color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.25)
                          : color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: selected ? Colors.white : color,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches({
    required this.category,
    required this.onClear,
    required this.onCreate,
  });

  final HangoutCategory category;
  final VoidCallback onClear;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vibe = HangoutVibe.of(category);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
      child: Column(
        children: [
          VibeTile(vibe: vibe, size: 72),
          const SizedBox(height: 16),
          Text(
            'No ${category.label.toLowerCase()} hangouts yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Be the first to start one, or see everything happening soon.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton(onPressed: onClear, child: const Text('Show all')),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Start one'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.hangouts, required this.now});

  final List<Hangout> hangouts;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final openSpots = hangouts.fold(0, (sum, h) => sum + h.spotsLeft);
    final next = hangouts.isEmpty ? null : hangouts.first;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.chai.withValues(alpha: 0.22),
            AppColors.chaiSoft.withValues(alpha: 0.12),
            scheme.surface,
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.bubble_chart_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'together',
                    style: theme.textTheme.titleLarge?.copyWith(
                      letterSpacing: -0.8,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      children: [
                        const _LiveDot(),
                        const SizedBox(width: 6),
                        Text('On campus', style: theme.textTheme.labelMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'What\'s happening\n'),
                    TextSpan(
                      text: 'soon',
                      style: TextStyle(color: scheme.primary),
                    ),
                    const TextSpan(text: ' on campus?'),
                  ],
                ),
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Hangouts in the next ${HangoutRules.feedWindow.inHours} hours. '
                'Tap to join, show up, meet people.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _Stat(value: '${hangouts.length}', label: 'hangouts'),
                  const SizedBox(width: 10),
                  _Stat(value: '$openSpots', label: 'open spots'),
                  const SizedBox(width: 10),
                  _Stat(
                    value: next == null
                        ? '-'
                        : relativeStart(next.startsAt, now)
                            .replaceFirst('in ', ''),
                    label: 'till next',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: theme.textTheme.headlineSmall),
            ),
            Text(
              label,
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

/// A small glowing green dot: the feed is live.
class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF1FA971);
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: green.withValues(alpha: 0.5), blurRadius: 6, spreadRadius: 1),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(title, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

/// Fades and slides a card in, a little later for each one down the list.
class _Entrance extends StatelessWidget {
  const _Entrance({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + 70 * index.clamp(0, 6)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(Icons.wb_sunny_rounded, size: 44, color: scheme.primary),
          ),
          const SizedBox(height: 20),
          Text('Quiet right now', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Nothing planned in the next ${HangoutRules.feedWindow.inHours} '
            'hours. Start one, and others nearby will see it.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Start a hangout'),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off_rounded,
              size: 48, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text('Couldn\'t load hangouts', style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
