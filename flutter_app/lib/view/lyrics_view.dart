import 'package:flutter/cupertino.dart';

import '../../controller/lyrics_controller.dart';
import '../../controller/player_controller.dart';
import '../../dto/lyrics_dto.dart';

/// Apple Music-style synced Karaoke Lyrics view.
/// Supports syllable/word-by-word highlight, line sync, instrumental dots,
/// tap-to-seek, provider switcher, timing offset, and translation.
class LyricsView extends StatefulWidget {
  final PlayerController player;
  final LyricsController lyrics;

  const LyricsView({
    super.key,
    required this.player,
    required this.lyrics,
  });

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _lineKeys = {};
  int _lastActiveIndex = -1;
  DateTime? _userScrolledAt;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _maybeAutoScroll(int activeIndex) {
    if (activeIndex < 0 || activeIndex == _lastActiveIndex) return;
    _lastActiveIndex = activeIndex;

    // Pause auto-scroll briefly when user manually scrolled (matching ytm-rs)
    if (_userScrolledAt != null &&
        DateTime.now().difference(_userScrolledAt!) < const Duration(seconds: 6)) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _lineKeys[activeIndex]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.32,
          duration: const Duration(milliseconds: 650),
          curve: const Cubic(0.86, 0.0, 0.2, 1.0),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.player, widget.lyrics]),
      builder: (context, _) {
        if (widget.lyrics.loading) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoActivityIndicator(radius: 13),
                SizedBox(height: 12),
                Text(
                  'Buscando letras...',
                  style: TextStyle(color: Color(0xBBFFFFFF), fontSize: 15),
                ),
              ],
            ),
          );
        }

        final l = widget.lyrics.activeLyrics;
        if (l == null || l.lines.isEmpty) {
          return const Center(
            child: Text(
              'No hay letras disponibles para esta canción.',
              style: TextStyle(color: Color(0xAAFFFFFF), fontSize: 16),
              textAlign: TextAlign.center,
            ),
          );
        }

        final activeIdx = widget.lyrics.activeLineIndex(widget.player.position);
        final effMs = widget.lyrics.effectiveTimeMs(widget.player.position);
        _maybeAutoScroll(activeIdx);

        return Column(
          children: [
            _buildToolbar(context, l),
            Expanded(
              child: NotificationListener<ScrollStartNotification>(
                onNotification: (n) {
                  if (n.dragDetails != null) {
                    _userScrolledAt = DateTime.now();
                  }
                  return false;
                },
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
                  itemCount: l.lines.length + (l.songwriters.isNotEmpty ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == l.lines.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 28),
                        child: Text(
                          'Compositores: ${l.songwriters.join(', ')}',
                          style: const TextStyle(
                            color: Color(0x77FFFFFF),
                            fontSize: 13,
                          ),
                        ),
                      );
                    }

                    final line = l.lines[index];
                    final isActive = l.sync == LyricsSyncType.none || index == activeIdx;
                    final isPast = l.sync != LyricsSyncType.none && index < activeIdx;
                    final key = _lineKeys.putIfAbsent(index, () => GlobalKey());

                    final trans = widget.lyrics.showTranslation
                        ? widget.lyrics.extras?.translated.elementAtOrNull(index)
                        : null;
                    final roman = widget.lyrics.showTranslation
                        ? widget.lyrics.extras?.romanized.elementAtOrNull(index)
                        : null;

                    return Container(
                      key: key,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (l.sync != LyricsSyncType.none) {
                            widget.player.seek(Duration(milliseconds: line.startMs));
                          }
                        },
                        child: _LyricLineWidget(
                          line: line,
                          syncType: l.sync,
                          isActive: isActive,
                          isPast: isPast,
                          effectiveMs: effMs,
                          translation: trans,
                          romanization: roman,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolbar(BuildContext context, LyricsDto l) {
    final offsetSec = widget.lyrics.currentOffsetMs / 1000.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          // Provider picker pill
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            minimumSize: Size.zero,
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(14),
            onPressed: widget.lyrics.lyricsSet.sources.length > 1
                ? () => _showProviderPicker(context)
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.provider.displayName,
                  style: const TextStyle(color: CupertinoColors.white, fontSize: 12),
                ),
                if (widget.lyrics.lyricsSet.sources.length > 1) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    CupertinoIcons.chevron_down,
                    size: 12,
                    color: CupertinoColors.white,
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          // Offset controls (-0.1s / +0.1s)
          if (l.sync != LyricsSyncType.none) ...[
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              onPressed: () => widget.lyrics.adjustOffsetMs(-100),
              child: const Text(
                '-0.1s',
                style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
              ),
            ),
            Text(
              '${offsetSec >= 0 ? '+' : ''}${offsetSec.toStringAsFixed(1)}s',
              style: const TextStyle(color: Color(0x88FFFFFF), fontSize: 11),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              onPressed: () => widget.lyrics.adjustOffsetMs(100),
              child: const Text(
                '+0.1s',
                style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
              ),
            ),
          ],
          // Translation toggle
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            onPressed: widget.lyrics.translating
                ? null
                : () => widget.lyrics.toggleTranslation(targetLang: 'es'),
            child: widget.lyrics.translating
                ? const CupertinoActivityIndicator(radius: 7)
                : Icon(
                    CupertinoIcons.globe,
                    size: 18,
                    color: widget.lyrics.showTranslation
                        ? CupertinoColors.white
                        : const Color(0x88FFFFFF),
                  ),
          ),
        ],
      ),
    );
  }

  void _showProviderPicker(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Fuente de letras'),
        actions: [
          for (final src in widget.lyrics.lyricsSet.sources)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(ctx);
                widget.lyrics.selectProvider(src.provider);
              },
              child: Text(src.provider.displayName),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
      ),
    );
  }
}

