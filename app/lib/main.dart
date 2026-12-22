import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'api/app_api.dart';
import 'api/token_store.dart';
import 'billing/billing.dart';
import 'billing/revenuecat_billing.dart';
import 'screens/auth_screen.dart';
import 'screens/consult_screen.dart';
import 'screens/home_screen.dart';
import 'screens/subscribe_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

/// 서버 주소. 바꾸려면 flutter run --dart-define=API_URL=https://...
String get apiUrl {
  const fromBuild = String.fromEnvironment('API_URL');
  if (fromBuild.isNotEmpty) return fromBuild;
  // Android 에뮬레이터에서 localhost는 에뮬레이터 자신이라, 내 컴퓨터는 10.0.2.2로 부른다.
  return defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8090' : 'http://localhost:8090';
}

/// RevenueCat 공개 키. flutter run --dart-define=REVENUECAT_KEY=... 로 넣는다. 없으면 결제가 꺼진다.
/// Test Store 키는 디버그 빌드에서만 쓴다. 출시 빌드에 넣으면 SDK가 앱을 일부러 종료한다.
Billing _billing() {
  const key = String.fromEnvironment('REVENUECAT_KEY');
  return key.isEmpty ? const NoBilling() : RevenueCatBilling(key);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final client = ApiClient(baseUrl: apiUrl, store: const SecureTokenStore());
  final state = AppState(AppApi(client), billing: _billing());
  unawaited(state.start());
  runApp(MeAndYouApp(state: state));
}

class MeAndYouApp extends StatefulWidget {
  const MeAndYouApp({super.key, required this.state});

  final AppState state;

  @override
  State<MeAndYouApp> createState() => _MeAndYouAppState();
}

class _MeAndYouAppState extends State<MeAndYouApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_closeScreensOnSignOut);
  }

  @override
  void dispose() {
    widget.state.removeListener(_closeScreensOnSignOut);
    super.dispose();
  }

  /// 로그아웃되면 위에 떠 있던 화면을 닫아서 로그인 화면이 보이게 한다.
  void _closeScreensOnSignOut() {
    if (widget.state.status == SessionStatus.signedOut) {
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: MaterialApp(
        navigatorKey: _navigator,
        title: '나와 상대방 조합 MBTI',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) => switch (AppScope.of(context).status) {
        SessionStatus.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
        SessionStatus.signedOut => const AuthScreen(),
        SessionStatus.signedIn => const MainShell(),
        SessionStatus.offline => const _OfflineScreen(),
      };
}

class _OfflineScreen extends StatelessWidget {
  const _OfflineScreen();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 40, color: AppColors.muted),
              const SizedBox(height: 16),
              const Text('서버에 연결하지 못했어요', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              FilledButton(onPressed: state.start, child: const Text('다시 시도')),
              TextButton(onPressed: state.logout, child: const Text('로그아웃')),
            ],
          ),
        ),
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
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // 앱을 켜둔 채 자정이 지나면 남은 횟수가 바뀐다. 돌아올 때마다 다시 받는다.
    _lifecycle = AppLifecycleListener(onResume: _refreshQuietly);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refreshQuietly() async {
    try {
      await AppScope.read(context).refresh();
    } on ApiException {
      // 보던 내용을 그대로 둔다. 다음 동작에서 오류를 알려준다.
    }
  }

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
