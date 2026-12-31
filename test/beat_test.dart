import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/style/beat_style.dart';
import 'package:suno_to_youtube/services/render/beat_commands.dart';
import 'package:suno_to_youtube/services/render/beat_finder.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';

/// A made-up song: a thump every half second, much louder from 20 s (a drop).
Float32List song() {
  const sr = 11025, secs = 30;
  final s = Float32List(sr * secs);
  for (var i = 0; i < s.length; i++) {
    final t = i / sr;
    final into = t % 0.5;
    final loud = t > 20 ? 1.0 : 0.15;
    s[i] = loud * (math.exp(-into / 0.06) * math.sin(2 * math.pi * 60 * into) + 0.01 * math.sin(i.toDouble()));
  }
  return s;
}

void main() {
  test('finds the thumps and the drop', () {
    final b = findBeats(song(), 11025);
    expect(b.kicks.length, inInclusiveRange(50, 62));
    expect(b.drops.length, 1);
    expect((b.drops.first - 20).abs(), lessThan(0.3));
    expect(b.kickSize.every((s) => s >= 0.35 && s <= 1), isTrue);
  });

  test('timetable has one line per moment, in time order, with no commas inside formulas', () {
    final b = findBeats(song(), 11025);
    for (final style in BeatStyle.values) {
      final lines = buildBeatCommands(b, style, width: 1920, zoom: false).split('\n');
      expect(lines, isNotEmpty);
      final times = [for (final l in lines) double.parse(l.split(' ').first)];
      expect(times, [...times]..sort());
      for (final l in lines) {
        expect(l, endsWith(';'));
        // Commas separate commands, so formulas must not contain any.
        for (final part in l.split(', ')) {
          expect(part.split("'").where((x) => x.contains(',')).length, 0, reason: l);
        }
      }
    }
  });

  test('beat filter goes on the picture and the video counts as moving', () {
    final args = buildMainCommand(
      framedImages: ['/f.png'],
      width: 1920,
      height: 1080,
      audioPath: '/s.mp3',
      seconds: 30,
      fps: 24,
      waveform: false,
      beat: BeatStyle.both,
      beatCommandsPath: '/w/beats.txt',
      outPath: '/o.mp4',
    );
    final graph = args[args.indexOf('-filter_complex') + 1];
    expect(graph, contains("sendcmd=f='/w/beats.txt'"));
    expect(graph, contains('scale@beat'));
    expect(graph, contains('crop@beat=1920:1080'));
    expect(graph, contains('hue@beat=b=0'));
    // No separate zoom step when the beat is on.
    expect(graph, isNot(contains('[z0]')));
  });

  test('saved beat names read back, unknown ones mean off', () {
    expect(BeatStyle.fromName('shake'), BeatStyle.shake);
    expect(BeatStyle.fromName(null), isNull);
    expect(BeatStyle.fromName('wobble'), isNull);
  });
}
