import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../dao/art_dao.dart';
import '../dao/audio_proxy_dao.dart';
import '../dao/download_dao.dart';
import '../dao/stream_dao.dart';
import '../dao/ytm_dao.dart';
import '../dto/download_dto.dart';
import '../dto/stream_dto.dart';
import '../dto/track_dto.dart';

enum PlaybackRepeatMode { off, all, one }

class PlayerController extends ChangeNotifier {
  final StreamDao _streamDao;
  final AudioProxyDao _audioProxy;
  final YtmDao _ytmDao;
  final DownloadDao _downloadDao;
  final ArtDao _artDao;

  final AudioPlayer _player = AudioPlayer();

  List<TrackDto> _queue = [];
  int _currentIndex = -1;
  bool _loadingTrack = false;
  bool _shuffle = false;
  PlaybackRepeatMode _repeat = PlaybackRepeatMode.off;
  bool _autoplayRadio = true;
  String? _error;
  ArtPaletteDto _palette = ArtPaletteDto.fallback;
  ResolvedAudioDto? _currentStream;
  int _playGeneration = 0;

  Duration _position = Duration.zero;
  Duration _buffered = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;

  final List<StreamSubscription<dynamic>> _subs = [];

  PlayerController(
    this._streamDao,
    this._audioProxy,
    this._ytmDao,
    this._downloadDao,
    this._artDao,
  ) {
    _initAudioSession();
    _subs.add(_player.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    }));
    _subs.add(_player.bufferedPositionStream.listen((buf) {
      _buffered = buf;
      notifyListeners();
    }));
    _subs.add(_player.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    }));
    _subs.add(_player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _onTrackCompleted();
      }
      notifyListeners();
    }));
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}
  }

  TrackDto? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;

  List<TrackDto> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  bool get loadingTrack => _loadingTrack;
  bool get isPlaying => _isPlaying;
  bool get shuffle => _shuffle;
  PlaybackRepeatMode get repeat => _repeat;
  bool get autoplayRadio => _autoplayRadio;
  String? get error => _error;
  ArtPaletteDto get palette => _palette;
  ResolvedAudioDto? get currentStream => _currentStream;
  Duration get position => _position;
  Duration get buffered => _buffered;
  Duration get duration => _duration;

  Stream<Duration> get positionStream => _player.positionStream;

  Future<void> playTrack(TrackDto track, {List<TrackDto>? contextQueue}) async {
    if (contextQueue != null && contextQueue.isNotEmpty) {
      _queue = List<TrackDto>.from(contextQueue);
      final idx = _queue.indexWhere((t) => t.id == track.id);
      if (idx >= 0) {
        _currentIndex = idx;
      } else {
        _queue.insert(0, track);
        _currentIndex = 0;
      }
    } else {
      _queue = [track];
      _currentIndex = 0;
    }
    await _loadAndPlayCurrent();

    // Seed radio automatically if playing a single track
    if ((contextQueue == null || contextQueue.length <= 1) && _autoplayRadio) {
      _appendRadio(track.id);
    }
  }

  Future<void> playQueue(List<TrackDto> tracks, {int startIndex = 0, bool shuffled = false}) async {
    if (tracks.isEmpty) return;
    _queue = List<TrackDto>.from(tracks);
    _shuffle = shuffled;
    if (shuffled) {
      _queue.shuffle(Random());
      _currentIndex = 0;
    } else {
      _currentIndex = startIndex.clamp(0, _queue.length - 1);
    }
    await _loadAndPlayCurrent();
  }

  void addToQueue(TrackDto track) {
    _queue.add(track);
    notifyListeners();
  }

  void playNextInQueue(TrackDto track) {
    if (_queue.isEmpty) {
      playTrack(track);
      return;
    }
    final insertAt = (_currentIndex + 1).clamp(0, _queue.length);
    _queue.insert(insertAt, track);
    notifyListeners();
  }

  Future<void> jumpToIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    await _loadAndPlayCurrent();
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> seek(Duration pos) async {
    await _player.seek(pos);
  }

  Future<void> skipNext() async {
    if (_queue.isEmpty) return;
    if (_shuffle && _queue.length > 1) {
      final rng = Random();
      int nextIdx;
      do {
        nextIdx = rng.nextInt(_queue.length);
      } while (nextIdx == _currentIndex);
      _currentIndex = nextIdx;
      await _loadAndPlayCurrent();
      return;
    }
    if (_currentIndex + 1 < _queue.length) {
      _currentIndex++;
      await _loadAndPlayCurrent();
    } else if (_repeat == PlaybackRepeatMode.all) {
      _currentIndex = 0;
      await _loadAndPlayCurrent();
    }
  }

  Future<void> skipPrevious() async {
    if (_position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      _currentIndex--;
      await _loadAndPlayCurrent();
    } else if (_repeat == PlaybackRepeatMode.all && _queue.isNotEmpty) {
      _currentIndex = _queue.length - 1;
      await _loadAndPlayCurrent();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = switch (_repeat) {
      PlaybackRepeatMode.off => PlaybackRepeatMode.all,
      PlaybackRepeatMode.all => PlaybackRepeatMode.one,
      PlaybackRepeatMode.one => PlaybackRepeatMode.off,
    };
    notifyListeners();
  }

  void toggleAutoplayRadio() {
    _autoplayRadio = !_autoplayRadio;
    notifyListeners();
  }

  Future<void> _onTrackCompleted() async {
    if (_repeat == PlaybackRepeatMode.one) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    if (_currentIndex + 1 < _queue.length || _repeat == PlaybackRepeatMode.all || _shuffle) {
      await skipNext();
    }
  }

  Future<void> _loadAndPlayCurrent() async {
    final track = currentTrack;
    if (track == null) return;
    final gen = ++_playGeneration;

    _loadingTrack = true;
    _error = null;
    _position = Duration.zero;
    _buffered = Duration.zero;
    _duration = Duration(seconds: track.durationSeconds ?? 0);
    notifyListeners();

    // Update dynamic Apple Music palette in background
    _updatePalette(track);

    try {
      await _player.stop();
      if (gen != _playGeneration) return;

      // 1. Offline downloaded file takes priority
      final offline = _downloadDao.getEntry(track.id);
      if (offline != null) {
        _currentStream = ResolvedAudioDto(
          sourceType: AudioSourceType.localFile,
          urlOrPath: offline.audioPath,
          durationMs: offline.durationMs,
          loudnessDb: offline.loudnessDb,
        );
        await _player.setFilePath(offline.audioPath);
        if (gen != _playGeneration) return;
        await _player.play();
        return;
      }

      // 2. Online resolution (VISIONOS progressive AAC-LC via local 127.0.0.1 range proxy -> fallback HLS)
      final resolved = await _streamDao.resolveAudio(track.id, preferOpus: false);
      if (gen != _playGeneration) return;
      _currentStream = resolved;

      try {
        if (resolved.isHls) {
          await _player.setAudioSource(
            AudioSource.uri(
              Uri.parse(resolved.urlOrPath),
              headers: resolved.headers,
            ),
          );
        } else {
          final proxyUri = await _audioProxy.register(resolved);
          if (gen != _playGeneration) return;
          await _player.setAudioSource(AudioSource.uri(proxyUri));
        }
      } catch (_) {
        // Fallback to VISIONOS HLS if progressive proxy failed
        if (!resolved.isHls) {
          final hls = await _streamDao.resolveHlsAudio(track.id);
          if (gen != _playGeneration) return;
          _currentStream = hls;
          await _player.setAudioSource(
            AudioSource.uri(Uri.parse(hls.urlOrPath), headers: hls.headers),
          );
        } else {
          rethrow;
        }
      }

      if (gen != _playGeneration) return;
      await _player.play();
    } catch (e) {
      if (gen == _playGeneration) {
        _error = e.toString();
      }
    } finally {
      if (gen == _playGeneration) {
        _loadingTrack = false;
        notifyListeners();
      }
    }
  }

  Future<void> _updatePalette(TrackDto track) async {
    final offline = _downloadDao.getEntry(track.id);
    if (offline?.coverPath != null) {
      final f = File(offline!.coverPath!);
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        _palette = _artDao.extractPaletteFromBytes(bytes);
        notifyListeners();
        return;
      }
    }
    final coverUrl = ArtDao.bestCoverUrl(track.thumbs, px: 120);
    _palette = await _artDao.extractPaletteFromUrl(coverUrl);
    notifyListeners();
  }

  Future<void> _appendRadio(String seedVideoId) async {
    try {
      final tracks = await _ytmDao.fetchRadio(seedVideoId, limit: 20);
      final existingIds = _queue.map((t) => t.id).toSet();
      final fresh = tracks.where((t) => !existingIds.contains(t.id)).toList();
      if (fresh.isNotEmpty) {
        _queue.addAll(fresh);
        notifyListeners();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
