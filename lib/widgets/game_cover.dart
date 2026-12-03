import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

/// Cover art from a local file or a store URL, or a generated placeholder with the title.
class GameCover extends StatelessWidget {
  final String? coverPath;
  final String title;
  final Color color;
  final BoxFit fit;
  const GameCover({
    super.key,
    required this.coverPath,
    required this.title,
    required this.color,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final path = coverPath;
    if (path != null && path.startsWith('http')) {
      // Store artwork: fetched on demand, cached by Flutter's image cache.
      return Image.network(
        path,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(context),
      );
    }
    if (path != null && File(path).existsSync()) {
      return Image.file(
        File(path),
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(context),
      );
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: 0.55), context.aion.card],
      ),
    ),
    padding: const EdgeInsets.all(10),
    alignment: Alignment.center,
    child: Text(
      title,
      textAlign: TextAlign.center,
      maxLines: 5,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
    ),
  );
}
