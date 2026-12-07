import 'package:flutter/material.dart';

import '../sdk_client.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _account = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    var error = validateCredentials(_account.text, _password.text, _agreed);
    if (error == null && _password.text != _confirm.text) {
      error = 'The passwords do not match.';
    }
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await showRiskResult(
      context,
      'Registration successful · Risk result',
      SdkClient.instance.collectAndQuery,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: DemoColors.background),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const BrandHeader(compact: true),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Create account',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Register to experience secure behavior risk detection.',
                        style: TextStyle(color: DemoColors.muted),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        key: const Key('register_account'),
                        controller: _account,
                        autofillHints: const [AutofillHints.newUsername],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Account',
                          hintText: 'Enter your account',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('register_password'),
                        controller: _password,
                        autofillHints: const [AutofillHints.newPassword],
                        obscureText: true,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          hintText: 'Enter your password',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('register_confirm_password'),
                        controller: _confirm,
                        autofillHints: const [AutofillHints.newPassword],
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _register(),
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          hintText: 'Enter the password again',
                        ),
                      ),
                      PrivacyAgreement(
                        agreed: _agreed,
                        onChanged: (value) => setState(() => _agreed = value),
                      ),
                      PrimaryButton(label: 'Register', onPressed: _register),
                    ],
                  ),
                ),
                const SdkStatus(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
