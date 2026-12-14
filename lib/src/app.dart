import 'package:flutter/material.dart';

import 'hangouts/presentation/feed_screen.dart';
import 'theme.dart';

class TogetherApp extends StatelessWidget {
  const TogetherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Together',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const FeedScreen(),
    );
  }
}
