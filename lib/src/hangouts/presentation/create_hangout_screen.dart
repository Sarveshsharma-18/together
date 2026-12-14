import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../application/hangouts_controller.dart';
import '../domain/hangout.dart';
import '../domain/hangout_rules.dart';
import 'hangout_card.dart';
import 'hangout_vibe.dart';
import 'time_format.dart';

class CreateHangoutScreen extends ConsumerStatefulWidget {
  const CreateHangoutScreen({super.key});

  @override
  ConsumerState<CreateHangoutScreen> createState() =>
      _CreateHangoutScreenState();
}

class _CreateHangoutScreenState extends ConsumerState<CreateHangoutScreen> {
  static const _quickStarts = [15, 30, 60, 120];

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _place = TextEditingController();

  /// Either a quick start ("in 30 min", kept relative until submit) or a
  /// clock time picked by the user.
  int? _startInMinutes = 30;
  TimeOfDay? _pickedTime;

  int _maxPeople = 4;

  /// Suggested from the title until the host picks one themselves.
  HangoutCategory _category = HangoutCategory.other;
  bool _categoryPicked = false;
  bool _saving = false;
  String? _startError;

  @override
  void initState() {
    super.initState();
    // Keep the preview card in step with what's typed.
    _title.addListener(_refresh);
    _place.addListener(_refresh);
  }

  void _refresh() => setState(() {
        if (!_categoryPicked) _category = HangoutCategory.guess(_title.text);
      });

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    super.dispose();
  }

  DateTime _resolveStart(DateTime now) {
    if (_pickedTime case final t?) {
      var start = DateTime(now.year, now.month, now.day, t.hour, t.minute);
      // 1 AM picked at 11 PM means tomorrow.
      if (start.isBefore(now)) start = start.add(const Duration(days: 1));
      return start;
    }
    return now.add(Duration(minutes: _startInMinutes ?? 30));
  }

  Future<void> _pickTime() async {
    final now = ref.read(clockProvider)();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(minutes: 45))),
    );
    if (picked == null) return;
    setState(() {
      _pickedTime = picked;
      _startInMinutes = null;
      _startError = HangoutRules.validateStart(_resolveStart(now), now);
    });
  }

  Future<void> _submit() async {
    final now = ref.read(clockProvider)();
    final startsAt = _resolveStart(now);
    final startError = HangoutRules.validateStart(startsAt, now);
    setState(() => _startError = startError);
    final fieldsOk = _formKey.currentState!.validate();
    if (!fieldsOk || startError != null) return;

    setState(() => _saving = true);
    try {
      await ref.read(hangoutsControllerProvider.notifier).create(
            HangoutDraft(
              title: _title.text,
              place: _place.text,
              startsAt: startsAt,
              maxPeople: _maxPeople,
              category: _category,
            ),
          );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Posted! People nearby can join now.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn\'t create it. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(nowProvider);
    final me = ref.watch(currentUserIdProvider);
    final startsAt = _resolveStart(now);

    final preview = Hangout(
      id: 'preview',
      title: _title.text.trim().isEmpty ? 'Your plan' : _title.text.trim(),
      place: _place.text.trim().isEmpty ? 'Somewhere on campus' : _place.text.trim(),
      startsAt: startsAt,
      maxPeople: _maxPeople,
      hostId: me,
      attendeeIds: {me},
      category: _category,
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('New hangout'),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              textStyle: theme.textTheme.labelLarge?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(_saving ? 'Posting...' : 'Post hangout'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _Label('Preview', icon: Icons.visibility_rounded),
            IgnorePointer(
              child: HangoutCard(
                hangout: preview,
                currentUserId: me,
                now: now,
                onJoin: () {},
                onLeave: () {},
              ),
            ),
            const SizedBox(height: 20),
            _Panel(
              label: 'What & where',
              icon: Icons.edit_rounded,
              child: Column(
                children: [
                  TextFormField(
                    key: const Key('title-field'),
                    controller: _title,
                    decoration: const InputDecoration(
                      labelText: 'What\'s the plan?',
                      hintText: 'Chai, pickup cricket, study session...',
                      prefixIcon: Icon(Icons.celebration_rounded),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    maxLength: HangoutRules.maxTitleLength,
                    validator: HangoutRules.validateTitle,
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    key: const Key('place-field'),
                    controller: _place,
                    decoration: const InputDecoration(
                      labelText: 'Where?',
                      hintText: 'Canteen, library 2nd floor...',
                      prefixIcon: Icon(Icons.location_on_rounded),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: HangoutRules.maxPlaceLength,
                    validator: HangoutRules.validatePlace,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Panel(
              label: 'Type',
              icon: Icons.category_rounded,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in HangoutCategory.values)
                    ChoiceChip(
                      key: ValueKey('type-${c.name}'),
                      avatar: Icon(
                        HangoutVibe.of(c).icon,
                        size: 18,
                        color: _category == c
                            ? Colors.white
                            : HangoutVibe.of(c).color,
                      ),
                      label: Text(c.label),
                      selected: _category == c,
                      selectedColor: HangoutVibe.of(c).color,
                      onSelected: (_) => setState(() {
                        _category = c;
                        _categoryPicked = true;
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Panel(
              label: 'When',
              icon: Icons.schedule_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in _quickStarts)
                        ChoiceChip(
                          label: Text(
                            relativeStart(now.add(Duration(minutes: m)), now),
                          ),
                          selected: _startInMinutes == m,
                          onSelected: (_) => setState(() {
                            _startInMinutes = m;
                            _pickedTime = null;
                            _startError = null;
                          }),
                        ),
                      ChoiceChip(
                        avatar: Icon(
                          Icons.access_time_rounded,
                          size: 18,
                          color: _pickedTime != null ? Colors.white : null,
                        ),
                        label: Text(_pickedTime == null
                            ? 'Pick a time'
                            : clockTime(startsAt)),
                        selected: _pickedTime != null,
                        onSelected: (_) => _pickTime(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        _startError == null
                            ? Icons.event_available_rounded
                            : Icons.error_outline_rounded,
                        size: 18,
                        color: _startError == null
                            ? scheme.primary
                            : scheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _startError ?? 'Starts at ${clockTime(startsAt)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: _startError == null
                                ? scheme.onSurface
                                : scheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Panel(
              label: 'How many people',
              icon: Icons.groups_rounded,
              child: Row(
                children: [
                  _RoundButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Fewer',
                    onPressed: _maxPeople > HangoutRules.minPeople
                        ? () => setState(() => _maxPeople--)
                        : null,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, a) =>
                              ScaleTransition(scale: a, child: child),
                          child: Text(
                            '$_maxPeople',
                            key: ValueKey(_maxPeople),
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        Text(
                          'You + ${_maxPeople - 1} '
                          '${_maxPeople - 1 == 1 ? 'other' : 'others'}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _RoundButton(
                    icon: Icons.add_rounded,
                    tooltip: 'More',
                    onPressed: _maxPeople < HangoutRules.maxPeople
                        ? () => setState(() => _maxPeople++)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            text.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.label, required this.icon, required this.child});

  final String label;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Label(label, icon: icon),
            child,
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 28,
      style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
      icon: Icon(icon),
    );
  }
}
