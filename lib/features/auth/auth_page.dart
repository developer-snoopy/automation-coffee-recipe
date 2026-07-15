import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_scope.dart';
import '../../domain/coffee_backend.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  var _registering = false;
  var _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              Expanded(
                child: _AuthHero(
                  title: '원두마다,\n당신에게 맞는 한 잔',
                  message:
                      '원두 특성과 원하는 맛을 바탕으로 레시피를 찾고, '
                      '피드백을 줄수록 더 정교해집니다.',
                ),
              ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: AutofillGroup(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.local_cafe,
                                      size: 34,
                                      color: AppTheme.crema,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'BrewMate',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 28),
                                Text(
                                  _registering ? '계정 만들기' : '다시 만나 반가워요',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _registering
                                      ? '브루 기록과 취향은 모든 기기에서 동기화됩니다.'
                                      : '계속하려면 로그인하세요.',
                                ),
                                const SizedBox(height: 24),
                                if (_registering) ...[
                                  TextFormField(
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.name],
                                    decoration: const InputDecoration(
                                      labelText: '이름',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    validator: (value) =>
                                        value == null || value.trim().isEmpty
                                        ? '이름을 입력하세요.'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: const InputDecoration(
                                    labelText: '이메일',
                                    prefixIcon: Icon(Icons.mail_outline),
                                  ),
                                  validator: (value) =>
                                      value == null || !value.contains('@')
                                      ? '올바른 이메일을 입력하세요.'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: [
                                    _registering
                                        ? AutofillHints.newPassword
                                        : AutofillHints.password,
                                  ],
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: '비밀번호',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? '비밀번호 표시'
                                          : '비밀번호 숨기기',
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                  validator: (value) =>
                                      value == null || value.length < 6
                                      ? '6자 이상 입력하세요.'
                                      : null,
                                ),
                                if (!_registering)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: controller.isBusy
                                          ? null
                                          : _resetPassword,
                                      child: const Text('비밀번호를 잊으셨나요?'),
                                    ),
                                  )
                                else
                                  const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: controller.isBusy ? null : _submit,
                                  child: controller.isBusy
                                      ? const SizedBox.square(
                                          dimension: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(_registering ? '가입하기' : '로그인'),
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => setState(
                                          () => _registering = !_registering,
                                        ),
                                  child: Text(
                                    _registering
                                        ? '이미 계정이 있나요? 로그인'
                                        : '처음이신가요? 계정 만들기',
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Row(
                                    children: [
                                      Expanded(child: Divider()),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text('또는'),
                                      ),
                                      Expanded(child: Divider()),
                                    ],
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => controller.signInWithProvider(
                                          SocialProvider.google,
                                        ),
                                  icon: const Icon(
                                    Icons.g_mobiledata,
                                    size: 30,
                                  ),
                                  label: Text(
                                    controller.isDemo
                                        ? '데모 계정으로 시작'
                                        : 'Google로 계속',
                                  ),
                                ),
                                if (!controller.isDemo) ...[
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: controller.isBusy
                                        ? null
                                        : () => controller.signInWithProvider(
                                            SocialProvider.apple,
                                          ),
                                    icon: const Icon(Icons.apple),
                                    label: const Text('Apple로 계속'),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                Column(
                                  children: [
                                    Text(
                                      '계속하면 다음 문서에 동의한 것으로 간주됩니다.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        TextButton(
                                          onPressed: () =>
                                              context.push('/terms'),
                                          child: const Text('서비스 이용약관'),
                                        ),
                                        const Text('및'),
                                        TextButton(
                                          onPressed: () =>
                                              context.push('/privacy'),
                                          child: const Text('개인정보 처리방침'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final controller = AppScope.of(context, listen: false);
    if (_registering) {
      await controller.register(
        displayName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      await controller.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('먼저 이메일을 입력하세요.')));
      return;
    }
    final sent = await AppScope.of(
      context,
      listen: false,
    ).sendPasswordReset(email);
    if (sent && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('비밀번호 재설정 메일을 보냈습니다.')));
    }
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.espresso,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: -80,
            bottom: -110,
            child: Icon(
              Icons.local_cafe,
              size: 520,
              color: Colors.white.withValues(alpha: 0.035),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(64),
            child: Align(
              alignment: Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: AppTheme.crema,
                      size: 42,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      message,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
