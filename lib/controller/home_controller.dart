import 'package:flutter/foundation.dart';

import '../dao/ytm_dao.dart';
import '../dto/track_dto.dart';

class HomeController extends ChangeNotifier {
  final YtmDao _ytmDao;

  HomePageDto _page = const HomePageDto();
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  String? _activeChipParams;

  HomeController(this._ytmDao);

  HomePageDto get page => _page;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  String? get error => _error;
  String? get activeChipParams => _activeChipParams;

  Future<void> load({String? chipParams}) async {
    _loading = true;
    _error = null;
    _activeChipParams = chipParams;
    notifyListeners();
    try {
      _page = await _ytmDao.fetchHome(params: chipParams);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('SocketException') ||
          msg.contains('Failed host lookup') ||
          msg.contains('ClientException') ||
          msg.contains('TimeoutException')) {
        _error = 'Sin conexión a internet. Revisa tu red o escucha tu música descargada en Biblioteca.';
      } else {
        _error = 'No se pudo cargar el inicio. Toca Reintentar.';
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    final token = _page.continuation;
    if (_loadingMore || token == null || token.isEmpty) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final more = await _ytmDao.fetchHomeMore(token);
      _page = HomePageDto(
        chips: _page.chips,
        shelves: [..._page.shelves, ...more.shelves],
        continuation: more.continuation,
      );
    } catch (_) {
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }
}

