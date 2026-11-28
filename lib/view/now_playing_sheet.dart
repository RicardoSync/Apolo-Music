import 'package:flutter/cupertino.dart';

import '../controller/download_controller.dart';
import '../controller/lyrics_controller.dart';
import '../controller/player_controller.dart';
import '../dto/download_dto.dart';
import 'lyrics_view.dart';
import 'queue_view.dart';
import 'widgets/artwork_image.dart';

enum _NowPlayingMode { artwork, lyrics, queue }

/// Full-screen Apple Music Now Playing sheet with dynamic blurred backdrop,
/// animated cover art, synced karaoke lyrics, and Up Next queue.
class NowPlayingSheet extends StatefulWidget {
  final PlayerController player;
  final LyricsController lyrics;
  final DownloadController downloads;

  const NowPlayingSheet({
    super.key,
    required this.player,
    required this.lyrics,
    required this.downloads,
  });

  static Future<void> show(
    BuildContext context, {
    required PlayerController player,
    required LyricsController lyrics,
    required DownloadController downloads,
  }) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => NowPlayingSheet(
        player: player,
        lyrics: lyrics,
        downloads: downloads,
      ),
    );
  }

  @override
  State<NowPlayingSheet> createState() => _NowPlayingSheetState();
}

class _NowPlayingSheetState extends State<NowPlayingSheet>
    with SingleTickerProviderStateMixin {
  _NowPlayingMode _mode = _NowPlayingMode.artwork;
  double? _dragValue;
  String? _lastLyricsTrackId;

  // Interactive swipe-down-to-dismiss state
  double _dismissOffset = 0.0;
  bool _isDraggingSheet = false;
  late final AnimationController _snapBackController;
  Animation<double>? _snapBackAnim;

  @override
  void initState() {
    super.initState();
    _snapBackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
        if (_snapBackAnim != null && mounted) {
          setState(() => _dismissOffset = _snapBackAnim!.value);
        }
      });

    final t = widget.player.currentTrack;
    if (t != null) {
      _lastLyricsTrackId = t.id;
      widget.lyrics.loadForTrack(t);
    }
    widget.player.addListener(_onPlayerChanged);
  }

  void _onPlayerChanged() {
    final t = widget.player.currentTrack;
    if (t != null && t.id != _lastLyricsTrackId) {
      _lastLyricsTrackId = t.id;
      widget.lyrics.loadForTrack(t);
    }
  }

  void _handleSheetDragStart(DragStartDetails _) {
    _snapBackController.stop();
    _isDraggingSheet = true;
  }

  void _handleSheetDragUpdate(DragUpdateDetails details) {
    final next = (_dismissOffset + details.delta.dy).clamp(0.0, 900.0);
    if (next != _dismissOffset) {
      setState(() => _dismissOffset = next);
    }
  }

  void _handleSheetDragEnd(DragEndDetails details) {
    _isDraggingSheet = false;
    final velocity = details.primaryVelocity ?? 0.0;
    if (_dismissOffset > 110.0 || velocity > 550.0) {
      Navigator.of(context).pop();
      return;
    }
    _snapBackAnim = Tween<double>(begin: _dismissOffset, end: 0.0).animate(
      CurvedAnimation(parent: _snapBackController, curve: Curves.easeOutCubic),
    );
    _snapBackController.forward(from: 0.0);
  }

  @override
  void dispose() {
    widget.player.removeListener(_onPlayerChanged);
    _snapBackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.player, widget.downloads]),
      builder: (context, _) {
        final track = widget.player.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final palette = widget.player.palette;
        final downloaded = widget.downloads.isDownloaded(track.id);
        final dlTask = widget.downloads.taskFor(track.id);

        final cornerRadius = (_dismissOffset > 0 ? 28.0 : 0.0);

        return Transform.translate(
          offset: Offset(0, _dismissOffset),
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(cornerRadius),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragStart:
                  _mode == _NowPlayingMode.artwork ? _handleSheetDragStart : null,
              onVerticalDragUpdate:
                  _mode == _NowPlayingMode.artwork ? _handleSheetDragUpdate : null,
              onVerticalDragEnd:
                  _mode == _NowPlayingMode.artwork ? _handleSheetDragEnd : null,
              child: AnimatedContainer(
                duration: _isDraggingSheet
                    ? Duration.zero
                    : const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [palette.backdropTop, palette.backdropBottom],
                  ),
                ),
                child: CupertinoPageScaffold(
                  backgroundColor: CupertinoColors.transparent,
                  child: Padding(
                    padding: EdgeInsets.only(top: topPad + 8, bottom: bottomPad + 12),
                    child: Column(
                      children: [
                        // Drag grabber (always supports swipe down in any mode)
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          onVerticalDragStart: _handleSheetDragStart,
                          onVerticalDragUpdate: _handleSheetDragUpdate,
                          onVerticalDragEnd: _handleSheetDragEnd,
                          behavior: HitTestBehavior.opaque,
                          child: SizedBox(
                            width: double.infinity,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Center(
                                child: Container(
                                  width: 42,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: const Color(0x66FFFFFF),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Compact header when in Lyrics or Queue mode (also supports swipe down)
                        if (_mode != _NowPlayingMode.artwork)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onVerticalDragStart: _handleSheetDragStart,
                            onVerticalDragUpdate: _handleSheetDragUpdate,
                            onVerticalDragEnd: _handleSheetDragEnd,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                              child: Row(
                                children: [
                                  ArtworkImage(
                                    thumbs: track.thumbs,
                                    size: 48,
                                    borderRadius: 8,
                                    cdnPx: 226,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          track.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: CupertinoColors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          track.artistLine,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xAAFFFFFF),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    onPressed: () =>
                                        setState(() => _mode = _NowPlayingMode.artwork),
                                    child: const Icon(
                                      CupertinoIcons.xmark_circle_fill,
                                      color: Color(0x88FFFFFF),
                                      size: 26,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Main body: Artwork OR Lyrics OR Queue
                        Expanded(
                          child: switch (_mode) {
                            _NowPlayingMode.artwork =>
                              _buildArtworkStage(context, track, downloaded, dlTask),
                            _NowPlayingMode.lyrics => LyricsView(
                                player: widget.player,
                                lyrics: widget.lyrics,
                              ),
                            _NowPlayingMode.queue => QueueView(player: widget.player),
                          },
                        ),

                        // Scrubber + transport controls (always accessible in artwork mode, compact in others)
                        if (_mode == _NowPlayingMode.artwork) ...[
                          _buildScrubber(),
                          const SizedBox(height: 16),
                          _buildTransportControls(),
                          const SizedBox(height: 22),
                        ] else ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 8),
                            child: _buildTransportControls(compact: true),
                          ),
                        ],

                        // Bottom Apple Music mode bar (Lyrics, Download, Queue)
                        _buildBottomBar(track, downloaded, dlTask),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtworkStage(
    BuildContext context,
    dynamic track,
    bool downloaded,
    DownloadTaskDto? dlTask,
  ) {
    final screenW = MediaQuery.of(context).size.width;
    final artSize = (screenW - 56).clamp(220.0, 360.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          AnimatedScale(
            scale: widget.player.isPlaying ? 1.0 : 0.86,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutBack,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x77000000),
                    blurRadius: 32,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: ArtworkImage(
                thumbs: track.thumbs,
                size: artSize,
                borderRadius: 14,
                cdnPx: 1200,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.artistLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xBBFFFFFF),
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.player.currentStream != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.player.currentStream!.isLocal
                        ? 'OFFLINE'
                        : (widget.player.currentStream!.isHls
                            ? 'HLS AAC'
                            : (widget.player.currentStream!.isOpus ? 'OPUS' : 'AAC')),
                    style: const TextStyle(
                      color: Color(0xDDFFFFFF),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
            ],
          ),
          if (widget.player.error != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x33FF3B30),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x55FF453A), width: 0.7),
              ),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.wifi_slash,
                    color: Color(0xFFFF6961),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.player.error!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    onPressed: widget.player.retryCurrent,
                    child: const Text(
                      'Reintentar',
                      style: TextStyle(
                        color: Color(0xFFFF8A80),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScrubber() {
    final totalMs = widget.player.duration.inMilliseconds;
    final posMs = _dragValue != null
        ? (_dragValue! * totalMs).round()
        : widget.player.position.inMilliseconds;
    final sliderVal =
        totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;
    final remainingMs = (totalMs - posMs).clamp(0, totalMs);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: CupertinoSlider(
              value: sliderVal,
              activeColor: CupertinoColors.white,
              thumbColor: CupertinoColors.white,
              onChanged: (v) => setState(() => _dragValue = v),
              onChangeEnd: (v) {
                setState(() => _dragValue = null);
                if (totalMs > 0) {
                  widget.player.seek(Duration(milliseconds: (v * totalMs).round()));
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _fmtMs(posMs),
                  style: const TextStyle(
                    color: Color(0x99FFFFFF),
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  '-${_fmtMs(remainingMs)}',
                  style: const TextStyle(
                    color: Color(0x99FFFFFF),
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransportControls({bool compact = false}) {
    final playSize = compact ? 36.0 : 46.0;
    final skipSize = compact ? 26.0 : 32.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CupertinoButton(
          onPressed: widget.player.skipPrevious,
          child: Icon(
            CupertinoIcons.backward_fill,
            color: CupertinoColors.white,
            size: skipSize,
          ),
        ),
        SizedBox(width: compact ? 24 : 36),
        if (widget.player.loadingTrack)
          SizedBox(
            width: playSize,
            height: playSize,
            child: const Center(child: CupertinoActivityIndicator(radius: 14)),
          )
        else
          CupertinoButton(
            onPressed: widget.player.togglePlayPause,
            child: Icon(
              widget.player.isPlaying
                  ? CupertinoIcons.pause_fill
                  : CupertinoIcons.play_fill,
              color: CupertinoColors.white,
              size: playSize,
            ),
          ),
        SizedBox(width: compact ? 24 : 36),
        CupertinoButton(
          onPressed: widget.player.skipNext,
          child: Icon(
            CupertinoIcons.forward_fill,
            color: CupertinoColors.white,
            size: skipSize,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(dynamic track, bool downloaded, DownloadTaskDto? dlTask) {
    final downloading = dlTask?.status == DownloadStatus.downloading;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _ModeButton(
            icon: CupertinoIcons.quote_bubble_fill,
            active: _mode == _NowPlayingMode.lyrics,
            onTap: () => setState(() {
              _mode = _mode == _NowPlayingMode.lyrics
                  ? _NowPlayingMode.artwork
                  : _NowPlayingMode.lyrics;
            }),
          ),
          if (downloading)
            const CupertinoActivityIndicator(radius: 10)
          else
            _ModeButton(
              icon: downloaded
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.cloud_download,
              active: downloaded,
              onTap: () {
                if (!downloaded) {
                  widget.downloads.downloadTrack(track);
                }
              },
            ),
          _ModeButton(
            icon: CupertinoIcons.list_bullet,
            active: _mode == _NowPlayingMode.queue,
            onTap: () => setState(() {
              _mode = _mode == _NowPlayingMode.queue
                  ? _NowPlayingMode.artwork
                  : _NowPlayingMode.queue;
            }),
          ),
        ],
      ),
    );
  }

  static String _fmtMs(int ms) {
    final totalSecs = (ms / 1000).floor().clamp(0, 86400);
    final m = totalSecs ~/ 60;
    final s = totalSecs % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 36,
        decoration: BoxDecoration(
          color: active ? const Color(0x33FFFFFF) : CupertinoColors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 22,
          color: active ? CupertinoColors.white : const Color(0x99FFFFFF),
        ),
      ),
    );
  }
}

