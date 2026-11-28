import 'package:flutter/cupertino.dart';

import '../app/apple_music_theme.dart';
import '../controller/collection_controller.dart';
import '../controller/download_controller.dart';
import '../controller/player_controller.dart';
import '../dao/ytm_dao.dart';
import '../dto/track_dto.dart';
import 'collection_view.dart';
import 'widgets/artwork_image.dart';
import 'widgets/track_tile.dart';

/// Apple Music-style Artist page with banner, Top Songs, Albums & Singles.
class ArtistView extends StatefulWidget {
  final String browseId;
  final String initialName;
  final YtmDao ytmDao;
  final PlayerController player;
  final DownloadController downloads;

  const ArtistView({
    super.key,
    required this.browseId,
    required this.initialName,
    required this.ytmDao,
    required this.player,
    required this.downloads,
  });

  @override
  State<ArtistView> createState() => _ArtistViewState();
}

class _ArtistViewState extends State<ArtistView> {
  late final CollectionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CollectionController(widget.ytmDao)
      ..loadArtist(widget.browseId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.initialName),
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([_controller, widget.player, widget.downloads]),
        builder: (context, _) {
          if (_controller.loading) {
            return const Center(child: CupertinoActivityIndicator(radius: 14));
          }
          final artist = _controller.artist;
          if (artist == null) {
            return Center(
              child: Text(
                _controller.error ?? 'No se pudo cargar el artista',
                style: const TextStyle(color: AppleMusicTheme.labelSecondaryDark),
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 104, 20, 16),
                  child: Column(
                    children: [
                      ArtworkImage(
                        thumbs: artist.banner,
                        size: 160,
                        round: true,
                        cdnPx: 600,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        artist.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (artist.subscribersText != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          artist.subscribersText!,
                          style: const TextStyle(
                            color: AppleMusicTheme.labelSecondaryDark,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (artist.topSongs.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Text(
                      'Canciones populares',
                      style: TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => TrackTile(
                      track: artist.topSongs[i],
                      playerController: widget.player,
                      downloadController: widget.downloads,
                      onTap: () => widget.player.playQueue(
                        artist.topSongs,
                        startIndex: i,
                      ),
                    ),
                    childCount: artist.topSongs.length,
                  ),
                ),
              ],
              if (artist.albums.isNotEmpty)
                _buildCardShelf(context, 'Álbumes', artist.albums),
              if (artist.singles.isNotEmpty)
                _buildCardShelf(context, 'Sencillos y EP', artist.singles),
              if (artist.similar.isNotEmpty)
                _buildCardShelf(context, 'Artistas similares', artist.similar),
              const SliverToBoxAdapter(child: SizedBox(height: 140)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCardShelf(BuildContext context, String title, List<CardDto> cards) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
            child: Text(
              title,
              style: const TextStyle(
                color: CupertinoColors.white,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final c = cards[i];
                return GestureDetector(
                  onTap: () => _openCard(context, c),
                  child: SizedBox(
                    width: 146,
                    child: Column(
                      crossAxisAlignment: c.round
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        ArtworkImage(
                          thumbs: c.thumbs,
                          size: 146,
                          borderRadius: 10,
                          round: c.round,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (c.subtitle.isNotEmpty)
                          Text(
                            c.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppleMusicTheme.labelSecondaryDark,
                              fontSize: 12.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openCard(BuildContext context, CardDto card) {
    final t = card.target;
    if (t.kind == TargetKind.album || t.kind == TargetKind.playlist) {
      Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => CollectionView(
            browseId: t.id!,
            isAlbum: t.kind == TargetKind.album,
            initialTitle: card.title,
            ytmDao: widget.ytmDao,
            player: widget.player,
            downloads: widget.downloads,
          ),
        ),
      );
    } else if (t.kind == TargetKind.artist) {
      Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => ArtistView(
            browseId: t.id!,
            initialName: card.title,
            ytmDao: widget.ytmDao,
            player: widget.player,
            downloads: widget.downloads,
          ),
        ),
      );
    } else if (t.song != null) {
      widget.player.playTrack(t.song!);
    }
  }
}

