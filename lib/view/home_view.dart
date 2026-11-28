import 'package:flutter/cupertino.dart';

import '../app/apple_music_theme.dart';
import '../controller/download_controller.dart';
import '../controller/home_controller.dart';
import '../controller/player_controller.dart';
import '../controller/profile_controller.dart';
import '../dao/ytm_dao.dart';
import '../dto/track_dto.dart';
import 'about_view.dart';
import 'artist_view.dart';
import 'collection_view.dart';
import 'widgets/artwork_image.dart';
import 'widgets/profile_switcher_sheet.dart';
import 'widgets/track_tile.dart';

/// Apple Music-style "Inicio" tab with large Cupertino title, mood chips,
/// Quick Picks song shelves, and horizontal album/playlist carousels.
class HomeView extends StatefulWidget {
  final HomeController controller;
  final YtmDao ytmDao;
  final PlayerController player;
  final DownloadController downloads;
  final ProfileController profiles;

  const HomeView({
    super.key,
    required this.controller,
    required this.ytmDao,
    required this.player,
    required this.downloads,
    required this.profiles,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.page.shelves.isEmpty && !widget.controller.loading) {
      widget.controller.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          widget.controller,
          widget.player,
          widget.downloads,
        ]),
        builder: (context, _) {
          final page = widget.controller.page;
          return CustomScrollView(
            slivers: [
              CupertinoSliverNavigationBar(
                largeTitle: const Text('Inicio'),
                border: null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ProfileAvatarButton(
                      profiles: widget.profiles,
                      onTap: () => ProfileSwitcherSheet.show(
                        context,
                        profiles: widget.profiles,
                      ),
                    ),
                    const SizedBox(width: 10),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      onPressed: () => AboutView.open(context),
                      child: const Icon(
                        CupertinoIcons.info_circle,
                        color: AppleMusicTheme.accent,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
              CupertinoSliverRefreshControl(
                onRefresh: () => widget.controller.load(
                  chipParams: widget.controller.activeChipParams,
                ),
              ),
              if (page.chips.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      itemCount: page.chips.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final chip = page.chips[i];
                        return GestureDetector(
                          onTap: () => widget.controller.load(
                            chipParams: chip.selected ? null : chip.params,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: chip.selected
                                  ? AppleMusicTheme.accent
                                  : AppleMusicTheme.surfaceDark,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              chip.title,
                              style: TextStyle(
                                color: CupertinoColors.white,
                                fontSize: 13.5,
                                fontWeight: chip.selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              if (widget.controller.loading && page.shelves.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CupertinoActivityIndicator(radius: 14)),
                )
              else if (widget.controller.error != null && page.shelves.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            CupertinoIcons.wifi_slash,
                            size: 40,
                            color: AppleMusicTheme.labelSecondaryDark,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.controller.error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppleMusicTheme.labelSecondaryDark,
                            ),
                          ),
                          const SizedBox(height: 14),
                          CupertinoButton.filled(
                            onPressed: () => widget.controller.load(),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                for (final shelf in page.shelves) _buildShelf(context, shelf),
                if (page.continuation != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: widget.controller.loadingMore
                            ? const CupertinoActivityIndicator()
                            : CupertinoButton(
                                onPressed: widget.controller.loadMore,
                                child: const Text('Cargar más'),
                              ),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 140)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildShelf(BuildContext context, ShelfDto shelf) {
    if (shelf.kind == ShelfKind.songs) {
      final shown = shelf.tracks.take(8).toList();
      return SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _shelfHeader(shelf),
            for (final t in shown)
              TrackTile(
                track: t,
                playerController: widget.player,
                downloadController: widget.downloads,
                onTap: () => widget.player.playTrack(t, contextQueue: shelf.tracks),
              ),
          ],
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _shelfHeader(shelf),
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: shelf.cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final card = shelf.cards[i];
                return GestureDetector(
                  onTap: () => _openCard(context, card),
                  child: SizedBox(
                    width: 156,
                    child: Column(
                      crossAxisAlignment: card.round
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        ArtworkImage(
                          thumbs: card.thumbs,
                          size: 156,
                          borderRadius: 10,
                          round: card.round,
                        ),
                        const SizedBox(height: 7),
                        Text(
                          card.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (card.subtitle.isNotEmpty)
                          Text(
                            card.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppleMusicTheme.labelSecondaryDark,
                              fontSize: 13,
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

  Widget _shelfHeader(ShelfDto shelf) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shelf.strapline != null && shelf.strapline!.isNotEmpty)
            Text(
              shelf.strapline!.toUpperCase(),
              style: const TextStyle(
                color: AppleMusicTheme.labelSecondaryDark,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          Text(
            shelf.title,
            style: const TextStyle(
              color: CupertinoColors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  void _openCard(BuildContext context, CardDto card) {
    final t = card.target;
    switch (t.kind) {
      case TargetKind.song:
        if (t.song != null) widget.player.playTrack(t.song!);
      case TargetKind.album:
      case TargetKind.playlist:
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
      case TargetKind.artist:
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
    }
  }
}

