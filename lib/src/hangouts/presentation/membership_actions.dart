import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/hangouts_controller.dart';

/// Joins or leaves a hangout and reports the outcome in a snackbar. Shared
/// by the feed and the details screen.
Future<void> changeMembership(
  BuildContext context,
  WidgetRef ref,
  String hangoutId, {
  required bool join,
}) async {
  final controller = ref.read(hangoutsControllerProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  final error = join
      ? await controller.join(hangoutId)
      : await controller.leave(hangoutId);

  messenger.hideCurrentSnackBar();
  if (error != null) {
    messenger.showSnackBar(SnackBar(content: Text(error.message)));
  } else if (join) {
    messenger.showSnackBar(
      const SnackBar(content: Text('You\'re in! See you there.')),
    );
  }
}
