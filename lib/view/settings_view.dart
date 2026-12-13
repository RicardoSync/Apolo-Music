import 'dart:io';

import 'package:flutter/cupertino.dart';

import '../app/apple_music_theme.dart';
import '../controller/download_controller.dart';
import '../controller/equalizer_controller.dart';
import '../controller/play_history_controller.dart';
import '../controller/player_controller.dart';
import '../dto/stream_dto.dart';
import '../controller/profile_controller.dart';
import '../dao/backup_dao.dart';
import '../dao/playback_settings_dao.dart';
import '../dao/update_dao.dart';
import '../dao/ytm_dao.dart';
import '../dto/profile_dto.dart';
import 'about_view.dart';
import 'feedback_view.dart';
import 'profile_view.dart';
import 'widgets/equalizer_sheet.dart';
import 'widgets/profile_switcher_sheet.dart';
import 'widgets/whatsapp_invite_dialog.dart';

/// Apple Music-style Settings screen allowing the user to update their profile
/// name & avatar, import songs saved from previous app versions, and manage
/// local database backups.
class SettingsView extends StatefulWidget {
  final ProfileController profiles;
  final DownloadController downloads;
  final EqualizerController? equalizer;
  final PlayerController? player;
  final YtmDao? ytmDao;
  final PlayHistoryController? history;

  const SettingsView({
    super.key,
    required this.profiles,
    required this.downloads,
    this.equalizer,
    this.player,
    this.ytmDao,
    this.history,
  });

