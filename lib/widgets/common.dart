import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../demo_config.dart';
import '../sdk_client.dart';
import '../theme.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        'TrustDecision',
        style: TextStyle(
          color: DemoColors.blue,
          fontSize: compact ? 25 : 31,
          fontWeight: FontWeight.w800,
          letterSpacing: -.8,
        ),
      ),
      const SizedBox(height: 5),
      const Text(
        'Behavior Risk Intelligence',
        style: TextStyle(color: DemoColors.muted, fontSize: 14),
      ),
    ],
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 50,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: DemoColors.text,
        side: const BorderSide(color: DemoColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    ),
  );
}

class SdkStatus extends StatelessWidget {
  const SdkStatus({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: SdkClient.instance,
    builder: (context, child) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        SdkClient.instance.sdkStatus,
        textAlign: TextAlign.center,
        style: const TextStyle(color: DemoColors.muted, fontSize: 12),
      ),
    ),
  );
}

class PrivacyAgreement extends StatelessWidget {
  const PrivacyAgreement({
    super.key,
    required this.agreed,
    required this.onChanged,
  });
  final bool agreed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Checkbox(
        key: const Key('privacy_checkbox'),
        value: agreed,
        onChanged: (_) => _openPolicy(context),
      ),
      Expanded(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('I have read and agree to the '),
            TextButton(
              onPressed: () => _openPolicy(context),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: const Text('Privacy Policy'),
            ),
          ],
        ),
      ),
    ],
  );

  Future<void> _openPolicy(BuildContext context) async {
    final accepted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/privacy'),
        builder: (_) => const PrivacyPolicyPage(),
      ),
    );
    if (accepted == true) onChanged(true);
  }
}

class PrivacyPolicyPage extends StatefulWidget {
  const PrivacyPolicyPage({super.key});

  @override
  State<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends State<PrivacyPolicyPage> {
  late final WebViewController _controller;
  bool _canAgree = false;
  String _status = 'Please scroll to the bottom before agreeing.';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'PrivacyScroll',
        onMessageReceived: (_) {
          if (mounted && !_canAgree) {
            setState(() {
              _canAgree = true;
              _status = 'You have reached the end of the policy.';
            });
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _controller.runJavaScript('''
            window.addEventListener('scroll', function() {
              if (window.innerHeight + window.scrollY >= document.body.scrollHeight - 12) {
                PrivacyScroll.postMessage('bottom');
              }
            });
            if (document.body.scrollHeight <= window.innerHeight + 12) {
              PrivacyScroll.postMessage('bottom');
            }
          '''),
        ),
      )
      ..loadRequest(Uri.parse(DemoConfig.privacyPolicyUrl));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Privacy Policy'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
    body: Column(
      children: [
        Expanded(child: WebViewWidget(controller: _controller)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            children: [
              Text(_status, style: const TextStyle(color: DemoColors.muted)),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Agree',
                onPressed: _canAgree
                    ? () => Navigator.pop(context, true)
                    : null,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<void> showRiskResult(
  BuildContext context,
  String title,
  Future<String> Function() request,
) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );
  try {
    final result = await request();
    if (!context.mounted) return;
    Navigator.pop(context);
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: SelectableText(
              result,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.toString())));
  }
}

String? validateCredentials(String account, String password, bool agreed) {
  if (account.trim().isEmpty) return 'Please enter your account.';
  if (password.isEmpty) return 'Please enter your password.';
  if (!agreed) return 'Please read and agree to the Privacy Policy.';
  return null;
}
