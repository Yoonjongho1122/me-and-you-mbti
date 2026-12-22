import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 회원 탈퇴. 무엇이 지워지는지 알려주고 비밀번호를 한 번 더 확인한다.
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = '비밀번호를 입력해 주세요');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // 끝나면 로그아웃되면서 이 화면이 닫힌다.
      await AppScope.read(context).withdraw(_password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 구독은 스토어에서만 해지할 수 있다.
  Future<void> _openSubscriptions() => launchUrl(
        Uri.parse(defaultTargetPlatform == TargetPlatform.android
            ? 'https://play.google.com/store/account/subscriptions'
            : 'https://apps.apple.com/account/subscriptions'),
        mode: LaunchMode.externalApplication,
      );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('회원 탈퇴')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text(
            '탈퇴하면 바로 지워지고\n되돌릴 수 없어요',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.3),
          ),
          const SizedBox(height: 14),
          Text(
            '· 이메일, 별명, 내 MBTI\n· 등록한 관계 ${state.relations.length}개와 궁합 기록',
            style: const TextStyle(fontSize: 14, height: 1.7),
          ),
          if (state.isPremium) ...[
            const SizedBox(height: 18),
            SoftCard(
              color: AppColors.pinkLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '구독을 먼저 해지해 주세요',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '탈퇴해도 스토어 구독은 자동으로 해지되지 않아요. 해지하지 않으면 매월 결제가 계속돼요.',
                    style: TextStyle(fontSize: 13, height: 1.5),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: _openSubscriptions,
                    child: const Text('구독 관리 열기'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          TextField(
            controller: _password,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: '비밀번호 확인'),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(error, style: const TextStyle(fontSize: 14, color: AppColors.pinkText)),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.pinkText),
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? '탈퇴하는 중…' : '탈퇴하기'),
          ),
        ],
      ),
    );
  }
}
