import 'package:flutter/services.dart';

import 'saf_platform.dart';

const safChannelName = 'works.promethean.aion/saf';

class MethodChannelSafPlatform implements SafPlatform {
  MethodChannelSafPlatform([
    this._channel = const MethodChannel(safChannelName),
  ]);

  final MethodChannel _channel;

  @override
  Future<String?> pickFolder() => _channel.invokeMethod<String>('pickFolder');

  @override
  Future<List<String>> grantedFolders() async =>
      (await _channel.invokeListMethod<String>('grantedFolders')) ?? const [];

  @override
  Future<List<SafFile>> listFiles(String treeUri) async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'listFiles',
      {'treeUri': treeUri},
    );
    return [
      for (final r in rows ?? const <Map<Object?, Object?>>[])
        SafFile(
          uri: r['uri']! as String,
          relativePath: r['relativePath']! as String,
        ),
    ];
  }
}
