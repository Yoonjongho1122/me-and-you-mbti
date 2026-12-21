import 'package:flutter/material.dart';

import 'screens/consult_screen.dart';
import 'screens/home_screen.dart';
import 'screens/subscribe_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() {
  runApp(MeAndYouApp(state: AppState.withSamples()));
}

class MeAndYouApp extends StatelessWidget {
  const MeAndYouApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: '나와 상대방 조합 MBTI',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const MainShell(),
      ),
    );
  }
}

/// 하단 탭: 홈 · 상담 · 프리미엄
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          ConsultScreen(showBack: false),
          SubscribeScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.lavenderLight,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '홈'),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: '상담',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: '프리미엄',
          ),
        ],
      ),
    );
  }
}
