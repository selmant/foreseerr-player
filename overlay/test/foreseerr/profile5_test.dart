import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:moonfin/foreseerr/profile5.dart';

class _Mpv implements NativePlayer {
  final properties = {'path': 'episode', 'vf': '', 'hwdec': 'no'};
  final writes = <String, String>{};

  @override
  Future<String> getProperty(
    String key, {
    bool waitForInitialization = true,
  }) async => properties[key] ?? '';

  @override
  Future<void> setProperty(
    String key,
    String value, {
    bool waitForInitialization = true,
  }) async {
    writes[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const p5 = {
    'directPlay': true,
    'mediaType': 'video',
    'videoCodec': 'hevc',
    'videoDvProfile': 5,
    'videoRangeType': 'DOVI',
  };
  const vf = 'file-local-options/vf';
  const hwdec = 'file-local-options/hwdec';

  test(
    'converts Profile 5 for this file only and keeps existing filters',
    () async {
      final mpv = _Mpv();
      mpv.properties['vf'] = '@custom:scale=1920:1080';
      final conversion = Profile5Conversion()..prepare('episode', p5);
      await conversion.onLoad(mpv);
      expect(mpv.writes.keys, [vf]);
      expect(mpv.writes[vf], contains('libplacebo=apply_dolbyvision=1'));
      expect(mpv.writes[vf], endsWith(',@custom:scale=1920:1080'));
      mpv.writes.clear();
      conversion.prepare('episode', {...p5, 'videoDvProfile': 8});
      await conversion.onLoad(mpv);
      expect(mpv.writes, isEmpty);
    },
  );

  test('bare DOVI supports hardware copy-back', () async {
    final mpv = _Mpv();
    mpv.properties['hwdec'] = 'auto-safe';
    final conversion = Profile5Conversion()
      ..prepare('episode', {...p5}..remove('videoDvProfile'));
    await conversion.onLoad(mpv);
    expect(mpv.writes[hwdec], 'auto-copy');
    expect(mpv.writes[vf], contains('color_trc=bt709'));
  });

  test(
    'skips other profiles, server conversions and unrelated streams',
    () async {
      final mpv = _Mpv();
      final conversion = Profile5Conversion();
      for (final changes in [
        {'videoDvProfile': 8, 'videoRangeType': 'DOVIWithHDR10'},
        {'videoDvProfile': null, 'videoRangeType': 'SDR'},
        {'videoDvProfile': null, 'videoRangeType': 'HDR10'},
        {'videoDvProfile': 7},
        {'directPlay': false},
        {'mediaType': 'audio'},
        {'videoCodec': 'av1'},
        {'isLive': true},
      ]) {
        conversion.prepare('episode', {...p5, ...changes});
        await conversion.onLoad(mpv);
        expect(mpv.writes, isEmpty, reason: '$changes');
      }
      conversion.prepare('other', p5);
      await conversion.onLoad(mpv);
      expect(mpv.writes, isEmpty);
    },
  );

  test('does not double up an existing libplacebo filter', () async {
    final mpv = _Mpv();
    mpv.properties['vf'] = 'lavfi=[libplacebo=apply_dolbyvision=1]';
    final conversion = Profile5Conversion()..prepare('episode', p5);
    await conversion.onLoad(mpv);
    expect(mpv.writes, isEmpty);
  });
}
