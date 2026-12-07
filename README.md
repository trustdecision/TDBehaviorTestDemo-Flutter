# TDBehavior Test Demo Flutter

Flutter implementation of `TDBehaviorTestDemo-Android`, with the same entry
pages, risk-query flow, liveness flow, replay-attack test and 11-scenario
performance lab.

## Run

```bash
flutter pub get
flutter run
```

The app uses the TDBehavior package in the parent directory through a path
dependency. Update `lib/demo_config.dart` before using a different partner,
application or data center.

The integration follows the official Flutter guide:
https://en-doc.trustdecision.com/reference/flutter-3

The root app is wrapped by `TDBehaviorWidget`, installs the SDK route observer,
and every text input has a unique `Key`. SDK initialization and `start()` happen
before the first page; risk actions call `collect()` and send the returned
behavior payload together with the device black box to the risk endpoint.

## Platform notes

- Android requires API 24 or later and includes TrustDecision Liveness 3.3.2.
- Android's Replay Attack Test reuses the reference demo's synthetic-video hook.
- iOS includes TrustDecision Liveness 3.3.2. Replay injection is Android-only.
