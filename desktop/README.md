# mpv-desktop (Qt 6 / QML + libmpv Frontend)

A modern Linux (Wayland & X11) desktop media player shell built with **Qt 6 / QML (C++)** and powered directly by **`libmpv`**'s GPU OpenGL Render API.

## Features
- **Home & Continue Watching**: Cinema spotlight hero with resume progress, Continue Watching cards, recent items, and drag-and-drop anywhere.
- **Videos & Music Library**: SQLite-backed folder indexing, background `ffprobe` metadata probing, async `ffmpeg` video thumbnail and album-art extraction, Video Folders / All Videos views, and Music Songs / Albums / Artists views with shuffle playback.
- **Seamless Docked Mini-Player**: A single persistent `libmpv` OpenGL viewport switches live between the bottom mini-player preview and full-window Theater mode with zero playback interruption.
- **Netflix-Style Theater HUD**: Auto-hiding top/bottom gradient scrims, expanded chapter-marked scrubber with live hover thumbnail previews, ±10s skip controls, tabular timecodes, and a slide-over drawer for Audio, Subtitles (including dual secondary subtitles, delay, scale, external `.srt`/`.ass` loading), Speed, Chapters, Up Next queue, and Picture controls (Deband, Deinterlace, Aspect, Zoom, Rotate, A-B Loop, Screenshots, Stream Info).
- **Network Streams, Queue & Playlists**: Direct URL / `yt-dlp` streaming with stream history, live queue management, custom saved playlists, and M3U import.
- **Visual Settings**: Human-friendly controls for mpv quality profiles (`high-quality`, `fast`, `low-latency`), hardware decoding (`auto-safe`, `vaapi`, etc.), HDR tone mapping, debanding, ReplayGain, pitch correction, SDH subtitle filtering, and library folder management.
- **Frameless Linux Window Chrome**: Custom title bar with drag-to-move, double-click maximize, red hover close button, and 8 px native edge/corner resize grips on both Wayland and X11.

## Build & Run

```bash
cmake -S desktop -B desktop/build -DCMAKE_BUILD_TYPE=Release
cmake --build desktop/build -j
./desktop/build/mpv-desktop
```

Pass files or URLs directly on the command line to open straight into Theater mode:

```bash
./desktop/build/mpv-desktop /path/to/movie.mkv
```