  static Future<void> open(
    BuildContext context, {
    required ProfileController profiles,
    required DownloadController downloads,
    EqualizerController? equalizer,
    PlayerController? player,
    YtmDao? ytmDao,
    PlayHistoryController? history,
  }) {
    return Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => SettingsView(
          profiles: profiles,
          downloads: downloads,
          equalizer: equalizer,
          player: player,
          ytmDao: ytmDao,
          history: history,
        ),
      ),
    );
  }

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  bool _importing = false;
  bool _backingUp = false;
  String? _importMsg;
  String? _recoverMsg;
  String? _storageMsg;
  BackupStatusInfo? _backupInfo;

  @override
  void initState() {
    super.initState();
    _loadBackupStatus();
  }

  Future<void> _loadBackupStatus() async {
    final info = await BackupDao.getStatus();
    if (mounted) {
      setState(() => _backupInfo = info);
    }
  }

  /// "Teléfono" or "Tarjeta SD" for the current music folder.
  String get _storageLabel {
    final path = _backupInfo?.musicBasePath ?? '';
    final onSd = path.startsWith('/storage/') && !path.startsWith('/storage/emulated/');
    return onSd ? 'Tarjeta SD' : 'Teléfono';
  }

  Future<void> _chooseStorage() async {
    setState(() => _storageMsg = null);
    final options = await BackupDao.musicStorageOptions();
    if (!mounted) return;
    final now = _backupInfo?.musicBasePath;
    if (now != null &&
        _storageLabel == 'Teléfono' &&
        !options.any((o) => o.path == now)) {
      options.insert(0, MusicStorageOption(label: 'Teléfono', path: now));
    }
    if (!options.any((o) => o.removable)) {
      setState(() => _storageMsg =
          'No detectamos una tarjeta SD. Insértala y vuelve a intentarlo.');
      return;
    }
    final current = _backupInfo?.musicBasePath;
    final picked = await showCupertinoModalPopup<MusicStorageOption>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Guardar descargas en'),
        message: const Text(
            'Las canciones que ya descargaste se moverán a la nueva ubicación.'),
        actions: [
          for (final o in options)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(ctx, o),
              child: Text(o.path == current ? '${o.label}  ✓' : o.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
      ),
    );
    if (picked == null || picked.path == current || !mounted) return;

    if (picked.wipedOnUninstall) {
      final ok = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Ojo con la tarjeta SD'),
          content: const Text(
              'Android solo deja a Apolo guardar en su carpeta de la tarjeta. '
              'Si desinstalas la app, esas canciones se borran.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Usar SD'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    final error = await widget.downloads.moveMusicTo(picked.path);
    await _loadBackupStatus();
    if (!mounted) return;
    setState(() => _storageMsg =
        error ?? 'Listo: tus descargas ahora se guardan en ${picked.label}.');
  }

  Future<void> _importSongs() async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _importMsg = 'Buscando canciones en versiones anteriores...';
    });
    final count = await widget.downloads.importFromOtherVersions();
    await _loadBackupStatus();
    if (!mounted) return;
    setState(() {
      _importing = false;
      _importMsg = count > 0
          ? 'Se importaron $count canciones a tu biblioteca.'
          : 'No se encontraron canciones nuevas en otras rutas.';
    });
  }

  Future<void> _recoverSongs() async {
    setState(() => _recoverMsg = null);
    final recovered = await widget.downloads.recoverMissingDownloads();
    if (!mounted) return;
    final failed = widget.downloads.recoverFailed;
    setState(() {
      _recoverMsg = recovered == 0 && failed == 0
          ? 'No hay canciones perdidas: tu biblioteca está completa.'
          : 'Se recuperaron $recovered canciones.'
              '${failed > 0 ? ' $failed no se pudieron descargar; inténtalo más tarde.' : ''}';
    });
  }

  Future<void> _backupNow() async {
    if (_backingUp) return;
    setState(() => _backingUp = true);
    final info = await BackupDao.backupAll(reason: 'manual_settings');
    if (!mounted) return;
    setState(() {
      _backingUp = false;
      if (info != null) _backupInfo = info;
    });
  }

  /// Photo, name and "Ver perfil": editing lives in the Profile page.
  Widget _profileRow(BuildContext context, ProfileDto active, File? avatar) {
    final canOpen = widget.history != null &&
        widget.player != null &&
        widget.ytmDao != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: !canOpen
          ? null
          : () => ProfileView.open(
                context,
                profiles: widget.profiles,
                history: widget.history!,
                downloads: widget.downloads,
                player: widget.player!,
                ytmDao: widget.ytmDao!,
              ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppleMusicTheme.surface(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active.color,
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: avatar != null
                  ? Image.file(avatar, width: 58, height: 58, fit: BoxFit.cover)
                  : Text(
                      active.initials,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    active.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppleMusicTheme.labelPrimary(context),
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Foto, nombre, tus artistas y estadísticas',
                    style: TextStyle(
                      color: AppleMusicTheme.labelSecondary(context),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (canOpen)
              Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: AppleMusicTheme.labelTertiary(context),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppleMusicTheme.bg(context);
    final secondary = AppleMusicTheme.labelSecondary(context);

    return CupertinoPageScaffold(
      backgroundColor: bg,
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.profiles, widget.downloads]),
        builder: (context, _) {
          final active = widget.profiles.activeProfile;
          final existingAvatar = active.avatarPath != null &&
                  File(active.avatarPath!).existsSync()
              ? File(active.avatarPath!)
              : null;
          final d = widget.downloads;
          final note = [?_storageMsg, ?_importMsg, if (!d.recovering) ?_recoverMsg];

          return CustomScrollView(
            slivers: [
              CupertinoSliverNavigationBar(
                largeTitle: const Text('Ajustes'),
                border: null,
                backgroundColor: bg.withValues(alpha: 0.85),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: _profileRow(context, active, existingAvatar),
                ),
              ),
              SliverList.list(
                children: [
                  _section(
                    context,
                    header: 'Cuenta',
                    children: [
                      _tile(
                        context,
                        icon: CupertinoIcons.person_2_fill,
                        color: const Color(0xFF5E5CE6),
                        title: 'Cambiar de perfil',
                        info: '${widget.profiles.profiles.length}',
                        onTap: () => ProfileSwitcherSheet.show(
                          context,
                          profiles: widget.profiles,
                        ),
                      ),
                    ],
                  ),
                  if (widget.player != null) ...[
                    _sectionHeader(context, 'Reproducción'),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _PlaybackSettingsCard(
                        player: widget.player!,
                        surface: AppleMusicTheme.surface(context),
                      ),
                    ),
                  ],
                  if (widget.equalizer != null)
                    _section(
                      context,
                      header: 'Sonido',
                      children: [
                        ListenableBuilder(
                          listenable: widget.equalizer!,
                          builder: (context, _) => _tile(
                            context,
                            icon: CupertinoIcons.slider_horizontal_3,
                            color: const Color(0xFFFF9F0A),
                            title: 'Ecualizador',
                            info: widget.equalizer!.enabled
                                ? widget.equalizer!.presetName
                                : 'Desactivado',
                            onTap: () =>
                                EqualizerSheet.show(context, widget.equalizer!),
                          ),
                        ),
                      ],
                    ),
                  _section(
                    context,
                    header: 'Descargas',
                    footer: note.isEmpty ? null : note.join('\n'),
                    children: [
                      if (Platform.isAndroid)
                        _tile(
                          context,
                          icon: CupertinoIcons.device_phone_portrait,
                          color: const Color(0xFF30B0C7),
                          title: 'Guardar descargas en',
                          info: d.moving
                              ? (d.moveTotal > 0
                                  ? 'Moviendo ${d.moveDone}/${d.moveTotal}'
                                  : 'Preparando…')
                              : _storageLabel,
                          onTap: d.moving ? null : _chooseStorage,
                        ),
                      _tile(
                        context,
                        icon: CupertinoIcons.arrow_counterclockwise,
                        color: const Color(0xFF34C759),
                        title: 'Recuperar canciones perdidas',
                        info: d.recovering
                            ? (d.recoverTotal > 0
                                ? '${d.recoverDone} de ${d.recoverTotal}'
                                : 'Buscando…')
                            : null,
                        busy: d.recovering,
                        onTap: d.recovering ? null : _recoverSongs,
                      ),
                      _tile(
                        context,
                        icon: CupertinoIcons.tray_arrow_down_fill,
                        color: const Color(0xFF0A84FF),
                        title: 'Importar de otra versión',
                        busy: _importing,
                        onTap: _importing ? null : _importSongs,
                      ),
                    ],
                  ),
                  _section(
                    context,
                    header: 'Respaldo',
                    footer: _backupInfo == null
                        ? null
                        : 'Música: ${_backupInfo!.musicBasePath}\n'
                            'Respaldo: ${_backupInfo!.backupPath}',
                    children: [
                      _tile(
                        context,
                        icon: CupertinoIcons.lock_shield_fill,
                        color: const Color(0xFF8E8E93),
                        title: 'Respaldar base de datos ahora',
                        busy: _backingUp,
                        onTap: _backingUp ? null : _backupNow,
                      ),
                    ],
                  ),
                  _section(
                    context,
                    header: 'Apolo',
                    children: [
                      _tile(
                        context,
                        icon: CupertinoIcons.info_circle_fill,
                        color: AppleMusicTheme.accent,
                        title: 'Información y actualizaciones',
                        onTap: () => AboutView.open(
                          context,
                          player: widget.player,
                          history: widget.history,
                          downloads: widget.downloads,
                          userName: widget.profiles.activeProfile.name,
                        ),
                      ),
                      _tile(
                        context,
                        icon: CupertinoIcons.chat_bubble_2_fill,
                        color: const Color(0xFFBF5AF2),
                        title: 'Enviar comentarios',
                        onTap: () => FeedbackView.open(context),
                      ),
                      _tile(
                        context,
                        icon: CupertinoIcons.person_3_fill,
                        color: WhatsAppCommunity.whatsappGreen,
                        title: 'Comunidad en WhatsApp',
                        external: true,
                        onTap: WhatsAppCommunity.openChannel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: Text(
                      'Apolo Music · Versión ${UpdateDao.currentVersion}',
                      style: TextStyle(color: secondary, fontSize: 12.5),
                    ),
                  ),
                  SizedBox(height: 140 + MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 7),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            color: AppleMusicTheme.labelSecondary(context),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      );

  /// iOS Settings-style group: caps header, rounded card, optional footer.
  Widget _section(
    BuildContext context, {
    required String header,
    String? footer,
    required List<Widget> children,
  }) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Container(
          margin: const EdgeInsets.only(left: 58),
          height: 0.5,
          color: AppleMusicTheme.separator(context),
        ));
      }
      rows.add(children[i]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(context, header),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppleMusicTheme.surface(context),
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: rows),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 7, 32, 0),
            child: Text(
              footer,
              style: TextStyle(
                color: AppleMusicTheme.labelSecondary(context),
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
      ],
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    String? info,
    bool busy = false,
    bool external = false,
    VoidCallback? onTap,
  }) {
    return CupertinoListTile(
      backgroundColorActivated: AppleMusicTheme.surfaceElevated(context),
      leading: SettingsIconBadge(icon: icon, color: color),
      title: Text(
        title,
        style: TextStyle(color: AppleMusicTheme.labelPrimary(context)),
      ),
      additionalInfo: info == null ? null : Text(info),
      trailing: busy
          ? const CupertinoActivityIndicator(radius: 9)
          : external
              ? Icon(CupertinoIcons.arrow_up_right,
                  size: 15, color: AppleMusicTheme.labelTertiary(context))
              : const CupertinoListTileChevron(),
      onTap: onTap,
    );
  }
}

/// Colored rounded square with a white glyph, like iOS Settings rows.
class SettingsIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const SettingsIconBadge({super.key, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 29,
      height: 29,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Icon(icon, size: 17, color: CupertinoColors.white),
    );
  }
}

/// Crossfade, streaming quality per network and offline behavior.
class _PlaybackSettingsCard extends StatelessWidget {
  final PlayerController player;
  final Color surface;

  const _PlaybackSettingsCard({required this.player, required this.surface});

  static const List<int> _fades = [0, 3, 5, 8, 12];

  Future<T?> _pick<T>(
    BuildContext context, {
    required String title,
    String? message,
    required List<T> values,
    required T current,
    required String Function(T) label,
  }) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        message: message == null ? null : Text(message),
        actions: [
          for (final v in values)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(ctx, v),
              child: Text(v == current ? '${label(v)}  ✓' : label(v)),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
      ),
    );
  }

  static String _fadeLabel(int s) => s == 0 ? 'Apagado' : '$s segundos';

  Future<void> _pickQuality(BuildContext context, {required bool mobile}) async {
    final current =
        mobile ? player.settings.mobileQuality : player.settings.wifiQuality;
    final q = await _pick<StreamQuality>(
      context,
      title: mobile ? 'Calidad con datos móviles' : 'Calidad con Wi-Fi',
      message: mobile
          ? 'Ahorro de datos gasta cerca de una cuarta parte. Las descargas '
              'siempre se guardan en la mejor calidad.'
          : null,
      values: StreamQuality.values,
      current: current,
      label: (q) => '${q.label} · ${q.detail}',
    );
    if (q == null) return;
    mobile ? player.setMobileQuality(q) : player.setWifiQuality(q);
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppleMusicTheme.labelPrimary(context);
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListenableBuilder(
        listenable: player,
        builder: (context, _) {
          final st = player.settings;
          return Column(
            children: [
              CupertinoListTile(
                leading: const SettingsIconBadge(
                    icon: CupertinoIcons.waveform_path,
                    color: Color(0xFFFF375F)),
                title: Text('Fundido entre canciones',
                    style: TextStyle(color: primary)),
                additionalInfo: Text(_fadeLabel(st.crossfadeSeconds)),
                trailing: const CupertinoListTileChevron(),
                onTap: () async {
                  final v = await _pick<int>(
                    context,
                    title: 'Fundido entre canciones',
                    message: 'Al final de cada canción, la siguiente '
                        'empieza a sonar mientras la anterior se desvanece.',
                    values: _fades,
                    current: st.crossfadeSeconds,
                    label: _fadeLabel,
                  );
                  if (v != null) player.setCrossfade(v);
                },
              ),
              CupertinoListTile(
                leading: const SettingsIconBadge(
                    icon: CupertinoIcons.wifi,
                    color: Color(0xFF0A84FF)),
                title: Text('Calidad con Wi-Fi', style: TextStyle(color: primary)),
                additionalInfo: Text(st.wifiQuality.label),
                trailing: const CupertinoListTileChevron(),
                onTap: () => _pickQuality(context, mobile: false),
              ),
              CupertinoListTile(
                leading: const SettingsIconBadge(
                    icon: CupertinoIcons.antenna_radiowaves_left_right,
                    color: Color(0xFF34C759)),
                title: Text('Calidad con datos móviles',
                    style: TextStyle(color: primary)),
                additionalInfo: Text(st.mobileQuality.label),
                trailing: const CupertinoListTileChevron(),
                onTap: () => _pickQuality(context, mobile: true),
              ),
              if (Platform.isAndroid || Platform.isIOS)
                CupertinoListTile(
                  leading: const SettingsIconBadge(
                    icon: CupertinoIcons.play_rectangle,
                    color: Color(0xFFFF9F0A)),
                  title: Text('Canvas (video de fondo)',
                      style: TextStyle(color: primary)),
                  additionalInfo: Text(st.canvas.label),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () async {
                    final v = await _pick<CanvasMode>(
                      context,
                      title: 'Canvas',
                      message: 'El video oficial de la canción, sin sonido y '
                          'en loop, detrás del reproductor. Usa poco: unos '
                          '300 KB por canción.',
                      values: CanvasMode.values,
                      current: st.canvas,
                      label: (m) => m.label,
                    );
                    if (v != null) player.setCanvasMode(v);
                  },
                ),
              CupertinoListTile(
                leading: const SettingsIconBadge(
                    icon: CupertinoIcons.music_albums,
                    color: Color(0xFF636366)),
                title: Text('Carátula como disco',
                    style: TextStyle(color: primary)),
                subtitle: const Text('Gira como un vinilo mientras suena'),
                trailing: CupertinoSwitch(
                  value: st.vinyl,
                  activeTrackColor: AppleMusicTheme.accent,
                  onChanged: player.setVinyl,
                ),
              ),
              CupertinoListTile(
                leading: const SettingsIconBadge(
                    icon: CupertinoIcons.cloud_bolt,
                    color: Color(0xFF5E5CE6)),
                title: Text('Sin internet, saltar a descargas',
                    style: TextStyle(color: primary)),
                subtitle: const Text('Omite las canciones no descargadas'),
                trailing: CupertinoSwitch(
                  value: st.offlineSkip,
                  activeTrackColor: AppleMusicTheme.accent,
                  onChanged: player.setOfflineSkip,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
