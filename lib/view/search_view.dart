import 'package:flutter/cupertino.dart';

import '../app/apple_music_theme.dart';
import '../controller/download_controller.dart';
import '../controller/player_controller.dart';
import '../controller/search_controller.dart';
import '../dao/ytm_dao.dart';
import '../dto/track_dto.dart';
import 'artist_view.dart';
import 'collection_view.dart';
import 'widgets/artwork_image.dart';
import 'widgets/track_tile.dart';

/// Apple Music-style "Buscar" tab with CupertinoSearchTextField, live suggestions,
/// segmented filter control (Canciones, Álbumes, Artistas, Playlists), and results.
class SearchView extends StatefulWidget {
  final MusicSearchController controller;
  final YtmDao ytmDao;
  final PlayerController player;
  final DownloadController downloads;

  const SearchView({
    super.key,
    required this.controller,
    required this.ytmDao,
    required this.player,
    required this.downloads,
  });

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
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
          final results = widget.controller.results;
          final suggestions = widget.controller.suggestions;

          return CustomScrollView(
            slivers: [
              const CupertinoSliverNavigationBar(
                largeTitle: Text('Buscar'),
                border: null,
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: CupertinoSearchTextField(
                    controller: _textController,
                    placeholder: 'Artistas, canciones, letras y más',
                    onChanged: widget.controller.onQueryChanged,
                    onSubmitted: widget.controller.submitSearch,
                    onSuffixTap: () {
                      _textController.clear();
                      widget.controller.clear();
                    },
                  ),
                ),
              ),
              if (widget.controller.searching)
                const SliverFillRemaining(
                  child: Center(child: CupertinoActivityIndicator(radius: 14)),
                )
              else if (suggestions.isNotEmpty && results == null)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final s = suggestions[i];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          _textController.text = s.text;
                          widget.controller.submitSearch(s.text);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                CupertinoIcons.search,
                                size: 18,
                                color: AppleMusicTheme.labelSecondaryDark,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  s.text,
                                  style: const TextStyle(
                                    color: CupertinoColors.white,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: suggestions.length,
                  ),
                )
              else if (widget.controller.error != null)
                SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        widget.controller.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppleMusicTheme.labelSecondaryDark,
                        ),
                      ),
                    ),
                  ),
                )
              else if (results != null) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                    child: CupertinoSlidingSegmentedControl<SearchTab>(
                      groupValue: widget.controller.tab,
                      onValueChanged: (v) {
                        if (v != null) widget.controller.setTab(v);
                      },
                      children: const {
                        SearchTab.songs: Text('Canciones', style: TextStyle(fontSize: 12.5)),
                        SearchTab.albums: Text('Álbumes', style: TextStyle(fontSize: 12.5)),
                        SearchTab.artists: Text('Artistas', style: TextStyle(fontSize: 12.5)),
                        SearchTab.playlists: Text('Playlists', style: TextStyle(fontSize: 12.5)),
                      },
                    ),
                  ),
                ),
                ..._buildResultSlivers(context, results),
                const SliverToBoxAdapter(child: SizedBox(height: 140)),
              ] else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          CupertinoIcons.music_note_2,
                          size: 46,
                          color: AppleMusicTheme.labelTertiaryDark,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Busca canciones, álbumes o artistas\nen YouTube Music',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppleMusicTheme.labelSecondaryDark,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildResultSlivers(
    BuildContext context,
    SearchResultsDto results,
  ) {
    switch (widget.controller.tab) {
      case SearchTab.songs:
        final list = results.tracks;
        if (list.isEmpty) return [_emptySliver('Sin canciones encontradas')];
        return [
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => TrackTile(
                track: list[i],
                playerController: widget.player,
                downloadController: widget.downloads,
                onTap: () => widget.player.playTrack(list[i], contextQueue: list),
              ),
              childCount: list.length,
            ),
          ),
        ];
      case SearchTab.videos:
        final list = results.videos;
        if (list.isEmpty) return [_emptySliver('Sin videos encontrados')];
        return [
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => TrackTile(
                track: list[i],
                playerController: widget.player,
                downloadController: widget.downloads,
                onTap: () => widget.player.playTrack(list[i], contextQueue: list),
              ),
              childCount: list.length,
            ),
          ),
        ];
      case SearchTab.albums:
        return [_buildCardsSliver(context, results.albums, 'Sin álbumes encontrados')];
      case SearchTab.artists:
        return [_buildCardsSliver(context, results.artists, 'Sin artistas encontrados')];
      case SearchTab.playlists:
        return [_buildCardsSliver(context, results.playlists, 'Sin playlists encontradas')];
    }
  }

  Widget _buildCardsSliver(
    BuildContext context,
    List<CardDto> cards,
    String emptyMsg,
  ) {
    if (cards.isEmpty) return _emptySliver(emptyMsg);
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) {
          final c = cards[i];
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openCard(context, c),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  ArtworkImage(
                    thumbs: c.thumbs,
                    size: 56,
                    borderRadius: 8,
                    round: c.round,
                    cdnPx: 226,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (c.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppleMusicTheme.labelSecondaryDark,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: AppleMusicTheme.labelTertiaryDark,
                  ),
                ],
              ),
            ),
          );
        },
        childCount: cards.length,
      ),
    );
  }

  Widget _emptySliver(String text) => SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            text,
            style: const TextStyle(color: AppleMusicTheme.labelSecondaryDark),
          ),
        ),
      );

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

