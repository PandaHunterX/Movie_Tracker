import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/state/library_controller.dart';
import 'src/ui/app_shell.dart';
import 'src/ui/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MovieTrackerApp());
}

class MovieTrackerApp extends StatelessWidget {
  const MovieTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LibraryController>(
      create: (_) => LibraryController()..initialize(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Movie Tracker',
        theme: buildAppTheme(),
        home: const AppShell(),
      ),
    );
  }
}
