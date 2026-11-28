import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';

import '../../app/apple_music_theme.dart';
import '../../dao/art_dao.dart';
import '../../dto/track_dto.dart';

/// Square-cropped cached artwork widget matching Apple Music's rounded corners.
class ArtworkImage extends StatelessWidget {
  final List<ThumbDto> thumbs;
  final String? localCoverPath;
  final double size;
  final double borderRadius;
  final bool round;
  final int cdnPx;

  const ArtworkImage({
    super.key,
    required this.thumbs,
    this.localCoverPath,
    required this.size,
    this.borderRadius = 8,
    this.round = false,
    this.cdnPx = 544,
  });

  @override
  Widget build(BuildContext context) {
    final radius = round ? BorderRadius.circular(size / 2) : BorderRadius.circular(borderRadius);
    Widget child;

    if (localCoverPath != null && File(localCoverPath!).existsSync()) {
      child = Image.file(
        File(localCoverPath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else {
      final url = ArtDao.bestCoverUrl(thumbs, px: cdnPx);
      if (url == null || url.isEmpty) {
        child = _placeholder();
      } else {
        child = CachedNetworkImage(
          imageUrl: url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => _placeholder(),
          errorWidget: (_, _, _) => _placeholder(),
        );
      }
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _placeholder() {
    return Container(
      width: size,
      height: size,
      color: AppleMusicTheme.surfaceElevatedDark,
      child: Icon(
        CupertinoIcons.music_note,
        color: AppleMusicTheme.labelTertiaryDark,
        size: size * 0.42,
      ),
    );
  }
}

