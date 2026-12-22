import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/mbti_picker.dart';

/// 로그인과 회원가입. 한 화면에서 바꿔 쓴다.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const maxNicknameLength = 20;

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nickname = TextEditingController();
  String _mbti = 'ENFP';
  bool _signup = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    final nickname = _nickname.text.trim();
    if (email.isEmpty || _password.text.isEmpty || (_signup && nickname.isEmpty)) {
      setState(() => _error = '빈칸을 모두 채워 주세요');
      return;
    }
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signup) {
        await state.signup(email: email, password: _password.text, nickname: nickname, mbti: _mbti);
      } else {
        await state.login(email: email, password: _password.text);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = _error ?? AppScope.of(context).notice;
    return Scaffold(
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
            children: [
              const Text(
                '나와 상대방 조합 MBTI',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.3),
              ),
              const SizedBox(height: 8),
              Text(
                _signup ? '별명과 MBTI만 있으면 시작할 수 있어요.' : '로그인하고 궁합을 이어서 보세요.',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 28),
              TextField(
                key: const Key('email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: '이메일'),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('password'),
                controller: _password,
                obscureText: true,
                textInputAction: _signup ? TextInputAction.next : TextInputAction.done,
                onSubmitted: _signup ? null : (_) => _submit(),
                autofillHints: [_signup ? AutofillHints.newPassword : AutofillHints.password],
                decoration: InputDecoration(
                  labelText: '비밀번호',
                  helperText: _signup ? '영문과 숫자를 넣어 8자 이상' : null,
                ),
              ),
              if (_signup) ...[
                const SizedBox(height: 12),
                TextField(
                  key: const Key('nickname'),
                  controller: _nickname,
                  maxLength: maxNicknameLength,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: '내 별명', counterText: ''),
                ),
                const SizedBox(height: 20),
                Text('내 MBTI · $_mbti', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                MbtiPicker(value: _mbti, onChanged: (v) => setState(() => _mbti = v)),
              ],
              if (message != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(message, style: const TextStyle(fontSize: 14, color: AppColors.pinkText)),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 3))
                    : Text(_signup ? '가입하고 시작하기' : '로그인'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _signup = !_signup;
                          _error = null;
                        }),
                child: Text(_signup ? '이미 계정이 있어요' : '처음이에요. 회원가입'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
