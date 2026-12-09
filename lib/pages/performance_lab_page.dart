import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../sdk_client.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PerformanceLabPage extends StatefulWidget {
  const PerformanceLabPage({super.key});

  @override
  State<PerformanceLabPage> createState() => _PerformanceLabPageState();
}

class _PerformanceLabPageState extends State<PerformanceLabPage> {
  static const _native = MethodChannel('tdbehavior_test_demo/native');
  static const _autorun = bool.fromEnvironment('TD_PERF_AUTORUN');
  static const _idleOnly = bool.fromEnvironment('TD_PERF_IDLE_ONLY');
  static const _sdkEnabled = bool.fromEnvironment(
    'TD_PERF_SDK_ENABLED',
    defaultValue: true,
  );
  final _account = TextEditingController();
  final _password = TextEditingController();
  final _accountFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _touchTargetKey = GlobalKey();
  final _scrollTargetKey = GlobalKey();
  final List<Map<String, Object?>> _scenarios = [];
  final List<double> _frameDurationsMs = [];
  final List<int> _memorySamples = [];
  bool _running = false;
  int _completed = 0;
  int _slowFrames = 0;
  String _status = 'Ready to run 11 scenarios';
  String _cpu = '—';
  String _memory = '—';
  String _frames = '—';
  String _collect = '—';
  String? _latestResult;

