import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../app/apple_music_theme.dart';

/// iOS / Apple Music-style "Información" screen for Apolo by Software Escobedo,
/// including full attribution to ytm-rs (grapedjuice) and its contributors.
class AboutView extends StatefulWidget {
  const AboutView({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => const AboutView()),
    );
  }

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  static const String _ytmRsRepoUrl = 'https://github.com/grapedjuice/ytm-rs.git';
  bool _copied = false;

  Future<void> _copyRepoUrl() async {
    await Clipboard.setData(const ClipboardData(text: _ytmRsRepoUrl));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppleMusicTheme.backgroundDark,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Información'),
      ),
      child: ListView(
        padding: const EdgeInsets.only(top: 108, bottom: 140),
        children: [
          // App Icon & Brand Hero
          Column(
            children: [
              const _AppLogoBadge(),
              const SizedBox(height: 16),
              const Text(
                'Apolo',
                style: TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Cliente de YouTube Music · Estilo Apple Music Cupertino',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppleMusicTheme.labelSecondaryDark,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppleMusicTheme.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0x55FA243C),
                    width: 0.8,
                  ),
                ),
                child: const Text(
                  'Versión 1.0.0 · Android',
                  style: TextStyle(
                    color: AppleMusicTheme.accent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 26),

          // Software Escobedo Developer Card
          CupertinoListSection.insetGrouped(
            backgroundColor: AppleMusicTheme.backgroundDark,
            header: const Text(
              'DESARROLLADO POR',
              style: TextStyle(
                color: AppleMusicTheme.labelSecondaryDark,
                fontSize: 12,
                letterSpacing: 0.6,
              ),
            ),
            children: [
              CupertinoListTile.notched(
                backgroundColor: AppleMusicTheme.surfaceDark,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                leadingSize: 48,
                leading: const _SoftwareEscobedoLogo(),
                title: const Text(
                  'Software Escobedo',
                  style: TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Ingeniería de Software & Apps Móviles',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 13,
                  ),
                ),
              ),
              const CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.person_crop_circle_fill,
                  color: AppleMusicTheme.accent,
                ),
                title: Text(
                  'Desarrollador Principal',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'Escobedo',
                  style: TextStyle(color: AppleMusicTheme.labelSecondaryDark),
                ),
              ),
              const CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.hammer_fill,
                  color: CupertinoColors.systemIndigo,
                ),
                title: Text(
                  'Arquitectura',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'MVC (DTO · DAO · Controller · View)',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),

          // Credits & Attribution to ytm-rs
          CupertinoListSection.insetGrouped(
            backgroundColor: AppleMusicTheme.backgroundDark,
            header: const Text(
              'CRÉDITOS Y RECONOCIMIENTOS (OPEN SOURCE)',
              style: TextStyle(
                color: AppleMusicTheme.labelSecondaryDark,
                fontSize: 12,
                letterSpacing: 0.6,
              ),
            ),
            footer: const Text(
              'El backend de Apolo (InnerTube, resolución de streams, letras sincronizadas y manejo de portadas) está inspirado y basado en la arquitectura e investigación del proyecto open-source ytm-rs, creado por grapedjuice y sus colaboradores (licencia GPL-3.0).',
              style: TextStyle(
                color: AppleMusicTheme.labelSecondaryDark,
                fontSize: 12,
              ),
            ),
            children: [
              const CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.sparkles,
                  color: CupertinoColors.systemOrange,
                ),
                title: Text(
                  'Proyecto Base / Inspiración',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'ytm-rs',
                  style: TextStyle(
                    color: AppleMusicTheme.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.person_2_fill,
                  color: CupertinoColors.systemTeal,
                ),
                title: Text(
                  'Creadores de ytm-rs',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'grapedjuice & colaboradores',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 13,
                  ),
                ),
              ),
              CupertinoListTile.notched(
                backgroundColor: AppleMusicTheme.surfaceDark,
                onTap: _copyRepoUrl,
                leading: const Icon(
                  CupertinoIcons.link,
                  color: CupertinoColors.systemBlue,
                ),
                title: const Text(
                  'Repositorio oficial de ytm-rs',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                subtitle: const Text(
                  _ytmRsRepoUrl,
                  style: TextStyle(
                    color: CupertinoColors.systemBlue,
                    fontSize: 12.5,
                  ),
                ),
                trailing: Icon(
                  _copied
                      ? CupertinoIcons.checkmark_alt
                      : CupertinoIcons.doc_on_doc,
                  size: 18,
                  color: _copied
                      ? CupertinoColors.systemGreen
                      : AppleMusicTheme.labelSecondaryDark,
                ),
              ),
              const CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.quote_bubble_fill,
                  color: CupertinoColors.systemPurple,
                ),
                title: Text(
                  'Servicios de Letras',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'Better Lyrics · Unison · LRCLib',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),

          // Technology & Stack
          CupertinoListSection.insetGrouped(
            backgroundColor: AppleMusicTheme.backgroundDark,
            header: const Text(
              'TECNOLOGÍA',
              style: TextStyle(
                color: AppleMusicTheme.labelSecondaryDark,
                fontSize: 12,
                letterSpacing: 0.6,
              ),
            ),
            children: const [
              CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.device_phone_portrait,
                  color: CupertinoColors.systemBlue,
                ),
                title: Text(
                  'Interfaz',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'Flutter · Cupertino',
                  style: TextStyle(color: AppleMusicTheme.labelSecondaryDark),
                ),
              ),
              CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.waveform_circle_fill,
                  color: CupertinoColors.systemPink,
                ),
                title: Text(
                  'Motor de Audio',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'InnerTube · Proxy Rangos · HLS',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 13,
                  ),
                ),
              ),
              CupertinoListTile(
                backgroundColor: AppleMusicTheme.surfaceDark,
                leading: Icon(
                  CupertinoIcons.arrow_down_circle_fill,
                  color: CupertinoColors.systemGreen,
                ),
                title: Text(
                  'Descargas Offline',
                  style: TextStyle(color: CupertinoColors.white),
                ),
                additionalInfo: Text(
                  'AAC .m4a + Portada + Letras',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Footer copyright
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Text(
                  '© 2026 Software Escobedo',
                  style: TextStyle(
                    color: AppleMusicTheme.labelSecondaryDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Apolo — Hecho con pasión por la música y el software libre.\nAgradecimientos especiales a la comunidad de ytm-rs.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppleMusicTheme.labelTertiaryDark,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Apple Music-inspired app icon with glowing pink-red gradient and music note.
class _AppLogoBadge extends StatelessWidget {
  const _AppLogoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFF4D6D),
            Color(0xFFFA243C),
            Color(0xFFC9184A),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66FA243C),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          CupertinoIcons.double_music_note,
          color: CupertinoColors.white,
          size: 48,
        ),
      ),
    );
  }
}

/// Custom Software Escobedo brand monogram emblem ("SE").
class _SoftwareEscobedoLogo extends StatelessWidget {
  const _SoftwareEscobedoLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF2B2D42),
            Color(0xFF1A1B26),
          ],
        ),
        border: Border.all(
          color: const Color(0x66FA243C),
          width: 1.2,
        ),
      ),
      child: const Center(
        child: Text(
          'SE',
          style: TextStyle(
            color: AppleMusicTheme.accent,
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
          ),
        ),
      ),
    );
  }
}
