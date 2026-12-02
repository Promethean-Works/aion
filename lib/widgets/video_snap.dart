import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';

/// Looks for a gameplay preview next to the ROM:
/// `<systemDir>/media/videos|videos|snaps/<rom basename>.mp4`.
String? findVideoSnap(String romPath) {
  final dir = p.dirname(romPath);
  final base = p.basenameWithoutExtension(romPath);
  for (final folder in ['media/videos', 'videos', 'snaps', 'media/snaps']) {
    for (final ext in ['.mp4', '.webm', '.mkv']) {
      final f = File(p.join(dir, folder, '$base$ext'));
      if (f.existsSync()) return f.path;
    }
  }
  return null;
}

class VideoSnap extends StatefulWidget {
  final String path;
  const VideoSnap({super.key, required this.path});
  @override
  State<VideoSnap> createState() => _VideoSnapState();
}

class _VideoSnapState extends State<VideoSnap> {
  VideoPlayerController? _c;

  @override
  void initState() {
    super.initState();
    final c = VideoPlayerController.file(File(widget.path));
    _c = c;
    c
        .initialize()
        .then((_) {
          if (!mounted) return;
          c
            ..setLooping(true)
            ..setVolume(0)
            ..play();
          setState(() {});
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null || !c.value.isInitialized) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: c.value.aspectRatio,
        child: VideoPlayer(c),
      ),
    );
  }
}