  @override
  void initState() {
    super.initState();
    if (_autorun) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (_running) return;
    setState(() {
      _running = true;
      _completed = 0;
      _slowFrames = 0;
      _scenarios.clear();
      _frameDurationsMs.clear();
      _memorySamples.clear();
      _latestResult = null;
    });
    final suite = Stopwatch()..start();
    final cpuBefore = await _cpuTime();
    final memoryBefore = await _memoryBytes();
    _memorySamples.add(memoryBefore);
    var samplingMemory = false;
    final memoryTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (samplingMemory) return;
      samplingMemory = true;
      _memorySamples.add(await _memoryBytes());
      samplingMemory = false;
    });
    void timings(List<FrameTiming> values) {
      for (final timing in values) {
        final durationMs = timing.totalSpan.inMicroseconds / 1000.0;
        _frameDurationsMs.add(durationMs);
        if (durationMs >= 32) _slowFrames++;
      }
    }

    WidgetsBinding.instance.addTimingsCallback(timings);
    try {
      if (_idleOnly) {
        await _measure(
          'network_monitor_idle_20s',
          'Network monitor idle workload · 20 seconds',
          () => Future<void>.delayed(const Duration(seconds: 20)),
        );
        await _finishRun(suite, cpuBefore, memoryBefore, collectCallMs: null);
        return;
      }
      await _measure(
        'idle_and_sensors',
        '1/11 · Sensors and idle workload',
        () async {
          await Future<void>.delayed(const Duration(seconds: 5));
        },
      );
      await _measure('tap_16_human', '2/11 · Human taps', () async {
        for (var i = 0; i < 16; i++) {
          await _tap(_centerOf(_touchTargetKey), 100 + i);
        }
      });
      await _measure(
        'scroll_swipe_6_human',
        '3/11 · Scroll and swipe',
        () async {
          for (var i = 0; i < 6; i++) {
            final box = _boxOf(_scrollTargetKey);
            final x = box.localToGlobal(Offset(box.size.width / 2, 0)).dx;
            final top = box.localToGlobal(Offset.zero).dy;
            await _swipe(
              Offset(x, top + box.size.height * .82),
              Offset(x, top + box.size.height * .18),
              200 + i,
              const Duration(milliseconds: 650),
            );
          }
        },
      );
      await _measure('edge_pan_3_human', '4/11 · Screen edge pan', () async {
        final height = MediaQuery.sizeOf(context).height;
        for (var i = 0; i < 3; i++) {
          await _swipe(
            Offset(1, height * .45),
            Offset(210, height * .45),
            300 + i,
            const Duration(milliseconds: 420),
          );
        }
      });
      await _measure('pinch_scale_3_human', '5/11 · Pinch scale', () async {
        for (var i = 0; i < 3; i++) {
          await _pinch(_centerOf(_touchTargetKey), 400 + i * 2);
        }
      });
      await _measure('text_input_human', '6/11 · Text input', () async {
        _account.text = 'performance.demo@example.com';
        _password.text = 'TdDemo@123';
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await _measure(
        'focus_switch_6_human',
        '7/11 · Input focus switching',
        () async {
          for (var i = 0; i < 6; i++) {
            (i.isEven ? _accountFocus : _passwordFocus).requestFocus();
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          FocusManager.instance.primaryFocus?.unfocus();
        },
      );
      await _measure('dialog_3_human', '8/11 · Dialog interaction', () async {
        for (var i = 0; i < 3; i++) {
          if (!mounted) return;
          showDialog<void>(
            context: context,
            builder: (_) =>
                const AlertDialog(content: Text('Behavior activity dialog')),
          );
          await Future<void>.delayed(const Duration(milliseconds: 130));
          if (mounted) Navigator.pop(context);
        }
      });
      await _measure('screen_navigation', '9/11 · Screen navigation', () async {
        if (!mounted) return;
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '/performance-detail-probe'),
            builder: (_) => const _NavigationProbe(),
          ),
        );
      });
      await _measure(
        'orientation_switch_2_human',
        '10/11 · Orientation switching',
        () async {
          await SystemChrome.setPreferredOrientations([
            DeviceOrientation.landscapeLeft,
          ]);
          await Future<void>.delayed(const Duration(milliseconds: 300));
          await SystemChrome.setPreferredOrientations([
            DeviceOrientation.portraitUp,
          ]);
        },
      );
      int? collectCallMs;
      if (_sdkEnabled) {
        final collectWatch = Stopwatch()..start();
        await _measure('collect_sync', '11/11 · Behavior collect', () async {
          final result = await SdkClient.instance.collectOnly();
          if (result['code'] != 0) throw StateError('${result['msg']}');
        });
        collectWatch.stop();
        collectCallMs = collectWatch.elapsedMilliseconds;
      }
      await _finishRun(
        suite,
        cpuBefore,
        memoryBefore,
        collectCallMs: collectCallMs,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _status = 'Failed: $error');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      memoryTimer.cancel();
      WidgetsBinding.instance.removeTimingsCallback(timings);
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      if (mounted) setState(() => _running = false);
    }
  }

  Future<int> _cpuTime() async {
    if (!Platform.isAndroid) return 0;
    return await _native.invokeMethod<int>('cpuTimeMs') ?? 0;
  }

  Future<void> _finishRun(
    Stopwatch suite,
    int cpuBefore,
    int memoryBefore, {
    required int? collectCallMs,
  }) async {
    suite.stop();
    final cpuDelta = (await _cpuTime()) - cpuBefore;
    final finalMemory = await _memoryBytes();
    _memorySamples.add(finalMemory);
    final memoryDelta = (finalMemory - memoryBefore) / (1024 * 1024);
    final averageMemory =
        _memorySamples.reduce((a, b) => a + b) /
        _memorySamples.length /
        (1024 * 1024);
    final peakMemory = _memorySamples.reduce(max) / (1024 * 1024);
    final sortedFrames = [..._frameDurationsMs]..sort();
    double percentile(double value) {
      if (sortedFrames.isEmpty) return 0;
      final index = ((sortedFrames.length - 1) * value).round();
      return sortedFrames[index];
    }

    final result = <String, Object?>{
      'mode': _idleOnly ? 'network_monitor_idle' : 'full_suite',
      'suite_wall_ms': suite.elapsedMilliseconds,
      'suite_cpu_ms': cpuDelta,
      'suite_cpu_percent': double.parse(
        (cpuDelta * 100 / suite.elapsedMilliseconds).toStringAsFixed(2),
      ),
      'memory_average_mb': double.parse(averageMemory.toStringAsFixed(2)),
      'memory_peak_mb': double.parse(peakMemory.toStringAsFixed(2)),
      'memory_delta_mb': double.parse(memoryDelta.toStringAsFixed(2)),
      'frame_count': sortedFrames.length,
      'frame_p95_ms': double.parse(percentile(.95).toStringAsFixed(2)),
      'frame_p99_ms': double.parse(percentile(.99).toStringAsFixed(2)),
      'jank_32ms': _slowFrames,
      'frozen_700ms': sortedFrames.where((value) => value >= 700).length,
      'collect_call_ms': collectCallMs,
      'scenarios': _scenarios,
    };
    final encoded = const JsonEncoder.withIndent('  ').convert(result);
    await _native.invokeMethod<String>('writePerformanceResult', {
      'content': encoded,
    });
    final compactResult = jsonEncode(result);
    const chunkSize = 2500;
    final chunkCount = (compactResult.length / chunkSize).ceil();
    for (var index = 0; index < chunkCount; index++) {
      final start = index * chunkSize;
      final end = min(start + chunkSize, compactResult.length);
      debugPrint(
        'TD_PERF_RESULT_PART=${index + 1}/$chunkCount:${compactResult.substring(start, end)}',
      );
    }
    if (!mounted) return;
    setState(() {
      _status = _idleOnly
          ? 'Completed · network monitor idle workload'
          : 'Completed · all behavior collectors exercised';
      _cpu = '$cpuDelta ms';
      _memory =
          '${memoryDelta >= 0 ? '+' : ''}${memoryDelta.toStringAsFixed(2)} MB';
      _frames = '$_slowFrames frames';
      _collect = collectCallMs == null ? '—' : '$collectCallMs ms';
      _latestResult = encoded;
    });
  }

  Future<int> _memoryBytes() async {
    if (!Platform.isAndroid) return ProcessInfo.currentRss;
    final pssKb = await _native.invokeMethod<int>('pssKb') ?? 0;
    return pssKb * 1024;
  }

  Future<void> _measure(
    String id,
    String status,
    Future<void> Function() action,
  ) async {
    if (mounted) setState(() => _status = status);
    final watch = Stopwatch()..start();
    final cpuBefore = await _cpuTime();
    await action();
    watch.stop();
    final cpuMs = (await _cpuTime()) - cpuBefore;
    final wallMs = max(1, watch.elapsedMilliseconds);
    _scenarios.add({
      'id': id,
      'wall_ms': wallMs,
      'cpu_ms': cpuMs,
      'cpu_percent': double.parse((cpuMs * 100 / wallMs).toStringAsFixed(2)),
    });
    if (mounted) setState(() => _completed++);
  }

  RenderBox _boxOf(GlobalKey key) =>
      key.currentContext!.findRenderObject()! as RenderBox;

  Offset _centerOf(GlobalKey key) {
    final box = _boxOf(key);
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  Future<void> _tap(Offset position, int pointer) async {
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: position),
    );
    await Future<void>.delayed(const Duration(milliseconds: 75));
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: position),
    );
    await Future<void>.delayed(const Duration(milliseconds: 45));
  }

  Future<void> _swipe(
    Offset start,
    Offset end,
    int pointer,
    Duration duration,
  ) async {
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: start),
    );
    const steps = 12;
    for (var step = 1; step <= steps; step++) {
      final position = Offset.lerp(start, end, step / steps)!;
      GestureBinding.instance.handlePointerEvent(
        PointerMoveEvent(
          pointer: pointer,
          position: position,
          delta: (end - start) / steps.toDouble(),
        ),
      );
      await Future<void>.delayed(duration ~/ steps);
    }
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: end),
    );
  }

  Future<void> _pinch(Offset center, int pointer) async {
    var left = center - const Offset(28, 0);
    var right = center + const Offset(28, 0);
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: left),
    );
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: pointer + 1, position: right),
    );
    for (var step = 1; step <= 10; step++) {
      final nextLeft = center - Offset(28 + step * 5, 0);
      final nextRight = center + Offset(28 + step * 5, 0);
      GestureBinding.instance.handlePointerEvent(
        PointerMoveEvent(
          pointer: pointer,
          position: nextLeft,
          delta: nextLeft - left,
        ),
      );
      GestureBinding.instance.handlePointerEvent(
        PointerMoveEvent(
          pointer: pointer + 1,
          position: nextRight,
          delta: nextRight - right,
        ),
      );
      left = nextLeft;
      right = nextRight;
      await Future<void>.delayed(const Duration(milliseconds: 35));
    }
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: left),
    );
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: pointer + 1, position: right),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leadingWidth: 100,
      leading: TextButton.icon(
        onPressed: _running ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back),
        label: const Text('Back'),
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Performance',
            style: TextStyle(
              color: DemoColors.muted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        const Text(
          'Performance Lab',
          style: TextStyle(
            color: DemoColors.performanceNavy,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Run deterministic workloads and inspect behavior SDK overhead.',
          style: TextStyle(color: DemoColors.muted),
        ),
        const SizedBox(height: 20),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _status,
                style: const TextStyle(
                  color: DemoColors.performanceNavy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(value: _completed / 11),
              const SizedBox(height: 8),
              Text(
                '$_completed / 11 scenarios',
                style: const TextStyle(color: DemoColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _metric('CPU time', _cpu)),
            const SizedBox(width: 12),
            Expanded(child: _metric('Memory', _memory)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _metric('Slow frames', _frames)),
            const SizedBox(width: 12),
            Expanded(child: _metric('Collect', _collect)),
          ],
        ),
        const SizedBox(height: 16),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Interaction workspace',
                style: TextStyle(
                  color: DemoColors.performanceNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('performance_account'),
                controller: _account,
                focusNode: _accountFocus,
                decoration: const InputDecoration(
                  hintText: 'Performance account input',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('performance_password'),
                controller: _password,
                focusNode: _passwordFocus,
                obscureText: true,
                decoration: const InputDecoration(
                  hintText: 'Performance password input',
                ),
              ),
              const SizedBox(height: 14),
              Container(
                key: _touchTargetKey,
                height: 132,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: DemoColors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Touch / swipe / pinch target',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Scrollable behavior activity',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                key: _scrollTargetKey,
                height: 180,
                color: DemoColors.background,
                child: ListView.builder(
                  itemCount: 24,
                  itemBuilder: (_, i) => ListTile(
                    dense: true,
                    title: Text(
                      'Behavior activity ${(i + 1).toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: DemoColors.performanceGreenSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Coverage',
                style: TextStyle(
                  color: DemoColors.performanceGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Sensors, touch, scroll, swipe, edge pan, scale, text input, focus, dialogs, navigation, orientation and collect.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: _running
              ? 'Running…'
              : (_latestResult == null ? 'Run Performance Test' : 'Run Again'),
          onPressed: _running ? null : _run,
        ),
        if (_latestResult != null) ...[
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'View Details',
            onPressed: () => _showDetails(context),
          ),
        ],
      ],
    ),
  );

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 10)],
    ),
    child: child,
  );

  Widget _metric(String label, String value) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: DemoColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: DemoColors.performanceNavy,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  void _showDetails(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Performance Details'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: SelectableText(
            _latestResult!,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _NavigationProbe extends StatefulWidget {
  const _NavigationProbe();

  @override
  State<_NavigationProbe> createState() => _NavigationProbeState();
}

class _NavigationProbeState extends State<_NavigationProbe> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Navigation performance probe')));
}
