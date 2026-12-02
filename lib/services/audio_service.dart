import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

/// UI sound effects (synthesised in Dart, no asset files) and optional looping BGM
/// from a user-chosen file. BGM pauses when the app leaves the foreground
/// (e.g. an emulator launches) and resumes on return.
class AudioService with WidgetsBindingObserver {
  AudioService._();
  static final AudioService instance = AudioService._();

  bool sfxEnabled = true;
  bool bgmEnabled = false;
  String? bgmPath;
  double sfxVolume = 0.35;

  AudioPlayer? _sfx;
  AudioPlayer? _bgm;
  bool _observing = false;
  bool _bgmWasPlaying = false;
  DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);
  late final Uint8List _tick = _tone([(1200, 0.025)], 0.5);
  late final Uint8List _confirm = _tone([(660, 0.06), (990, 0.09)], 0.6);
  late final Uint8List _launch = _tone([
    (520, 0.08),
    (780, 0.08),
    (1040, 0.16),
  ], 0.7);

  void init() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> _play(Uint8List wav) async {
    if (!sfxEnabled) return;
    try {
      _sfx ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await _sfx!.stop();
      await _sfx!.play(
        BytesSource(wav, mimeType: 'audio/wav'),
        volume: sfxVolume,
      );
    } catch (_) {}
  }

  void tick() {
    final now = DateTime.now();
    if (now.difference(_lastTick).inMilliseconds < 60) return;
    _lastTick = now;
    _play(_tick);
  }

  void confirm() => _play(_confirm);
  void launch() => _play(_launch);

  Future<void> configureBgm({required bool enabled, String? path}) async {
    bgmEnabled = enabled;
    bgmPath = path;
    await _applyBgm();
  }

  Future<void> _applyBgm() async {
    try {
      if (!bgmEnabled || bgmPath == null || bgmPath!.isEmpty) {
        await _bgm?.stop();
        return;
      }
      _bgm ??= AudioPlayer()..setReleaseMode(ReleaseMode.loop);
      await _bgm!.play(DeviceFileSource(bgmPath!), volume: 0.25);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bgm = _bgm;
    if (bgm == null) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _bgmWasPlaying = bgm.state == PlayerState.playing;
      if (_bgmWasPlaying) bgm.pause();
    } else if (state == AppLifecycleState.resumed &&
        _bgmWasPlaying &&
        bgmEnabled) {
      bgm.resume();
    }
  }

  /// 16-bit mono PCM WAV of consecutive sine beeps (freq Hz, seconds) with a short fade.
  static Uint8List _tone(List<(int, double)> notes, double amp) {
    const rate = 22050;
    final samples = <int>[];
    for (final (freq, dur) in notes) {
      final n = (rate * dur).round();
      for (var i = 0; i < n; i++) {
        final env = math.min(1.0, math.min(i, n - i) / (rate * 0.006));
        samples.add(
          (math.sin(2 * math.pi * freq * i / rate) * env * amp * 32767).round(),
        );
      }
    }
    final data = ByteData(44 + samples.length * 2);
    void str(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + samples.length * 2, Endian.little);
    str(8, 'WAVEfmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, samples.length * 2, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      data.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return data.buffer.asUint8List();
  }
}
