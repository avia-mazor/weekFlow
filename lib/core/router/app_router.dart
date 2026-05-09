import 'package:go_router/go_router.dart';

import '../../screens/event_editor/event_editor_screen.dart';
import '../../screens/habits/habits_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/main_shell.dart';
import '../../screens/task_editor/task_editor_screen.dart';
import '../../screens/templates/templates_screen.dart';
import '../../screens/today/today_screen.dart';
import '../../screens/week/week_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/week', builder: (_, __) => const WeekScreen()),
        GoRoute(path: '/habits', builder: (_, __) => const HabitsScreen()),
        GoRoute(path: '/templates', builder: (_, __) => const TemplatesScreen()),
      ],
    ),
    GoRoute(path: '/today', builder: (_, __) => const TodayScreen()),
    // Full-screen editors (no shell / bottom nav)
    GoRoute(
      path: '/add-task',
      builder: (context, state) {
        final dateStr = state.uri.queryParameters['date'];
        final date = dateStr != null ? DateTime.tryParse(dateStr) : null;
        return TaskEditorScreen(initialDate: date);
      },
    ),
    GoRoute(
      path: '/add-event',
      builder: (context, state) {
        final dateStr = state.uri.queryParameters['date'];
        final date = dateStr != null ? DateTime.tryParse(dateStr) : null;
        return EventEditorScreen(initialDate: date);
      },
    ),
  ],
);
