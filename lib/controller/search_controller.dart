import 'dart:async';

import 'package:flutter/foundation.dart';

import '../dao/ytm_dao.dart';
import '../dto/track_dto.dart';

enum SearchTab { songs, albums, artists, playlists, videos }

class MusicSearchController extends ChangeNotifier {
  final YtmDao _ytmDao;

  String _query = '';
  SearchTab _tab = SearchTab.songs;
  List<SearchSuggestionDto> _suggestions = const [];
  SearchResultsDto? _results;
  bool _searching = false;
  String? _error;
  Timer? _debounce;
  int _suggestRound = 0;

  MusicSearchController(this._ytmDao);

  String get query => _query;
  SearchTab get tab => _tab;
  List<SearchSuggestionDto> get suggestions => _suggestions;
  SearchResultsDto? get results => _results;
  bool get searching => _searching;
  String? get error => _error;

  void setTab(SearchTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    notifyListeners();
  }

  void onQueryChanged(String value) {
    _query = value;
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      _suggestions = const [];
      _results = null;
      _error = null;
      notifyListeners();
      return;
    }
    notifyListeners();
    _debounce = Timer(const Duration(milliseconds: 260), () async {
      final round = ++_suggestRound;
      try {
        final list = await _ytmDao.suggestions(value.trim());
        if (round == _suggestRound) {
          _suggestions = list;
          notifyListeners();
        }
      } catch (_) {}
    });
  }

  Future<void> submitSearch(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return;
    _debounce?.cancel();
    _query = q;
    _suggestions = const [];
    _searching = true;
    _error = null;
    notifyListeners();

    try {
      _results = await _ytmDao.searchAll(q);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('SocketException') ||
          msg.contains('Failed host lookup') ||
          msg.contains('ClientException') ||
          msg.contains('TimeoutException')) {
        _error = 'Sin conexión a internet. Revisa tu red para buscar música.';
      } else {
        _error = 'No se pudo completar la búsqueda. Intenta de nuevo.';
      }
    } finally {
      _searching = false;
      notifyListeners();
    }
  }

  void clear() {
    _debounce?.cancel();
    _query = '';
    _suggestions = const [];
    _results = null;
    _error = null;
    _searching = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

