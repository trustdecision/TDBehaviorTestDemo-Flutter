import 'dart:async';

import 'package:flutter/material.dart';

import '../sdk_client.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TicketRushPage extends StatefulWidget {
  const TicketRushPage({super.key});

  @override
  State<TicketRushPage> createState() => _TicketRushPageState();
}

class _TicketRushPageState extends State<TicketRushPage> {
  Timer? _timer;
  int _seconds = 10;
  int _seat = 0;
  bool _submitting = false;

  static const _seats = [
    ('Second Class', '¥553'),
    ('First Class', '¥933'),
    ('Standing', '¥553'),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _seconds == 0) return;
      setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Processing order…'),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    Navigator.pop(context);
    final paid = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Payment'),
        content: Text(
          '${_seats[_seat].$1}  ${_seats[_seat].$2}\nShanghai Hongqiao → Beijing South',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pay Now'),
          ),
        ],
      ),
    );
    if (paid == true && mounted) {
      await showRiskResult(
        context,
        'Payment submitted · Risk result',
        SdkClient.instance.collectAndQuery,
      );
    }
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: DemoColors.ticketSurface,
    appBar: AppBar(
      backgroundColor: DemoColors.ticketBlue,
      foregroundColor: Colors.white,
      title: const Text(
        'Confirm Order',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _Station(time: '07:00', station: 'Shanghai Hongqiao'),
                  Column(
                    children: [
                      Text('4h 28m', style: TextStyle(color: DemoColors.muted)),
                      Icon(Icons.arrow_forward, color: DemoColors.ticketBlue),
                    ],
                  ),
                  _Station(
                    time: '11:28',
                    station: 'Beijing South',
                    right: true,
                  ),
                ],
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'G2 · Tomorrow',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$_seconds s left',
                    style: const TextStyle(
                      color: DemoColors.ticketOrange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a seat',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              RadioGroup<int>(
                groupValue: _seat,
                onChanged: (value) => setState(() => _seat = value!),
                child: Column(
                  children: [
                    for (var i = 0; i < _seats.length; i++)
                      RadioListTile<int>(
                        value: i,
                        title: Text(_seats[i].$1),
                        secondary: Text(
                          _seats[i].$2,
                          style: const TextStyle(
                            color: DemoColors.ticketOrange,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(
              'Passenger',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('Demo Passenger · ID verified'),
            trailing: Icon(Icons.verified, color: DemoColors.ticketGreen),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Tips: repeated submission is prevented while the order is being processed.',
          style: TextStyle(color: DemoColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: _submitting ? 'Submitting…' : 'Submit Order',
          onPressed: _submitting ? null : _submit,
        ),
      ],
    ),
  );

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );
}

class _Station extends StatelessWidget {
  const _Station({
    required this.time,
    required this.station,
    this.right = false,
  });
  final String time;
  final String station;
  final bool right;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: right
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        time,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      Text(station, style: const TextStyle(color: DemoColors.muted)),
    ],
  );
}
