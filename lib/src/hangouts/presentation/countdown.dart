import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

/// Rebuilds every second with the time left until [target] (never negative).
///
/// Only this widget ticks each second; the rest of the screen updates on the
/// slower app-wide clock.
class Countdown extends ConsumerStatefulWidget {
  const Countdown({super.key, required this.target, required this.builder});

  final DateTime target;
  final Widget Function(BuildContext context, Duration remaining) builder;

  @override
  ConsumerState<Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<Countdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.read(clockProvider)();
    final left = widget.target.difference(now);
    return widget.builder(context, left.isNegative ? Duration.zero : left);
  }
}
