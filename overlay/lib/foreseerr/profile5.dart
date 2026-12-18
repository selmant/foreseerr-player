import 'package:media_kit/media_kit.dart';

/// Temporary Linux workaround for Moonfin-Client/Moonfin-Core#2886.
/// libmpv's embedded renderer decodes HEVC Profile 5 but displays its IPT
/// picture without the Dolby Vision transform. Convert before rendering.
class Profile5Conversion {
  String? _uri;

  void prepare(String uri, Map<dynamic, dynamic> payload) {
    final profile = payload['videoDvProfile'];
    final isProfile5 =
        profile == 5 ||
        (profile == null && payload['videoRangeType'] == 'DOVI');
    // Jellyfin can describe the original video even for a server transcode.
    _uri =
        payload['directPlay'] == true &&
            payload['mediaType'] == 'video' &&
            payload['isLive'] != true &&
            payload['videoCodec'] == 'hevc' &&
            isProfile5
        ? uri
        : null;
  }

  static const _filter =
      '@foreseerr-dv5:lavfi=[libplacebo=apply_dolbyvision=1:colorspace=bt709:'
      'color_primaries=bt709:color_trc=bt709:range=tv:format=yuv420p]';

  /// Run in mpv's on_load hook, before the decoder opens. File-local options
  /// revert on unload, including on autoplay, failed opens and retries.
  Future<void> onLoad(NativePlayer player) async {
    final uri = _uri;
    if (uri == null || await player.getProperty('path') != uri) return;
    final filters = await player.getProperty('vf');
    if (filters.contains('libplacebo')) return;
    final hwdec = await player.getProperty('hwdec');
    if (_uri != uri) return;
    // The filter needs CPU-accessible frames. Leave software decoding alone.
    if (hwdec == 'auto-safe' || hwdec == 'auto') {
      await player.setProperty('file-local-options/hwdec', 'auto-copy');
    }
    await player.setProperty(
      'file-local-options/vf',
      filters.isEmpty ? _filter : '$_filter,$filters',
    );
  }
}
