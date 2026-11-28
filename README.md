# Apolo

**Apolo** es un cliente Android de YouTube Music desarrollado en **Flutter / Dart** por **Software Escobedo**, con interfaz **Cupertino** inspirada en **Apple Music** y arquitectura **MVC (DTO · DAO · Controller · View)**.

---

## Características Principales

- **Búsqueda y Navegación de YouTube Music**
  - Feed de inicio (`FEmusic_home`) con chips de estado de ánimo y paginación.
  - Búsqueda con sugerencias en vivo y filtros por Canciones, Álbumes, Artistas y Playlists.
  - Vistas de detalle de Álbum, Playlist y Artista, además de cola automática (Radio `RDAMVM`).
- **Reproducción de Audio Fiable en Android**
  - Resolución directa de streams con cliente InnerTube `VISIONOS` (AAC-LC / Opus) y fallback automático a **HLS (itag 234)**.
  - Proxy HTTP local de rangos (`127.0.0.1`) en bloques de 256 KiB con `&range=a-b` y cambio automático de servidor CDN (`mn`/`fvip`) para evitar cortes y errores `(0) Source error` en ExoPlayer.
- **Letras Sincronizadas Estilo Apple Music (Karaoke)**
  - Obtención en paralelo desde **Unison**, **LRCLib** y la pestaña oficial de **YouTube Music**.
  - Soporte para **Apple-style TTML** (sílabas, duetos `v1`/`v2`, coros de fondo `x-bg`), **Enhanced LRC**, **LRC**, texto plano y pausas instrumentales (`> 5s`).
  - Tap-to-seek, ajuste fino de sincronización (`±0.1s`), selector de proveedor y traducción/romanización en vivo.
- **Descargas Offline**
  - Descarga en bloques de 256 KiB a `.m4a` (con parche `ftyp` `dash` → `M4A `), portada en alta resolución (`1200×1200`), letras offline e índice local atómico `downloads.json`.
- **Diseño Apple Music Cupertino**
  - MiniPlayer flotante traslúcido sobre `CupertinoTabBar`.
  - Pantalla *Now Playing* con paleta de colores y fondo degradado dinámico extraído de la portada.

---

## Arquitectura del Proyecto

```text
Apolo/
├── docs/
│   └── BACKEND_DOCUMENTATION.md   # Documentación técnica completa del backend
└── flutter_app/
    └── lib/
        ├── app/                   # Tema Cupertino (AppleMusicTheme)
        ├── dto/                   # Data Transfer Objects (Track, Stream, Lyrics, Download)
        ├── dao/                   # Data Access Objects (InnerTube, YTM, Stream, AudioProxy, Lyrics, Download, Art)
        ├── controller/            # Controladores MVC (ChangeNotifier)
        └── view/                  # Vistas Cupertino estilo Apple Music + Pantalla de Información
```

---

## Compilación (Android APK)

Requisitos: Flutter SDK 3.x+ y Android SDK.

```bash
cd flutter_app
flutter pub get
flutter test
flutter build apk --debug
# o para release:
flutter build apk --release
```

El APK generado estará en `flutter_app/build/app/outputs/flutter-apk/`.

---

## Créditos y Reconocimientos (Open Source)

**Apolo no sería posible sin el excelente trabajo previo de la comunidad de software libre.** Queremos dar reconocimiento explícito y total transparencia a los proyectos que hicieron posible la comprensión y arquitectura del backend:

- **Proyecto base / inspiración del backend: [`ytm-rs`](https://github.com/grapedjuice/ytm-rs)**
  - **Creador y mantenedor:** **`grapedjuice`** y todos los **colaboradores de `ytm-rs`**.
  - **Repositorio oficial:** https://github.com/grapedjuice/ytm-rs.git
  - **Licencia original de `ytm-rs`:** GPL-3.0-only.
  - Todo el estudio del protocolo InnerTube (`WEB_REMIX`, `VISIONOS`, fallback HLS itag 234), la estrategia de descarga por rangos y fallback de hosts CDN (`mn`/`fvip`), el algoritmo de extracción de color/acento en 12 cubetas de tono, el parche `ftyp` de `.m4a` y el pipeline de letras sincronizadas de Apolo están inspirados y basados en la documentación y diseño técnico de **`ytm-rs`**.
- **Servicios y estándares de letras:**
  - **Better Lyrics / Unison** (`unison.betterlyrics.org`) — Letras sincronizadas por sílaba/palabra, TTML y traducción.
  - **LRCLib** (`lrclib.net`) — Base de datos abierta de letras sincronizadas LRC.

---

## Autor

Desarrollado por **Escobedo** — **Software Escobedo** (2026).