class _LyricLineWidget extends StatelessWidget {
  final LyricLineDto line;
  final LyricsSyncType syncType;
  final bool isActive;
  final bool isPast;
  final int effectiveMs;
  final String? translation;
  final String? romanization;

  const _LyricLineWidget({
    required this.line,
    required this.syncType,
    required this.isActive,
    required this.isPast,
    required this.effectiveMs,
    this.translation,
    this.romanization,
  });

  @override
  Widget build(BuildContext context) {
    final alignRight = line.agent == 'v2';

    if (line.instrumental) {
      if (!isActive) return const SizedBox(height: 8);
      final progress = line.durMs > 0
          ? ((effectiveMs - line.startMs) / line.durMs).clamp(0.0, 1.0)
          : 0.5;
      return Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final lit = progress >= (i + 0.5) / 3.0;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(right: 8),
              width: lit ? 10 : 8,
              height: lit ? 10 : 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: lit ? CupertinoColors.white : const Color(0x44FFFFFF),
              ),
            );
          }),
        ),
      );
    }

    final opacity = isActive ? 1.0 : (isPast ? 0.36 : 0.44);

    return AnimatedScale(
      scale: isActive ? 1.0 : 0.95,
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: opacity,
        duration: const Duration(milliseconds: 220),
        child: Column(
          crossAxisAlignment:
              alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (syncType == LyricsSyncType.word &&
                isActive &&
                line.parts.isNotEmpty)
              _buildWordSyncedLine()
            else
              Text(
                line.text,
                textAlign: alignRight ? TextAlign.right : TextAlign.left,
                style: TextStyle(
                  color: CupertinoColors.white,
                  fontSize: syncType == LyricsSyncType.none ? 20 : 27,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
            if (romanization != null && romanization!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                romanization!,
                textAlign: alignRight ? TextAlign.right : TextAlign.left,
                style: const TextStyle(
                  color: Color(0x99FFFFFF),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (translation != null && translation!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                translation!,
                textAlign: alignRight ? TextAlign.right : TextAlign.left,
                style: const TextStyle(
                  color: Color(0xBBFFFFFF),
                  fontSize: 16.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWordSyncedLine() {
    final mainParts = line.parts.where((p) => !p.isBackground).toList();
    final bgParts = line.parts.where((p) => p.isBackground).toList();

    Widget buildSpans(List<LyricPartDto> parts, double fontSize) {
      return Text.rich(
        TextSpan(
          children: [
            for (final p in parts)
              TextSpan(
                text: p.text,
                style: TextStyle(
                  color: _wordColor(p),
                  fontSize: fontSize,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment:
          line.agent == 'v2' ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        buildSpans(mainParts, 27),
        if (bgParts.isNotEmpty) ...[
          const SizedBox(height: 4),
          buildSpans(bgParts, 18),
        ],
      ],
    );
  }

  Color _wordColor(LyricPartDto p) {
    if (effectiveMs < p.startMs) return const Color(0x66FFFFFF);
    if (p.durMs <= 0 || effectiveMs >= p.endMs) return CupertinoColors.white;
    final t = ((effectiveMs - p.startMs) / p.durMs).clamp(0.0, 1.0);
    return Color.lerp(const Color(0x77FFFFFF), CupertinoColors.white, t)!;
  }
}

