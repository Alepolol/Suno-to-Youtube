import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pro_status.dart';

/// The steps we count. The names must match web/worker/counter.js.
enum CountedStep {
  open('open'),
  firstOpen('first_open'),
  song('song'),
  cover('cover'),
  renderStart('render_start'),
  renderDone('render_done'),
  renderFail('render_fail'),
  renderCancel('render_cancel'),
  paywall('paywall'),
  checkout('checkout'),
  purchase('purchase');

  const CountedStep(this.id);
  final String id;
}

/// Anonymous counter: tells our server that a step happened, so we can see
/// where people get stuck. The server only keeps daily totals.
///
/// Sends the step's name and "android", nothing else: no user or phone ID,
/// no song, no file name, no error text. Keep it that way, or the privacy
/// policy (config/privacy_policy.dart) must change first.
///
/// Never waited for and never shows an error. Offline, the count is lost.
class StepCounter {
  StepCounter._();
  static final instance = StepCounter._();

  static final _url = Uri.parse('https://optirender.app/api/count');

  /// Preview builds count apart, so testing never mixes with real users.
  static const _source = kPreviewBuild ? 'android-test' : 'android';

  /// How a count is sent. Tests swap this. Debug runs send nothing.
  @visibleForTesting
  Future<void> Function(String body)? sender = kReleaseMode ? _post : null;

  final _seen = <CountedStep>{};

  @visibleForTesting
  void reset() => _seen.clear();

  /// Counts a step every time it happens.
  void count(CountedStep step) {
    final send = sender;
    if (send == null) return;
    unawaited(Future(() => send(jsonEncode({'source': _source, 'event': step.id}))).catchError((_) {}));
  }

  /// Counts a step once until the app is closed, so changing the cover five
  /// times counts as one.
  void countOnce(CountedStep step) {
    if (_seen.add(step)) count(step);
  }

  /// Call at app start BEFORE anything is saved on the phone: a phone with
  /// nothing saved yet is opening the app for the first time.
  Future<void> appOpened() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getKeys().isEmpty) countOnce(CountedStep.firstOpen);
    countOnce(CountedStep.open);
  }

  static Future<void> _post(String body) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'OptiRender';
    try {
      final req = await client.postUrl(_url);
      req.headers.contentType = ContentType.json;
      req.write(body);
      await (await req.close()).drain<void>().timeout(const Duration(seconds: 10));
    } finally {
      client.close(force: true);
    }
  }
}
