import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    (path: '/', label: 'בית', icon: Icons.home_outlined, active: Icons.home),
    (
      path: '/week',
      label: 'שבוע',
      icon: Icons.calendar_view_week_outlined,
      active: Icons.calendar_view_week
    ),
    (
      path: '/habits',
      label: 'הרגלים',
      icon: Icons.repeat_outlined,
      active: Icons.repeat
    ),
    (
      path: '/templates',
      label: 'תבניות',
      icon: Icons.view_list_outlined,
      active: Icons.view_list
    ),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/week')) return 1;
    if (location.startsWith('/habits')) return 2;
    if (location.startsWith('/templates')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _currentIndex(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        color: AppColors.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Container(
              height: 62,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F4F2),
                borderRadius: BorderRadius.circular(36),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final tab = _tabs[i];
                  final selected = i == idx;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => context.go(tab.path),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? tab.active : tab.icon,
                              size: 20,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textTertiary,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tab.label,
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textTertiary,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
