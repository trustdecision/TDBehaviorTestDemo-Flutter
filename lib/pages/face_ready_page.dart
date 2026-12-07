import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../sdk_client.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FaceReadyPage extends StatefulWidget {
  const FaceReadyPage({super.key});

  @override
  State<FaceReadyPage> createState() => _FaceReadyPageState();
}

class _FaceReadyPageState extends State<FaceReadyPage> {
  static const _native = MethodChannel('tdbehavior_test_demo/native');
  bool _running = false;

  Future<void> _start({required bool replay}) async {
    if (_running) return;
    setState(() => _running = true);
    try {
      if (Platform.isAndroid) {
        if (replay) {
          await _native.invokeMethod<void>('startReplayHook');
        } else {
          await _native.invokeMethod<void>('stopReplayHook');
        }
      } else if (replay) {
        throw UnsupportedError('Replay Attack Test is available on Android.');
      }
      final license = await SdkClient.instance.requestLivenessLicense();
      final result = await SdkClient.instance.showLiveness(license);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Liveness Result'),
          content: SelectableText(
            const JsonEncoder.withIndent('  ').convert(result),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) {
        await showRiskResult(
          context,
          'Face verification · Risk result',
          SdkClient.instance.collectAndQuery,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.pop(context),
      ),
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
        child: Column(
          children: [
            const Text(
              'Selfie Time！',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'ready',
              style: TextStyle(color: DemoColors.muted, fontSize: 18),
            ),
            const Spacer(),
            const _FaceTip(
              icon: Icons.light_mode_outlined,
              text: 'Keep your face well lit',
            ),
            const _FaceTip(
              icon: Icons.face_outlined,
              text: 'Keep your face inside the frame',
            ),
            const _FaceTip(
              icon: Icons.remove_red_eye_outlined,
              text: 'Look directly at the camera',
            ),
            const Spacer(),
            PrimaryButton(
              label: _running ? 'Starting…' : 'Start',
              onPressed: _running ? null : () => _start(replay: false),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Replay Attack Test',
              onPressed: _running ? null : () => _start(replay: true),
            ),
            const SizedBox(height: 22),
            const Text(
              'Powered by TrustDecision',
              style: TextStyle(color: DemoColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FaceTip extends StatelessWidget {
  const _FaceTip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF2FF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: DemoColors.blue),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
