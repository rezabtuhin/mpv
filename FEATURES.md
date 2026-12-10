# Complete Feature Catalog — mpv Media Player (`0.42.0-dev` / `feature/rezab`)

This document is an exhaustive, codebase-verified inventory of every feature implemented in this video player repository, covering all subsystems of **mpv 0.42.0-dev** as well as the custom desktop UI and windowing enhancements added on the **`feature/rezab`** branch.

---

## Table of Contents

1. [Overview & Architecture](#1-overview--architecture)
2. [Custom Enhancements in This Branch (`feature/rezab`)](#2-custom-enhancements-in-this-branch-featurerezab)
3. [Playback Core & Media Control](#3-playback-core--media-control)
4. [Streams, Networking & Input Protocols](#4-streams-networking--input-protocols)
5. [Optical Discs & Digital TV (DVB)](#5-optical-discs--digital-tv-dvb)
6. [Demuxers, Media Formats, Playlists & Timelines (EDL / Ordered Chapters / CUE)](#6-demuxers-media-formats-playlists--timelines-edl--ordered-chapters--cue)
7. [Video Decoding & Hardware Acceleration](#7-video-decoding--hardware-acceleration)
8. [Video Output Drivers & GPU Rendering Architecture](#8-video-output-drivers--gpu-rendering-architecture)
9. [Video Processing: Scaling, Color Management, HDR, Tone Mapping, Debanding, Dithering, Interpolation & Custom Shaders](#9-video-processing-scaling-color-management-hdr-tone-mapping-debanding-dithering-interpolation--custom-shaders)
10. [Filter Graph Engine & Video/Audio Filters](#10-filter-graph-engine--videoaudio-filters)
11. [Audio Decoding, Channel Mapping & Audio Output Drivers](#11-audio-decoding-channel-mapping--audio-output-drivers)
12. [Subtitles, Closed Captions & Subtitle Filters](#12-subtitles-closed-captions--subtitle-filters)
13. [On-Screen Display (OSD), Built-in UI & Terminal Interface](#13-on-screen-display-osd-built-in-ui--terminal-interface)
14. [Window Management & Video Geometry](#14-window-management--video-geometry)
15. [Input System, Commands, Properties, Clipboard & JSON IPC](#15-input-system-commands-properties-clipboard--json-ipc)
16. [Scripting Engines, Built-in Scripts & Bundled Utilities (`TOOLS/`)](#16-scripting-engines-built-in-scripts--bundled-utilities-tools)
17. [Recording, Cache Dumping, Screenshots & Transcoding/Encoding](#17-recording-cache-dumping-screenshots--transcodingencoding)
18. [Configuration, Profiles, CLI & Shell Integration](#18-configuration-profiles-cli--shell-integration)
19. [`libmpv` Embedding C API](#19-libmpv-embedding-c-api)
20. [Platform & OS-Specific Integrations](#20-platform--os-specific-integrations)
21. [Build System, Testing, Fuzzing & Diagnostics](#21-build-system-testing-fuzzing--diagnostics)

---

## 1. Overview & Architecture

- **Base Version**: mpv `0.42.0-dev` (with custom commits on branch `feature/rezab`).
- **Dual Deliverables**:
  - Standalone command-line & pseudo-GUI media player (`cplayer` / `mpv`).
  - Embeddable, library-safe C shared/static library (`libmpv`, Client API v2.7).
- **Licensing**: Dual-buildable as **GPLv2+** (default, enables X11, CDDA, DVD, DVD-Audio, DVB) or **LGPLv2.1+** (`-Dgpl=false`); public `include/mpv/*.h` headers are ISC-licensed.
- **Core Runtime Design**:
  - Multi-threaded architecture separating demuxing, async file/external opening, hardware/software decoding, video output presentation, push/pull audio output, IPC clients, clipboard monitors, and isolated per-script threads.
  - Hierarchical `ta`/`talloc` memory allocator with built-in leak reporting (`MPV_LEAK_REPORT=1`).
  - Unified option/property/command/event architecture powering CLI flags, config files, keybindings, OSD expansion, scripts, JSON IPC, and `libmpv` identically.
  - **Operation Modes** (`--player-operation-mode`):
    - `cplayer` (CLI-oriented default).
    - `pseudo-gui` (desktop/GUI launch mode via `builtin-pseudo-gui` and `custom-title-bar` profiles).

---

## 2. Custom Enhancements in This Branch (`feature/rezab`)

On top of upstream mpv `0.42.0-dev`, this repository's `feature/rezab` branch implements a desktop-focused windowing and UX enhancement suite:

- **Persistent Custom Title Bar (`osc-customtitlebar`, `[custom-title-bar]` profile)**:
  - Automatically enabled for desktop (`pseudo-gui`) launches when Lua OSC is enabled; also invocable from CLI via `--profile=custom-title-bar`.
  - Styled after **VSCodium Dark 2026** (active `#191A1B`, inactive `#121314`, foreground `#8C8C8C`, border `#2A2B2C`) using platform UI font families and desktop-scaled outline glyphs for Linux and Windows.
  - Displays the mpv logo alongside the active filename/media title and window control buttons (minimize, maximize/restore, close).
  - Independent hover & pressed visual feedback for caption buttons (including red hover/pressed state for close), consuming double-clicks within the button group so stray clicks do not maximize.
  - Window gestures: drag title bar to move window, double-click title area to maximize/restore, drag edges/corners to resize, automatically hides in fullscreen.
- **Viewport & Layout Reservation (`--window-content-top-padding`)**:
  - New option `--window-content-top-padding=<0..256>` (set to `35` display-scaled pixels in `[custom-title-bar]`) adds caption space above the video when calculating initial window size (`vo_calc_window_geometry`), fitting the video below the title bar at its true display aspect ratio.
  - Allows independent freeform window resizing (`keepaspect-window=no`) while keeping video proportions intact.
  - Keeps top-aligned OSD messages clear of the custom title bar independently of OSC controller scaling (`--osd-margin-y-offset`).
  - Draws the idle screen and caption together without triggering geometry churn when resizing idle windows.
- **X11 Work-Area-Aware Auto-Sizing**:
  - Queries `_NET_CURRENT_DESKTOP` and `_NET_WORKAREA` on X11 when automatically sizing borderless windows with top padding so desktop panels/docks do not clip or distort window proportions.
- **Borderless Linux Resize Grips & Cursors (X11 & Wayland)**:
  - Shared 8-pixel edge/corner hit-testing (`wayland-edge-pixels-pointer=8`, `wayland-edge-pixels-touch=8`, matching X11 borderless edge detection) with directional resize cursors on borderless Linux windows and `_NET_WM_MOVERESIZE` edge resizing on X11.
  - Keeps custom title bar controls and playback controls clear of the 8-pixel resize grip.
- **Automatic Resume on Desktop Window Close**:
  - Enables `save-position-on-quit=yes` by default in `[builtin-pseudo-gui]` so closing a desktop-launched window automatically persists watch-later playback position and resumes on reopen (disable with `--no-save-position-on-quit`).

---

## 3. Playback Core & Media Control

### 3.1 Lifecycle, Playback Modes & Timing
- **Asynchronous Re-entrant Loading**: Non-blocking demuxer opening (`opener` thread), parallel external file/chapter loading on a thread pool, cancellable I/O, and bounded teardown (`--demuxer-termination-timeout`).
- **Idle & Keep-Open Behavior**:
  - `--idle=<no|yes|once>`: Keep player running with no file loaded (shows idle screen/logo in GUI mode).
  - `--keep-open=<no|yes|always>` & `--keep-open-pause=<yes|no>`: Hold on the last frame at EOF instead of advancing or quitting.
  - `--force-window=<no|yes|immediate>`: Open a window even for audio-only files or before playback initializes.
  - `--stop-playback-on-init-failure=<yes|no>`.
- **Time Range & Playback Pacing**:
  - `--start`, `--end`, `--length` supporting `[+|-][[hh:]mm:]ss[.ms]`, percentage `pp%`, 1-based chapter `#c`, or `none`; `--rebase-start-time=<yes|no>`.
  - `--speed=<0.01..100>` and `--pitch=<0.01..100>` with automatic pitch preservation (`--audio-pitch-correction`).
  - `--pause`, `--frames=<all|N>` (stop after N video frames), `--sstep=<sec>` (skip interval after every frame), `--untimed`.
  - **Reverse Playback**: `--play-direction=<forward|+|backward|->` with keyframe-group reverse demuxing/decoding (`--video-reversal-buffer`, `--audio-reversal-buffer`, `--demuxer-backward-playback-step`, `--video-backward-overlap`, `--audio-backward-overlap`, `--video-backward-batch`, `--audio-backward-batch`).
  - **Single-Frame Stepping**: Forward (`frame-step`) and exact backward (`frame-back-step`) with repeatable count/seek arguments.
  - **Image & Cover Art Display**: `--image-display-duration=<sec|inf>` (playback-speed aware, default `5`s), `--audio-display=<no|embedded-first|external-first>`.
  - **Frame Dropping & Latency**: `--framedrop=<no|vo|decoder|decoder+vo>`, `--video-latency-hacks`.
  - **Lifecycle Hooks**: `on_before_start_file`, `on_load`, `on_load_fail`, `on_preloaded`, `on_loaded`, `on_unload`, `on_after_end_file`.

### 3.2 Seeking, Looping & Chapters
- **Seek Modes & Precision**:
  - Relative, absolute, percentage/factor, chapter, and frame-step seeking (`seek`, `revert-seek`).
  - Keyframe vs exact seeking (`--hr-seek=<no|absolute|default|yes|always>`, `--hr-seek-demuxer-offset`, `--hr-seek-framedrop`).
  - Seek coalescing, continuous-seek frame throttling, and synchronized seeking across main and external audio/subtitle demuxers (accounting for A/V/sub delays).
- **Looping & A-B Loop**:
  - Single-file looping (`--loop-file=<no|inf|N>`, alias `--loop`).
  - Playlist looping (`--loop-playlist=<no|inf|force|N>`).
  - A-B section looping (`--ab-loop-a`, `--ab-loop-b`, `--ab-loop-count=<inf|N>`, `ab-loop` toggle command, auto-swaps `A > B`, exact no-flush wrap seeking).
- **Chapters & Editions**:
  - Chapter navigation with threshold (`--chapter-seek-threshold`, default `5`s), external chapter loading (`--chapters-file`, supports media files & FFmpeg `ffmetadata`), and embedded CUE sheet chapter extraction.
  - Multi-edition / multi-program selection (`--edition=<auto|N>`, `--flatten-editions`, `--hls-bitrate=<no|min|max|rate>`): exposes Matroska editions, optical disc titles/menus, MPEG-TS programs, and HLS master playlist variants as selectable editions.

### 3.3 Track Selection & External File Auto-Loading
- **Simultaneous Track Slots**: 1 video (`--vid`), 1 audio (`--aid`), and **2 independent subtitle tracks** (`--sid` + `--secondary-sid`).
- **Smart Language & Priority Selection**:
  - Language priority lists (`--alang`, `--slang`, `--vlang`) supporting IETF BCP 47 & ISO 639-1/639-2 equivalence and subtag specificity.
  - Subtitle auto-selection rules: `--track-auto-selection`, `--subs-with-matching-audio=<no|forced|yes>`, `--subs-match-os-language`, `--subs-fallback=<no|default|yes>`, `--subs-fallback-forced=<no|yes|always>`.
  - Exposes and filters track flags (`default`, `forced`, `hearing-impaired`, `visual-impaired`, `original`, `commentary`, `dependent`, `albumart`, `image`).
  - `--show-dependent-tracks` (hides HEIF tile sub-streams, IAMF sub-streams, and Dolby Vision/LCEVC enhancement tracks by default).
  - Automatic fallback to the next best track if a decoder fails to initialize; automatic runtime track ID reset when switching to files with a different track layout.
- **External File Loading & Auto-Discovery**:
  - Explicit attachment via `--sub-files`/`--sub-file`, `--audio-files`/`--audio-file`, `--cover-art-files`/`--cover-art-file`, `--external-files`/`--external-file`, or runtime `sub-add`/`audio-add`/`video-add`/`rescan-external-files`.
  - Configurable auto-loading (`--autoload-files`, `--sub-auto`, `--audio-file-auto`, `--cover-art-auto` each supporting `no|exact|fuzzy|all`), search paths (`--sub-file-paths`, `--audio-file-paths`), extension lists (`--sub-auto-exts`, `--audio-exts`, `--image-exts`, `--video-exts`, `--archive-exts`, `--playlist-exts`), and `--cover-art-whitelist`.
  - macOS NFD-to-NFC Unicode filename normalization, natural sorting, VobSub `.idx`/`.sub` pairing, and automatic language/flag guessing from external filenames.

### 3.4 Watch Later (Resume Playback) & Watch History
- **Watch Later**:
  - Saves per-file playback state (MD5-hashed path or basename via `--ignore-path-in-watch-later-config`) in `--watch-later-dir` (`~~state/watch_later`).
  - Saves up to 48+ modified playback options (`--watch-later-options`: position, speed, pitch, edition, volume/mute, audio delay, equalizer, deinterlace, `vf`/`af`, panscan, track IDs, primary & secondary subtitle settings, A-B loop, video geometry/crop/rotate/zoom).
  - Triggered by `quit-watch-later` (`Shift+Q`), `write-watch-later-config`, or `--save-position-on-quit` (default enabled in `pseudo-gui`).
  - Optional modification-time validation (`--resume-playback-check-mtime`), filename comments (`--write-filename-in-watch-later-config`), deletion (`delete-watch-later-config`), and directory/archive/playlist `# redirect entry` tracking for resuming lazy playlists at the exact episode.
- **Watch History**:
  - `--save-watch-history` appends timestamped JSON Lines entries (`time`, `path`, `title`) to `--watch-history-path` (`~~state/watch_history.jsonl`), browsable interactively via `select/select-watch-history`.

---

## 4. Streams, Networking & Input Protocols

### 4.1 Core Stream Infrastructure
- **Ring-Buffered I/O**: Power-of-2 ring buffer (`--stream-buffer-size`, 4 KiB–512 MiB, default 128 KiB) splitting forward buffer and seek-back safety window; peeking, BOM skipping (UTF-8, UTF-16LE/BE), fast forward skip, unbuffered bypass, position rebasing, and cancellation.
- **Origin Security Model**: Classifies streams as `DIRECT`, `FS`, `NET`, or `UNSAFE` to block remote playlists from opening local files or unsafe protocols (overrideable with `--load-unsafe-playlists` and `--access-references`).
- **Network & TLS Subsystem**:
  - `--http-header-fields`, `--user-agent`, `--referrer`, `--http-proxy`, `--network-timeout`.
  - Netscape/Mozilla `cookies.txt` support (`--cookies`, `--cookies-file`, works on non-local cookie sources too).
  - TLS verification enabled by default (`--tls-verify=yes`), custom CA/cert/key (`--tls-ca-file`, `--tls-cert-file`, `--tls-key-file`), native OS CA store via libcurl.
  - Inline **ICY / SHOUTcast** streaming metadata de-interleaving (`StreamTitle`, `Icy-*` tags) with charset detection/conversion.

### 4.2 All Registered Stream Backends & Protocols
1. **`curl` (`stream_curl`, libcurl ≥ 7.88)**: `http://`, `https://`, `ftp://`, `ftps://`
   - Dedicated multi-interface background thread with connection reuse and HTTP/2 multiplexing (`CURLPIPE_MULTIPLEX`).
   - Protocol selection (`--curl-http-version`: HTTP/1.0, HTTP/1.1, HTTP/2, HTTP/2 TLS, HTTP/2 prior-knowledge, HTTP/3 QUIC, HTTP/3-only), HSTS, TCP keep-alive, automatic gzip/deflate/zstd/brotli decoding.
   - Producer ring buffer (`--curl-buffer-size`, default 4 MiB) with backpressure, HTTP Range seeking, chunked range splitting (`--curl-max-request-size`), automatic retries (`--curl-max-retries`), redirect limits (`--curl-max-redirects`), connect timeout (`--curl-connect-timeout`), `--curl-enabled`.
   - RFC 5987 `Content-Disposition` filename extraction, MIME extraction, effective URL tracking, and ICY metadata.
   - **FFmpeg Nested AVIO Bridge**: Routes `libavformat` nested opens (HLS/DASH segments) through `stream_curl`, including `crypto+`/`crypto:` AES-128-CBC decryption with PKCS#7 unpadding (`demux/avio_crypto.c`).
2. **`file` (`stream_file`)**: `file://`, bare filesystem paths, `appending://`, and `-` (stdin/stdout).
   - Auto-detects actively growing/appending files (2s retry window, or explicit `appending://`).
   - Polls FIFOs/pipes/sockets cleanly with cancellation.
   - Network filesystem auto-detection (Linux: NFS, CIFS/SMB/SMB2, FUSE, Ceph, Lustre, GPFS, AFS, OCFS2, etc.; macOS/BSD: AFP, NFS, SMB, WebDAV, FUSE/SSHFS; Windows: remote filesystem device check) to auto-enable caching.
3. **`ffmpeg` (safe & unsafe, `stream_lavf`)**:
   - Safe network protocols & aliases: `data://`, `gopher://`, `gophers://`, `http://` (`dav://`, `webdav://`), `httpproxy://`, `https://` (`davs://`, `webdavs://`), `ipfs://`, `ipns://`, `mmsh://` (`mms://`, `mmshttp://`), `mmst://`, `rist://`, `rtmp://`, `rtmpe://`, `rtmps://`, `rtmpt://`, `rtmpte://`, `rtmpts://`, `rtp://`, `rtsp://`, `rtsps://`, `srt://`, `srtp://`.
   - Unsafe/explicit protocols: `ffmpeg://`, `lavf://`, plus all remaining compiled FFmpeg protocols (`smb`, `sftp`, `ftp`, `ftps`, `tcp`, `udp`, `tls`, `crypto`, `concat`, `subfile`, `pipe`, `cache`, etc.); arbitrary options via `--stream-lavf-o`.
4. **`libarchive` (`stream_libarchive`)**: `archive://<archive>|<inner-path>` — transparent reading from ZIP, RAR, RAR5, 7-Zip, ISO9660, gzip, bzip2, xz (including multi-volume `.partN.rar`, `.r00`, `.001` archives) with lazy HTTP seeking and filename charset detection.
5. **`aes-ctr` (`stream_aes_ctr`)**: `aes-ctr://<hex-key>:<hex-iv>@<URL>` — transparent seekable AES-128/192/256-CTR decryption wrapper (OpenSSL-compatible).
6. **`slice` (`stream_slice`)**: `slice://<start>[-<end>|+<len>]@<URL>` — seekable byte-range sub-stream over any stream.
7. **`avdevice` (`stream_avdevice`)**: `av://` / `avdevice://` — live capture devices via `libavdevice` (V4L2 webcams, Pulse/ALSA/dshow/avfoundation capture, screen capture, etc.).
8. **`edl` (`stream_edl`)**: `edl://` — inline Edit Decision Lists.
9. **`mf` (`stream_mf`)**: `mf://` — multi-file image sequences.
10. **`memory` (`stream_memory`)**: `memory://<data>` and `hex://<hex-bytes>` — inline raw or hex-encoded byte streams.
11. **`env` (`stream_env`)**: `env://<VAR>` — reads an environment variable as a seekable byte stream.
12. **`fd` (`stream_file`)**: `fd://<N>` and `fdclose://<N>` — read/write arbitrary inherited file descriptors.
13. **`mpv` (`stream_mpv`)**: `mpv://` — safe URL-handler wrapper redirecting to nested network URLs.
14. **`null` (`stream_null`)**: `null://` — empty readable stream or write sink.
15. **`stream_callback` (`stream_cb`)**: Custom user-registered `libmpv` read-only protocols (`mpv_stream_cb_add_ro`).
16. **Optical Disc & DVB Backends**: `dvd://`, `dvdnav://`, `dvda://`, `bd://`, `br://`, `bluray://`, `cdda://`, `dvb://` (detailed in Section 5).
17. **Internal / Script Protocols**: `concat` (internal byte-level stream concatenation for MP4 DASH init segments) and `ytdl://` (handled by `ytdl_hook.lua` for `yt-dlp`/`youtube-dl`).

---

## 5. Optical Discs & Digital TV (DVB)

- **Automatic `.iso` & Directory Detection**: Passing a `.iso` image, `VIDEO_TS/`, `AUDIO_TS/`, `BDMV/`, or `.ifo`/`.bdmv` file directly auto-detects DVD-Video, DVD-Audio (preferred on hybrid discs), and Blu-ray/AVCHD/UHD-BD discs.
- **DVD-Video (`stream_dvdnav`, `libdvdnav`, GPL)**:
  - Protocols `dvd://[title][/device]` and `dvdnav://` (selectors: `longest`, `first`, `menu`, title index).
  - Full interactive **DVD VM menu navigation** (`--disc-menu`, `discnav` command & `{discnav}` keybindings, mouse hover/click coordinate mapping, 16-color SPU CLUT palettes, focused button highlight overlays, timed & infinite still frames, multi-angle `--dvd-angle`, region matching `--dvd-region`, drive speed throttling `--dvd-speed` via Linux `SG_IO`, language registers synced with `--alang`/`--slang`).
- **Blu-ray (`stream_bluray`, `libbluray`)**:
  - Protocols `bd://`, `br://`, `bluray://` (selectors: `longest`, `first`, `menu`, `mpls/<N>`, title index).
  - Full interactive **HDMV IG-plane** (YUV+RLE) and **BD-J Java VM** (ARGB PG+IG) menu navigation with real-time clock/rate syncing, mouse/remote navigation, color buttons (`red`/`green`/`yellow`/`blue`), popup menus, and still frames.
  - Options: `--bluray-device`, `--bluray-key-file` (`KEYDB.cfg` for AACS), `--bluray-angle`, `--bluray-min-title-length`, `--bluray-region=<auto|a|b|c>`, `--bluray-uo-restriction=<auto|disabled|relaxed|safe|compliant>`.
  - Exposes disc chapters, TrueHD + AC-3 core separation, primary/secondary video (including Dolby Vision EL PID `0x1015`), and PG/TextST subtitles.
- **DVD-Audio (`stream_dvda`, `libdvdread`, GPL)**:
  - Protocol `dvda://[title][/device]` plus auto-detection of `AUDIO_TS` / `.iso`.
  - Plays high-resolution PCM/MLP audio groups (up to 192 kHz / 24-bit multichannel) as editions and tracks as chapters.
  - Exposes ASVS still pictures (`AUDIO_SV.VOB`) as an MPEG-2 cover-art video track with selectable pages (`--dvda-page`).
- **Audio CD (`stream_cdda`, `libcdio-paranoia`, GPL)**:
  - Protocol `cdda://[device]` exposing tracks as chapters, with paranoia error correction (`--cdda-paranoia=0..2`), read speed (`--cdda-speed`), sector/overlap/TOC tuning (`--cdda-sector-size`, `--cdda-overlap`, `--cdda-toc-offset`, `--cdda-skip`), and CD-Text display (`--cdda-cdtext`).
- **Linux Digital TV / DVB (`stream_dvb`, DVBv5 / S2API, GPL)**:
  - Protocol `dvb://[card@]channel`.
  - Supported delivery systems: **DVB-C (Annex A/B/C), DVB-T, DVB-T2, DVB-S, DVB-S2, ATSC, ISDB-T**.
  - Up to 16 adapters / 8 frontends, DiSEqC 1.0 / tone-burst satellite switching, LNB settings, PAT/PMT PID filtering (up to 32 PES PIDs or full-transponder capture via `--dvbin-full-transponder`), VDR 1.7.x and MPlayer `channels.conf` parsing, live channel switching (`--dvbin-prog`, `--dvbin-channel-switch-offset`), `--dvbin-card`, `--dvbin-timeout`, `--dvbin-file`.

---

## 6. Demuxers, Media Formats, Playlists & Timelines (EDL / Ordered Chapters / CUE)

### 6.1 All 15 Demuxers
1. **`lavf` (`demux_lavf`)**: Universal FFmpeg `libavformat` demuxer supporting virtually all container and streaming formats (MP4/MOV, AVI, MPEG-TS/PS, Ogg, FLV, ASF/WMV, FLAC, WAV, AIFF, Opus, MP3, HLS, DASH, RTSP/RTP/SDP, HEIF/AVIF, etc.).
   - Maps multi-program containers (MPEG-TS programs, HLS variants) to editions; supports FFmpeg **Stream Groups**: **HEIF/AVIF tiled image grid merging**, **IAMF** audio elements/presentations, and **LCEVC** base+enhancement stream groups.
   - Extracts display-matrix rotation, stereo 3D side data, ReplayGain & Opus R128 tags, Dolby Vision config/RPU & Profile 7 EL splitting, SMPTE 2094-50 & LCEVC ITU-T35 payloads, Ogg Shoutcast timestamp linearization, custom probes/buffers/AVOptions (`--demuxer-lavf-*`), and `--rtsp-transport=<lavf|udp|tcp|http|udp_multicast>`.
2. **`mkv` (`demux_mkv`)**: Native full-featured Matroska / WebM EBML demuxer.
   - Zlib, LZO1x, and header-stripping content encodings; native VC-1; RealAudio/RealVideo de-interleaving; VfW DTS handling; pixel cropping (`--demuxer-mkv-crop-compat`); BCP 47 & ISO 639-2 language tags; full HDR/color/stereo3D/projection-pose metadata; Dolby Vision `dvcC`/`dvvC`/RPU & Profile 7 EL splitting (`dovi_split`); embedded font/cover-art attachments; subtitle preroll (`--demuxer-mkv-subtitle-preroll*`); multi-edition & linked-segment ordered chapters.
3. **`disc` (`demux_disc`)**: Unified wrapper for DVD-Video, DVD-Audio, Blu-ray, and CDDA (segment time mapping, disc editions/chapters, menu overlays/discontinuities, DVD SPU palette injection, Blu-ray PID filtering).
4. **`edl` (`demux_edl`)**: Edit Decision List timeline builder.
5. **`cue` (`demux_cue`)**: Single-file and multi-file CUE sheet audio album/track demuxer (also handles embedded `cuesheet` metadata tags in FLAC/WavPack, raw `.bin` PCM fallback, renamed audio stem matching, and charset conversion).
6. **`timeline` (`demux_timeline`)**: Internal virtual multi-segment and parallel-stream timeline demuxer powering EDL, ordered chapters, CUE sheets, and `--merge-files`.
7. **`subrandr` (`demux_sbr`)**: Full-text subtitle demuxer for YouTube SRV3 (`.srv3`/`.ytt`) rendered by `subrandr`.
8. **`mf` (`demux_mf`)**: Multi-file image sequence demuxer (`mf://`, supports ~45 image formats including PNG, JPEG, WebP, JXL, GIF, BMP, TIFF, EXR, QOI, SVG, DPX, TGA, PNM, HDR, etc.; `--mf-fps`, `--mf-type`).
9. **`rawaudio` (`demux_raw`)**: Raw uncompressed PCM demuxer (`u8`..`double`, LE/BE/native, configurable rate/channels).
10. **`rawvideo` (`demux_raw`)**: Raw uncompressed video demuxer (FourCC or internal `IMGFMT_*`, custom W/H/FPS/frame size).
11. **`playlist` (`demux_playlist`)**: Playlist file parser.
12. **`directory` (`demux_playlist`)**: Filesystem directory expander (natural-sorted, loop-safe up to depth 20, `--directory-mode=<auto|lazy|recursive|ignore>`, `--directory-filter-types`, and `--autocreate-playlist=<no|filter|same>` to auto-populate sibling files).
13. **`libarchive` (`demux_libarchive`)**: Expands ZIP, RAR, RAR5, 7-Zip, ISO9660, gzip, bzip2, xz archives into playlists of `archive://` entries (`--rar-list-all-volumes`).
14. **`mpv` (`demux_mpv`)**: Redirects `mpv://` URLs into playlists.
15. **`null` (`demux_null`)**: Empty seekable dummy demuxer.

### 6.2 Demuxer Packet Cache
- Dedicated demuxer thread (`--demuxer-thread`) with pooled packets (`packet_pool`).
- **Multi-Range Seekable RAM Cache**: `--cache=<no|auto|yes>`, forward/backward byte budgets (`--demuxer-max-bytes` default 150 MiB, `--demuxer-max-back-bytes` default 50 MiB, `--demuxer-donate-buffer`), `--cache-secs`, `--demuxer-readahead-secs`, power-saving burst hysteresis (`--demuxer-hysteresis-secs`, `--demuxer-hysteresis-bytes`), `--demuxer-seekable-cache`, `--force-seekable`, `--demuxer-cache-wait`, and auto-pause buffering (`--cache-pause`, `--cache-pause-wait`, `--cache-pause-initial`).
- **On-Disk Packet Cache**: `--cache-on-disk`, `--demuxer-cache-dir`, `--demuxer-cache-unlink-files=<immediate|whendone|no>` (spills packet payloads & side data to disk while keeping metadata in RAM).

### 6.3 Playlists
- **Supported Formats**: `m3u` / `m3u8` (`#EXTM3U`, `#EXTINF` titles), Kodi `.strm`, Windows Media/ASF `[Reference]` `.ini` (auto-redirects MS MIME types to `mmsh://`), `.pls` (`[playlist]`), Windows `[InternetShortcut]` `.url`, plaintext `.txt` (when forced via `--playlist`), filesystem directories, and archives via `libarchive`. Full UTF-8/UTF-16 BOM + `--metadata-codepage` charset detection and relative URL/tilde expansion.
- **Playlist Features**: Insert/append/remove/clear/move/reorder, Fisher-Yates shuffle & unshuffle (`--shuffle`, `playlist-shuffle`/`playlist-unshuffle`), sub-playlist provenance navigation (`playlist-next-playlist`/`playlist-prev-playlist`), per-entry file-local options (`--playlist-inherit-options`), background next-file prefetching (`--prefetch-playlist`), merging entire playlist into one virtual timeline (`--merge-files`), recursion loop protection, and `--playlist-start`.

### 6.4 Timelines, mpv EDL & Matroska Ordered Chapters
- **Unified Timeline Engine**: Combines sequential segments (`timeline_part`) and parallel synchronized streams (`timeline_par`), with lazy on-demand segment loading/unloading, cross-stream video-master seek alignment, B-frame/EOS boundary handling, and program-based editions.
- **mpv EDL v0 (`# mpv EDL v0` / `edl://`)**:
  - Segment parameters: `file`, `start`, `length`, `timestamps=<seconds|chapters>`, `title`, `layout=this`, `%N%` raw length-prefixed escaping.
  - Directives: `!no_chapters`, `!new_stream`, `!mp4_dash,init=<url>` (byte-concatenated DASH init segments + lazy loading), `!no_clip`, `!track_meta` (language, title, bitrate, program ID, flags), `!delay_open` (deferred virtual tracks with RFC 6381 codec mapping), `!global_tags`.
- **Matroska Ordered Chapters**:
  - Enabled by default (`--ordered-chapters`), recursively resolves internal and external 128-bit Segment UIDs across multi-segment files, sibling directory scans, or explicit `--ordered-chapters-files`, merges embedded font attachments, and coalesces minor timestamp gaps (`--chapter-merge-threshold`).

---

## 7. Video Decoding & Hardware Acceleration

### 7.1 Video Decoding (`vd_lavc`)
- Dynamically supports **every video codec compiled into FFmpeg `libavcodec`** (H.264/AVC, H.265/HEVC, AV1/dav1d, VP8, VP9, VVC, APV, MPEG-1/2/4, VC-1, ProRes, ProRes RAW, FFV1, DPX, MJPEG, Theora, etc.).
- **Decoder Controls**: `--vd-lavc-threads`, `--vd-lavc-fast`, `--vd-lavc-show-all` (corrupt frames), `--vd-lavc-bitexact`, `--vd-lavc-skiploopfilter`, `--vd-lavc-skipidct`, `--vd-lavc-skipframe`, `--vd-lavc-framedrop`, `--vd-lavc-assume-old-x264`, `--vd-lavc-check-hw-profile`, `--vd-apply-cropping`, `--vd-lavc-o` (arbitrary AVOptions), optional dedicated decoder thread queue (`--vd-queue-*`).
- **Direct Rendering (`--vd-lavc-dr=<auto|no|yes>`)**: Decodes directly into VO-allocated GPU-mapped host-cached memory (`get_buffer2_direct`).
- **GPU Film Grain Synthesis (`--vd-lavc-film-grain=<auto|cpu|gpu>`)**: Exports AV1/H.274 film grain side data to `gpu-next` (`VO_CAP_FILM_GRAIN`) for GPU shader synthesis instead of CPU synthesis.
- **Dolby Vision Profile 7 FEL**: Pairs Base Layer and Enhancement Layer decoded frames (`f_enhancement_pair`) for dual-layer GPU composition in `gpu-next`.

### 7.2 Hardware Decoding (`--hwdec`)
- **Selection Modes**: `no`, `auto`/`yes`, `auto-safe`, `auto-copy`, `auto-copy-safe`, `auto-unsafe`, `auto-copy-unsafe`, or explicit comma-separated priority lists.
- **Supported APIs (Direct Zero-Copy & `-copy` Copy-Back)**:
  - `d3d11va` / `d3d11va-copy` (Windows, supports 4:4:4 & high-bit-depth zero-copy via `--d3d11va-zero-copy`)
  - `vulkan` / `vulkan-copy` (Cross-platform Vulkan Video)
  - `dxva2` / `dxva2-copy` (Windows Direct3D 9)
  - `nvdec` / `nvdec-copy` (NVIDIA CUDA/NVDEC, `--cuda-decode-device`)
  - `vaapi` / `vaapi-copy` (Linux X11/Wayland/DRM & Windows VA-API)
  - `vdpau` / `vdpau-copy` (Linux X11 VDPAU)
  - `drm` / `drm-copy` (Linux V4L2/DRM PRIME)
  - `mediacodec` / `mediacodec-copy` (Android NDK MediaCodec)
  - `videotoolbox` / `videotoolbox-copy` (macOS & iOS VideoToolbox)
  - Plus any FFmpeg hardware/hybrid decoder wrappers (`qsv`, `amf`, `rkmpp`, `v4l2m2m`, `cuvid`, `opencl`, etc.).
- **Hardware Decode Robustness**: Configurable codec allowlist (`--hwdec-codecs`, default `h264,vc1,hevc,vp8,vp9,av1,prores,prores_raw,ffv1,dpx,apv`), automatic seamless fallback to software decoding (`--hwdec-software-fallback`, requeuing up to 32 packets), surface pool sizing (`--hwdec-extra-frames`), `--hwdec-image-format`, `--hwdec-threads`.

### 7.3 All 13 GPU Hardware Interop Backends (`--gpu-hwdec-interop`)
1. `d3d11va` (D3D11 native 1-copy / zero-copy)
2. `dxva2-dxgi` (D3D9 DXVA2 → DXGI/D3D11 shared texture)
3. `d3d11-egl` (D3D11 → ANGLE/EGL)
4. `dxva2-egl` (DXVA2 → ANGLE/EGL)
5. `vaapi` (X11/Wayland/DRM VA-API via `dmabuf_interop_gl`, `dmabuf_interop_pl`, `dmabuf_interop_wl`)
6. `videotoolbox` (macOS CGL/IOSurface OpenGL, iOS `CVOpenGLESTextureCache`, macOS/iOS Metal/libplacebo)
7. `dxva2-dxinterop` (WGL `WGL_NV_DX_interop`)
8. `cuda` (CUDA → OpenGL & CUDA → Vulkan external memory/semaphore)
9. `vdpau-gl` (X11/GLX `GL_NV_vdpau_interop`)
10. `drmprime` (DMA-BUF → OpenGL/Vulkan/Wayland, incl. Raspberry Pi 4 8/10-bit formats)
11. `drmprime-overlay` (Zero-copy Linux DRM/KMS atomic hardware video plane overlay)
12. `aimagereader` (Android `AImageReader` → `EGL_NATIVE_BUFFER_ANDROID`)
13. `vulkan` (Vulkan Video zero-copy directly into `libplacebo` `pl_gpu` textures)

---

## 8. Video Output Drivers & GPU Rendering Architecture

### 8.1 All 20 Video Output Drivers (`--vo`)
- **Graphical VOs**:
  1. **`gpu-next`** *(default)*: Modern `libplacebo`-powered GPU renderer (Vulkan, D3D11, OpenGL) with full HDR, Dolby Vision FEL, GPU film grain, `.cube` 3DLUTs, stereo OSD, scRGB, Wayland color management, and advanced tone/gamut mapping.
  2. **`gpu`** *(aliases `gl`, `opengl`)*: Classic custom GLSL GPU renderer (OpenGL, Vulkan via `ra_pl`, D3D11 via `shaderc` + `SPIRV-Cross` + `D3DCompile`).
  3. **`dmabuf-wayland`**: Zero-copy Wayland DMA-BUF presentation using fixed-function compositor hardware (preferred fallback VO on Wayland; supports BT.2100 & color-management-v1).
  4. **`drm`**: Direct Linux console rendering via DRM/KMS atomic modesetting (`xrgb8888`, `xrgb2101010`, `xbgr8888`, `xbgr2101010`, `rgb565`, `yuyv`, VRR, VT switching, hardware plane overlays).
  5. **`vdpau`**: Legacy X11 VDPAU output (`--vo-vdpau-*`).
  6. **`direct3d`** *(alias `direct3d_shaders`)*: Legacy Windows Direct3D 9 output.
  7. **`wlshm`**: Wayland shared-memory software output.
  8. **`xv`**: Legacy X11 XVideo output.
  9. **`mediacodec_embed`**: Android embedded `android.view.Surface` direct MediaCodec output.
  10. **`sdl`**: SDL 2.0 renderer (`--sdl-sw`, `--sdl-switch-mode`).
  11. **`vaapi`** *(deprecated)*: Legacy X11 VA-API output.
  12. **`x11`**: Legacy X11 SHM software output.
- **Terminal VOs** *(unified through `terminal_swapchain` with live terminal resize redraw & serialized status-line output)*:
  13. **`kitty`**: Kitty terminal graphics protocol (`--vo-kitty-use-shm`, tmux/GNU screen multiplexer passthrough, alt-screen).
  14. **`sixel`**: `libsixel` terminal graphics (8 dithering modes, fixed palette, color count/threshold controls).
  15. **`tct`**: True-color / 256-color Unicode terminal rendering (`half-blocks` or `plain`).
  16. **`caca`**: `libcaca` color ASCII art rendering.
- **Headless, Image, Encoding & Embedding VOs**:
  17. **`null`**: Headless null output (`--vo-null-fps`, benchmarking/audio-only).
  18. **`image`**: Exports every frame as an image sequence (`--vo-image-outdir`, supports JPG/PNG/WebP/JXL/AVIF).
  19. **`lavc`** *(hidden, encoding mode)*: Feeds frames into FFmpeg video encoders (`--o=...`).
  20. **`libmpv`** *(alias `opengl-cb`)*: Embedding Render API (OpenGL, D3D11, Software; `gpu-next`/`gpu`/`sw` renderers; also backs macOS `cocoa-cb`).

### 8.2 GPU APIs (`--gpu-api`) & Context Backends (`--gpu-context`)
- **Direct3D 11 (`d3d11`)**: `d3d11` (DXGI flip-model, exclusive fullscreen, composition mode, WARP software fallback, feature levels `9_1`–`12_1`, `rgba8`/`bgra8`/`rgb10_a2`/`rgba16f`, `srgb`/`linear`/`pq`/`bt.2020`).
- **Vulkan (`vulkan`)**: `winvk` (Windows), `waylandvk` (Wayland), `x11vk` (X11), `macvk` (macOS Metal/MoltenVK), `androidvk` (Android), `displayvk` (`VK_KHR_display` direct display), plus offscreen `vf_gpu_vulkan`. Configurable device, swap mode (`auto|fifo|fifo-relaxed|mailbox|immediate`), queue count (1–8), async transfer & compute.
- **OpenGL / OpenGL ES (`opengl`)**: `android` (Android EGL), `angle` (Windows ANGLE over D3D11), `win` (Windows WGL + DWM flush), `dxinterop` (WGL + D3D9Ex presentation), `wayland` (Wayland EGL), `x11egl` (X11 EGL), `x11` (legacy X11 GLX), `drm` (Linux DRM/KMS + GBM/EGL), plus offscreen `vf_gpu_egl` and `plain-gl` for `libmpv`. Supports ES toggle, PBO uploads, rectangle textures, FBO/EGL output format selection, and `--gpu-dumb-mode` fallback.
- **No-API**: `wldmabuf` (Wayland DMA-BUF).
- **Shader & ICC Caching**: Persistent disk caches (`--gpu-shader-cache`, `--gpu-shader-cache-dir`, `--icc-cache`, `--icc-cache-dir`) using SHA256 keys in `vo_gpu` (256-entry LRU, auto push-constant/UBO/SSBO packing) and auto-pruned `pl_cache` stores in `vo_gpu_next` (128 MiB shaders / 1536 MiB ICC).

---

## 9. Video Processing: Scaling, Color Management, HDR, Tone Mapping, Debanding, Dithering, Interpolation & Custom Shaders

### 9.1 Scaling Kernels, Filters & Windows
- **4 Independent GPU Scaler Units**: `scale` (luma up, default `lanczos`), `dscale` (luma down, default `hermite`), `cscale` (chroma up), `tscale` (temporal interpolation, default `oversample`).
- **GPU Fast/Fixed Kernels**: `bilinear`, `bicubic_fast`, `oversample`, `linear`.
- **Non-Polar (Separable 2-Pass) Kernels (16)**: `spline16`, `spline36`, `spline64`, `sinc`, `lanczos`, `ginseng`, `bicubic`, `hermite`, `catmull_rom`, `mitchell`, `robidoux`, `robidouxsharp`, `box`, `nearest`, `triangle`, `gaussian`.
- **Polar / EWA (2D Radial) Kernels (10)**: `jinc`, `ewa_lanczos`, `ewa_hanning`, `ewa_ginseng`, `ewa_lanczossharp`, `ewa_lanczos4sharpest`, `ewa_lanczossoft`, `haasnsoft`, `ewa_robidoux`, `ewa_robidouxsharp` (with `textureGatherOffset` and compute-shader optimizations).
- **Window Functions (15)**: `bartlett`, `cosine`, `hanning`, `tukey`, `hamming`, `quadric`, `welch`, `kaiser`, `blackman`, `sphinx`, `jinc`, `box`, `triangle`, `gaussian`, `sinc`.
- **Per-Unit & Pipeline Controls**: `-param1/2`, `-blur`, `-taper`, `-wparam`, `-wtaper`, `-clamp`, `-radius` (0.5–16), `-antiring` (0–1), `-window`, `--scaler-resizes-only`, `--correct-downscaling`, `--linear-downscaling`, `--linear-upscaling`, `--sigmoid-upscaling` (`--sigmoid-center`, `--sigmoid-slope`), `--sharpen` (unsharp mask), `--gpu-tex-pad-x/y`, background/border fills (`--background=<none|color|tiles>`, `--border-background=<none|color|tiles|blur>`, `--background-blur-radius`, `--corner-rounding`).
- **Hardware & Software Scalers**:
  - **Intel VSR** & **NVIDIA RTX Video Super Resolution** via `vf_d3d11vpp` (`scaling-mode=intel|nvidia`).
  - VDPAU `hqscaling` (0–9) & VA-API scaling (`default|fast|hq|nla`).
  - High-quality **`libzimg`** software scaler (`point`, `bilinear`, `bicubic`, `spline16`, `spline36`, `lanczos`, multithreaded `--zimg-threads`, dithering) and **`libswscale`** (`fast-bilinear`, `bilinear`, `bicubic`, `x`, `point`, `area`, `bicublin`, `gauss`, `sinc`, `lanczos`, `spline`).

### 9.2 Deinterlacing & Debanding
- **Automatic Hardware-Aware Deinterlacing (`--deinterlace=<no|yes|auto>`, `--deinterlace-field-parity=<auto|tff|bff>`)**:
  - Automatically dispatches to `vdpaupp` (VDPAU), `d3d11vpp` (D3D11), `bwdif_cuda` (CUDA), `bwdif_vulkan` (Vulkan), `vavpp` (VA-API), or software `bwdif` (FFmpeg).
- **GPU Debanding**: `--deband`, `--deband-iterations` (0–16), `--deband-threshold` (0–4096), `--deband-range` (1–64), `--deband-grain` (0–4096).

### 9.3 Dithering & Error Diffusion
- **GPU Dithering (`--dither`)**: `fruit` (blue noise, `--dither-size-fruit=2..8`), `ordered` (Bayer matrix), `error-diffusion`, `no`; `--dither-depth=<no|auto|-1..16>`, `--temporal-dither`, `--temporal-dither-period`.
- **10 Parallel GPU Error Diffusion Kernels (`--error-diffusion`)**: `simple`, `false-fs`, `sierra-lite` (default), `floyd-steinberg`, `atkinson`, `jarvis-judice-ninke`, `stucki`, `burkes`, `sierra-3`, `sierra-2`.
- **Software/Terminal Dithering**: `zimg` (`no`, `ordered`, `random`, `error-diffusion`) and `vo_sixel` (8 dithering algorithms).

### 9.4 Color Management, ICC Profiles & 3DLUTs
- **Color Spaces**: `bt.601`, `bt.709`, `smpte-240m`, `bt.2020-ncl`, `bt.2020-cl`, `bt.2100-pq`, `bt.2100-hlg`, `dolbyvision`, `rgb`, `xyz` (including linear light XYZ), `ycgco`, `ycgco-re`, `ycgco-ro`.
- **Primaries**: `bt.601-525`, `bt.601-625`, `bt.709`, `bt.2020`, `bt.470m`, `apple`, `adobe`, `prophoto`, `cie1931`, `dci-p3`, `display-p3`, `v-gamut`, `s-gamut`, `ebu3213`, `film-c`, `aces-ap0`, `aces-ap1`, plus custom CIE xy coordinates (`Rx,Ry,Gx,Gy,Bx,By,Wx,Wy`) for `--target-gamut`.
- **Transfer Functions**: `bt.1886`, `srgb`, `linear`, `gamma1.8`..`gamma2.8`, `prophoto`, `pq`, `hlg`, `v-log`, `s-log1`, `s-log2`, `st428`, **`scrgb`**.
- **Levels, Light, Chroma & Alpha**: `limited`/`full`, OOTF light types (`display`, `hlg`, `709-1886`, `gamma1.2`), all 6 chroma sample locations, straight/premultiplied alpha, 16 stereo 3D layouts (including stereo OSD in `gpu-next`), and full video equalizer (`--brightness`, `--contrast`, `--hue`, `--saturation`, `--gamma`, `--gamma-factor`).
- **ICC Color Management (`LittleCMS 2` / `libplacebo`)**: `--icc-profile`, `--icc-profile-auto` (automatic OS/monitor ICC query), `--use-embedded-icc-profile`, `--icc-intent` (0–3), `--icc-force-contrast`, `--icc-3dlut-size`, `--icc-use-luma`, `--sdr-adjust-gamma`, `--treat-srgb-as-power22`.
- **Custom `.cube` 3D LUTs (`gpu-next`)**: `--lut`, `--image-lut`, `--target-lut` with `--lut-type` / `--image-lut-type` (`auto|native|normalized|conversion`).

### 9.5 HDR, Dolby Vision, Tone Mapping & Gamut Mapping
- **HDR Standards**: **HDR10** (SMPTE ST 2086 + MaxCLL/MaxFALL), **HDR10+** (SMPTE ST 2094-40 dynamic), **HLG** (ARIB STD-B67 / BT.2100), **Dolby Vision** (RPU metadata + Profile 7 FEL dual-layer rendering in `gpu-next`), **scRGB** (`--target-trc=scrgb`), and hardware **NVIDIA RTX Video HDR** SDR-to-HDR (`vf_d3d11vpp`).
- **Dynamic Peak Detection**: Real-time compute-shader scene luminance analysis (`--hdr-compute-peak`, `--hdr-peak-percentile`, `--hdr-peak-decay-rate`, `--hdr-scene-threshold-low/high`, `--allow-delayed-peak-detect`).
- **All 12 Tone-Mapping Algorithms (`--tone-mapping`)**: `auto`, `clip`, `mobius`, `reinhard`, `hable`, `gamma`, `linear`, `spline`, `bt.2390`, `bt.2446a`, `st2094-40`, `st2094-10`.
- **Tone-Mapping & Target Controls**: `--tone-mapping-param`, `--inverse-tone-mapping`, `--tone-mapping-max-boost`, `--tone-mapping-visualize` (live LUT graph overlay), `--hdr-contrast-recovery`, `--hdr-contrast-smoothness`, `--hdr-mastering-clip`, `--hdr-film-strength`, 11 `gpu-next` curve tuning constants (`knee-*`, `slope-*`, `spline-contrast`, `reinhard-contrast`, `linear-knee`, `exposure`), `--target-prim`, `--target-trc`, `--target-peak`, `--hdr-reference-white` (follows OS SDR white level on Windows/Wayland, including subtitles & OSD), `--target-contrast`, `--target-gamut`, `--target-colorspace-hint` (`target|source|source-dynamic`, `--target-colorspace-hint-strict`), `--sub-hdr-peak`, `--image-subs-hdr-peak`, `--libplacebo-opts`.
- **All 10 Gamut-Mapping Modes (`--gamut-mapping-mode`)**: `auto`, `clip`, `perceptual`, `relative`, `saturation`, `absolute`, `desaturate`, `darken`, `warn`, `linear`.

### 9.6 Frame Interpolation, Optical-Flow FRC & Frame Presentation Sync
- **Temporal Frame Interpolation**: `--interpolation`, `--interpolation-threshold`, `--interpolation-preserve`, and `--tscale` (supports `oversample`, `linear`, and 26+ convolution/window kernels).
- **Hardware Optical-Flow Frame Rate Conversion**: AMD AMF FRC (`--vf=amf_frc`) and Vulkan FRUC extension enablement (`vf_fruc_vulkan`).
- **Presentation Feedback & Adaptive Vsync/VRR (`present_sync.c`, `vo.c`)**:
  - Native presentation timing on Wayland (`wp_presentation`), X11 (`XPresent`), DRM/KMS (`page_flip_handler`), D3D11 (`GetFrameStatistics`), and macOS Vulkan.
  - Adaptive vsync grid tracking with hysteresis, automatic **VRR (Variable Refresh Rate)** detection and exact-PTS pacing, swapchain lateness mitigation, display FPS estimation, and driver skipped-vsync detection.
- **All 9 A/V Sync Modes (`--video-sync`)**:
  1. `audio` (default — sync video to audio clock)
  2. `display-resample` (sync video to display vsync + resample audio with rewritten low-pass drift compensation)
  3. `display-resample-vdrop` (resample audio for FPS ratio + drop/repeat video frames on drift)
  4. `display-resample-desync` (resample audio for FPS ratio without drift compensation)
  5. `display-tempo` (sync to display vsync + adjust audio via pitch-preserving tempo filter)
  6. `display-adrop` (sync to display vsync + drop/repeat audio frames)
  7. `display-vdrop` (sync to display vsync + drop/repeat video frames without changing audio)
  8. `display-desync` (sync to display vsync, ignore audio)
  9. `desync` (sync to system clock, ignore audio)

### 9.7 Custom User GLSL Shaders (`--glsl-shaders`, `--glsl-shader-opts`)
- **Block Directives (`//!`)**:
  - `//!HOOK` (with `HOOK`, `BIND`, `SAVE`, `DESC`, `OFFSET`, `WIDTH`, `HEIGHT`, `WHEN`, `COMPONENTS`, `COMPUTE` workgroup/thread sizes).
  - `//!TEXTURE` (custom 1D/2D/3D hex LUT textures with `SIZE`, `FORMAT`, `FILTER`, `BORDER`).
  - `//!PARAM` (runtime-tunable shader parameters of type `float`, `int`, `DEFINE`, or `ENUM` with `MIN`/`MAX`/`DESC`, usable directly in RPN `WIDTH`/`HEIGHT`/`WHEN` expressions).
- **All 16 Legal Hook Stages**: `RGB`, `LUMA`, `CHROMA`, `ALPHA`, `XYZ`, `NATIVE`, `MAINPRESUB`, `MAIN`, `CHROMA_SCALED`, `ALPHA_SCALED`, `LINEAR`, `SIGMOID`, `PREKERNEL`, `POSTKERNEL`, `SCALED`, `OUTPUT`.
- **RPN Expression Engine (`szexpr`)**: Arithmetic, comparison, logical operators, texture dimensions (`NAME.w`/`h`), `NATIVE_CROPPED`, `OUTPUT`, and `PARAM` names.
- **Auto-Injected Per-Frame `PARAM`s**: `PTS`, `chroma_offset_x/y`, `min_luma`, `max_luma`, `max_cll`, `max_fall`, `scene_max_r/g/b`, `scene_avg`, `max_pq_y`, `avg_pq_y`, plus built-in texture sampling helpers (`NAME_tex`, `NAME_texOff`, `NAME_map`, `random`, `frame`, etc.).

---

## 10. Filter Graph Engine & Video/Audio Filters

### 10.1 Filter Graph Core (`filters/`)
- Pull/push single-frame-buffered pin graph (`mp_filter`, `mp_pin`, `mp_frame` for video/audio/packet/EOF), priority scheduling, lock-free interruption, async cross-thread queues (`f_async_queue`), error isolation (failed user filters degrade to passthrough without crashing), live non-destructive filter list editing (`@label`, `!` disable prefix), per-filter PTS delay measurement, and runtime `vf-command`/`af-command` & `vf-metadata`/`af-metadata`.
- **Internal & Automatic Filters**: `enhancement_pair` (Dolby Vision Profile 7 BL+EL PTS matching), `deint` (auto HW/SW deinterlacer), `autorotate`, `autovflip`, `autoaspeed` (auto `scaletempo2`/`drop`), `autoconvert` (HW↔HW map, HW↔SW transfer, `zimg`/`swscale`, `swresample`), `hwupload`/`hwdownload`, `swscale`, `swresample` (custom channel matrix mixing + smooth ≤1% sync compensation), `demux_in`, `decoder_wrapper`, `frame_duration`, `fixed_aframe_size`, `nop`/`dummy`.
- **Multi-Track Complex Filtergraphs (`--lavfi-complex`)**: Connects arbitrary decoded tracks (`[vidN]`, `[aidN]`) through full FFmpeg `libavfilter` graphs into `[vo]` and `[ao]` outputs.

### 10.2 All 11 Video Filters (`--vf`)
1. **`format`**: Override or convert pixel format, dimensions, DAR, rotation, stereo 3D, color matrix/primaries/transfer/levels/light/chroma/alpha, HDR luma metadata (`min/max-luma`, `max-cll`, `max-fall`), strip Dolby Vision / EL / HDR10+ / film grain metadata, or force `zimg`/`sws` scaler and HW↔HW mapping.
2. **`lavfi`**: Full single-in/single-out FFmpeg `libavfilter` video graph (`graph`, `o`, `hwdec_interop`).
3. **`lavfi-bridge`** *(+ automatic fallback for any `--vf=<ffmpeg-filter>` or `lavfi-<name>`)*: Direct access to hundreds of FFmpeg video filters.
4. **`sub`**: Burns subtitles into video frames in software at the filter's position in the chain, with optional top/bottom letterbox margins.
5. **`fingerprint`** (`HAVE_ZIMG`): Computes 8×8 or 16×16 grayscale hex frame fingerprints exposed via `vf-metadata` (used for logo/intro skipping).
6. **`vapoursynth`** (`HAVE_VAPOURSYNTH`): Real-time bridge to VapourSynth `.vpy` Python scripts (`buffered-frames`, `concurrent-frames`, `user-data`, full frame properties & display FPS/res variables).
7. **`vdpaupp`** (`HAVE_VDPAU`): VDPAU hardware deinterlacing (`first-field`, `bob`, `temporal`, `temporal-spatial`), inverse telecine (`pullup`), denoise, sharpen, and HQ scaling (0–9).
8. **`vavpp`** (`HAVE_VAAPI`): VA-API hardware VPP deinterlacing (`auto`, `first-field`, `bob`, `weave`, `motion-adaptive`, `motion-compensated`).
9. **`d3d11vpp`** (`HAVE_D3D_HWACCEL`): Direct3D 11 `ID3D11VideoProcessor` hardware deinterlacing (`blend`, `bob`, `adaptive`, `mocomp`, `ivtc`), format/colorspace conversion, **Intel Video Super Resolution**, **NVIDIA RTX Super Resolution**, and **NVIDIA RTX Video HDR** (SDR→HDR10).
10. **`amf_frc`** (`HAVE_AMF`): AMD AMF optical-flow 2× Frame Rate Conversion (`low`/`high`/`super`/`auto` profiles, native/performance motion search, confidence fallback, debug indicator).
11. **`gpu`** (`EGL` or `Vulkan`): Runs the `vo_gpu` shader pipeline offscreen as a video filter (outputting downloadable RGBA frames).

### 10.3 All 9 Audio Filters (`--af`)
1. **`lavfi`**: Full FFmpeg `libavfilter` audio graph (`graph`, `fix-pts`, `o`).
2. **`lavfi-bridge`** *(+ automatic fallback for any `--af=<ffmpeg-filter>` or `lavfi-<name>`)*: Direct access to all FFmpeg audio filters (EQ, dynamics, loudnorm, surround upmix/downmix, etc.).
3. **`scaletempo2`** *(default pitch-preserving tempo scaler)*: Chromium-derived high-quality WSOLA tempo scaler (`search-interval`, `window-size`, `min-speed`, `max-speed`).
4. **`scaletempo`**: Classic SoundTouch-inspired WSOLA tempo/pitch scaler (`scale`, `stride`, `overlap`, `search`, `speed=tempo|pitch|both|none`).
5. **`lavfi-tempo`**: Tempo scaling via FFmpeg `atempo` or Librempeg `ascale`.
6. **`rubberband`** (`HAVE_RUBBERBAND`): Studio-grade real-time time-stretching and pitch-shifting via `librubberband` (R2 `faster` & R3 `finer` engines, formant preservation, transient/detector/phase/window/smoothing controls, runtime `set-pitch` & `multiply-pitch` commands).
7. **`format`**: Forces audio sample format, sample rate, or channel layout conversion/override.
8. **`lavcac3enc`**: Real-time multichannel PCM-to-AC-3 encoding (up to 640 kbps) with optional IEC 61937 S/PDIF framing (`tospdif`, `bitrate`, `minch`).
9. **`drop`**: Frame-dropping/repeating speed adapter for S/PDIF passthrough and `display-adrop`.

---

## 11. Audio Decoding, Channel Mapping & Audio Output Drivers

### 11.1 Audio Sample Formats & Decoders
- **Sample Formats**:
  - Packed PCM: `u8`, `s16`, `s32` (including 24-bit packed & 24-in-32 MSB-padded output packing), `s64`, `float`, `double`.
  - Planar PCM: `u8p`, `s16p`, `s32p`, `s64p`, `floatp`, `doublep`.
  - IEC 61937 S/PDIF Passthrough: `spdif-aac`, `spdif-ac3`, `spdif-dts`, `spdif-dtshd`, `spdif-eac3`, `spdif-mp3`, `spdif-truehd`.
  - **DSD Formats**: **`dop`** (DSD-over-PCM 24-in-32) and **`dsd`** (raw MSBF interleaved DSD bitstream).
- **All 3 Audio Decoders**:
  1. **`ad_lavc`**: All FFmpeg `libavcodec` audio decoders, with `--ad-lavc-ac3drc`, `--ad-lavc-downmix`, `--ad-lavc-threads`, `--ad-lavc-o`, gapless start/end `AV_FRAME_DATA_SKIP_SAMPLES` trimming, raw DSD output support, and NaN/Inf/denormal float sanitization.
  2. **`ad_spdif`**: IEC 61937 bitstream passthrough (`--audio-spdif=<list>`) for `aac`, `ac3`, `dts`, `dts-hd` (HRA/MA/MA X/IMAX), `eac3`, `mp3`, and `truehd`, with automatic fallback to PCM decode if the AO rejects passthrough.
  3. **`ad_dsd`**: DSD-over-PCM (DoP) passthrough (`--audio-spdif=dsd`) for `dsd_lsbf`, `dsd_lsbf_planar`, `dsd_msbf`, `dsd_msbf_planar`, and lossless `dst` (DSD64 and higher).

### 11.2 Channel Mapping & Audio Engine Features
- **Channel Mapping Engine**: Supports up to **64 channels**, **31 speaker IDs** (WAVEFORMATEXTENSIBLE + FFmpeg top/bottom/wide/direct extensions + `na` padding), **43 built-in named layouts** (from `mono`/`stereo` through `5.1`/`7.1`/`octagonal`/`cube`/`hexadecagonal`/`22.2`), safe multichannel protection (`--audio-channels=auto-safe`), smart speaker-replacement negotiation, `libswresample` custom mix matrices (`--audio-resample-*`, `--audio-normalize-downmix`, `--audio-swresample-o`), and FFmpeg `AVChannelLayout` interop.
- **Volume, Gain & ReplayGain**:
  - Cubic software volume (`--volume`, `--volume-max` up to 1000%), dB gain (`--volume-gain`, `--volume-gain-min/max`), `--mute`, hardware mixer control (`ao-volume`/`ao-mute`), and **ReplayGain** (`--replaygain=<no|track|album>`, `--replaygain-preamp`, `--replaygain-clip`, `--replaygain-fallback`, supporting standard tags & Opus R128).
- **Gapless Audio**: `--gapless-audio=<no|yes|weak>` keeps the AO open across track boundaries for seamless album playback.
- **Exclusive Mode**: `--audio-exclusive` supported on `wasapi`, `coreaudio` (auto-redirects to `coreaudio_exclusive` hog mode), `pipewire`, `aaudio`, and `audiounit`.
- **Device Enumeration, Hotplug & Live Reload**: Live hotplug notifications (`coreaudio`, `pipewire`, `pulse`, `wasapi`), device listing (`--audio-device=help` / `audio-device-list`), automatic AO reload on device change/disconnect (`ao-reload`), `--audio-wait-open`, `--audio-stream-silence`, `--audio-fallback-to-null`, `--audio-buffer`, `--audio-client-name`, `--audio-set-media-role`.

### 11.3 All 19 Audio Output Drivers (`--ao`)
1. **`pipewire`** (Linux): Pull-mode, all PCM + 7 S/PDIF codecs, exclusive mode, per-channel/global volume & mute, stream title, hotplug, media role, `--pipewire-buffer`, `--pipewire-remote`.
2. **`pulse`** (Linux/BSD): Push-mode, PCM + 7 S/PDIF codecs, volume/mute, stream title, hotplug, media role, `--pulse-host`, `--pulse-buffer`, `--pulse-latency-hacks`, `--pulse-allow-suspended`.
3. **`alsa`** (Linux): Push-mode, PCM (incl. 24-bit packed/padded, planar `--alsa-non-interleaved`) + IEC 958 S/PDIF, hardware mixer volume/mute, ALSA channel map API, device enumeration, `--alsa-resample`, `--alsa-buffer-time`, `--alsa-periods`.
4. **`wasapi`** (Windows): Event-driven pull-mode, PCM (incl. 24-bit), all 7 S/PDIF codecs, **DoP (DSD-over-PCM)**, shared & **exclusive mode** (`--wasapi-exclusive-buffer`), session volume/mute/title, `IMMNotificationClient` hotplug, auto-reload.
5. **`coreaudio`** (macOS): AUHAL pull-mode, linear PCM, volume, hotplug, auto-redirects non-PCM / exclusive to `coreaudio_exclusive`, `--coreaudio-change-physical-format`.
6. **`coreaudio_exclusive`** (macOS): Direct HAL hog-mode exclusive output, physical format switching, S/PDIF (`kAudioFormat60958AC3`) & `--coreaudio-spdif-hack`.
7. **`avfoundation`** (macOS): `AVSampleBufferAudioRenderer` pull-mode with **Apple Spatial Audio**, hardware pause, volume & mute.
8. **`audiounit`** (iOS): AudioUnit pull-mode, PCM & S/PDIF, exclusive audio session mode.
9. **`audiotrack`** (Android JNI): Pull-mode, PCM + `ENCODING_IEC61937` S/PDIF, media role, `--audiotrack-pcm-float`, `--audiotrack-session-id`.
10. **`aaudio`** (Android NDK API ≥ 26): Pull-mode, S16/S32/Float + IEC61937 S/PDIF, exclusive mode, performance modes (`low-latency`, `power-saving`), auto-reload.
11. **`opensles`** (Android): Pull-mode stereo PCM (`--opensles-frames-per-enqueue`, `--opensles-buffer-size-in-ms`).
12. **`jack`** (Cross-platform): Real-time `floatp` pull-mode, auto-connect, waveext or arbitrary channel layout (`--jack-*`).
13. **`oss`** (BSD/Linux): OSSv4 push-mode, PCM & S/PDIF, mixer volume, device listing.
14. **`sndio`** (OpenBSD/Unix): Push-mode, mono/stereo/4.0/5.1/7.1, hardware volume.
15. **`openal`** (Cross-platform): Push-mode, volume/mute, `AL_SOFT_direct_channels` HRTF bypass (`--openal-*`).
16. **`sdl`** (Cross-platform): SDL 2.0 pull-mode (`--sdl-buflen`).
17. **`null`**: Simulated real-time or untimed audio sink for benchmarking and bug/drift testing (`--ao-null-*`).
18. **`pcm`**: Dumps decoded audio to WAV (`WAVE_FORMAT_EXTENSIBLE`) or raw PCM file (`--ao-pcm-file`, `--ao-pcm-waveheader`, `--ao-pcm-append`).
19. **`lavc`** *(hidden, encoding mode)*: Feeds fixed-frame audio chunks to FFmpeg audio encoders (`--o=...`).

---

## 12. Subtitles, Closed Captions & Subtitle Filters

### 12.1 Dual Subtitles & Subtitle Renderers
- **Dual Simultaneous Subtitles**: Primary (`--sid`) and secondary (`--secondary-sid`) tracks with independent delay (`--sub-delay` / `--secondary-sub-delay`), vertical position (`--sub-pos` / `--secondary-sub-pos`), scaling (`--sub-scale` / `--secondary-sub-scale`), visibility, ASS override mode, text/timing/lines properties, and `sub-step` / `sub-seek` navigation.
- **`sd_ass` (`libass` + `lavc_conv`)**:
  - Native **ASS/SSA** rendering plus conversion of all FFmpeg text subtitle formats (**SRT/SubRip, WebVTT [incl. WebM], MicroDVD, SAMI, RealText, SBV, LRC, MOV Text, plain text**).
  - **CEA-608 / A53 Closed Captions (`eia_608`)**: Automatically extracted from video bitstream `AV_FRAME_DATA_A53_CC` (`--sub-create-cc-track`) or external `.scc` files.
  - **DVB Teletext (Text/ASS mode)** (`--teletext-page=<-1|0|100-999>`) and **ARIB Captions (ASS mode)**.
  - Duplicate packet deduplication (position or 64-bit FNV-1a hash + ReadOrder), full-track preloading, `sub-lines` inspection, Unicode wrapping & BiDi (`--sub-vsfilter-bidi-compat`), VSFilter color compatibility (`--sub-ass-vsfilter-color-compat`), plaintext shadow track (`--sub-ass=no` / `override=strip`).
- **`sd_sbr` (`subrandr`, `HAVE_SUBRANDR`)**:
  - Native renderer for **YouTube SRV3 (`.srv3` / `.ytt`)** subtitles with instanced atlas packing, margin/forced-event controls, and `sub-text`/`sub-lines` extraction.
- **`sd_lavc` (Bitmap Subtitles)**:
  - Decodes **Blu-ray PGS (`hdmv_pgs_subtitle`)**, **DVD/VobSub (`dvd_subtitle`, including interactive DVD menu button highlight palette injection)**, **DVB Bitmap (`dvb_subtitle`)**, **XSUB**, **DVB Teletext (bitmap mode)**, and **ARIB Captions (bitmap mode)**.
  - Supports `--sub-forced-events-only`, `--sub-gray`, `--sub-gauss` (0–3 Gaussian blur), `--stretch-dvd-subs`, `--stretch-image-subs-to-screen`, `--image-subs-video-resolution`, seekpoint history for `sub-step`/`sub-seek`, and `--sub-lavc-o`.

### 12.2 Styling, Fonts, Timing & Charset Auto-Detection
- **Styling & Positioning**: Full customization of font, size, color, outline/border color & size, shadow/background color & offset, border style (`outline-and-shadow`, `opaque-box`, `background-box`), spacing, X/Y margins & dynamic Y-offset, alignment, justification, blur, bold, italic, line spacing, hinting, HarfBuzz complex shaping (`--sub-shaper`), ASS style override files (`--sub-ass-styles`, `--sub-ass-style-overrides`), sign scaling, HDR peak (`--sub-hdr-peak`, `--image-subs-hdr-peak`), and video-space blending (`--blend-subtitles`).
- **Fonts**: Embedded container font attachments (`--embeddedfonts`, TTF/TTC/OTF/OTC), `~~/fonts` (`--sub-fonts-dir`), fallback `~~/subfont.ttf`, custom `~~/fonts.conf`, and selectable provider (`--sub-font-provider=<auto|none|fontconfig>`).
- **Timing Controls**: `--sub-delay`, `--sub-speed`, `--sub-fps`, `--sub-stretch-durations`, `--sub-fix-timing` (threshold/keep), `--sub-clear-on-seek`, `--sub-past-video-end`.
- **Charset Detection & Recoding (`--sub-codepage`)**: UTF-8/UTF-16 BOM detection → UTF-8 validation → automatic charset guessing via **`uchardet`** → **`iconv`** recoding (with `EUC-KR`→`CP949` mapping and Latin-1 sanitizer fallback).

### 12.3 Subtitle Filters (Applied in Order: SDH → POSIX Regex → JS RegExp)
1. **SDH Filter (`--sub-filter-sdh`, `--sub-filter-sdh-harder`, `--sub-filter-sdh-enclosures`)**: Strips speaker labels (`NAME:`, `[NAME]:`), parenthesized/bracketed sound/music descriptions (preserving ASS `{...}` tags), and cleans orphaned dialogue hyphens/empty lines.
2. **POSIX Extended Regex Filter (`--sub-filter-regex`)**: Case-insensitive extended regex event dropping (`--sub-filter-regex-enable`, `--sub-filter-regex-plain`, `--sub-filter-regex-warn`).
3. **JavaScript RegExp Filter (`--sub-filter-jsre`, MuJS)**: Full JS regex event dropping in an isolated VM.

---

## 13. On-Screen Display (OSD), Built-in UI & Terminal Interface

### 13.1 Core OSD Engine
- **6-Layer Compositing**: Primary sub, secondary sub, disc menu bitmap, built-in OSD text/bar, script/client ASS overlays (`osd-overlay`, multi-owner z-ordered with bounding-box calculation), and raw BGRA bitmap overlays (`overlay-add`/`overlay-remove` with HDR/colorspace parameters).
- **OSD Levels (`--osd-level=0..3`)**: Off, interaction-only, time, time/duration/percentage; custom templates (`--osd-msg1/2/3`, `--osd-status-msg`, `--osd-playing-msg`), `--osd-duration`, `--osd-fractions`, `--osd-on-seek`, `--video-osd`.
- **Vector Progress/Property Bar**: Drawn in ASS `\p4` with function icon, fill bar, chapter & A-B loop ticks (`--osd-bar-*`).
- **Embedded Symbol Font (`sub/osd_font.otf` — `mpv-osd-symbols`)**: Classic playback/equalizer symbols (`U+E001–E115`) plus Microsoft **Fluent UI System Icons** (`U+E200–E215`), accessible via `${osd-sym-cc}`.
- **Property Expansion Engine**: `${prop}`, `${=prop}` (raw), `${>prop}` (fixed-width), `${prop:fallback}`, `${?prop:str}` / `${!prop:str}`, and `${?prop==val:str}` / `${!prop==val:str}` conditionals, usable across OSD, window title, terminal status, and commands.

### 13.2 Built-in Interactive UI (Lua)
- **On-Screen Controller (`osc.lua`, `--osc`)**:
  - **7 Layouts**: `bottombar` (default), `topbar`, `slimbottombar`, `slimtopbar`, `box`, `slimbox`, `floating`.
  - **Icon Themes**: `classic` and `fluent` (auto-selected for `floating`).
  - **Seekbar & Chapters**: `bar`/`diamond`/`knob` styles, keyframe vs exact scrubbing, cached/seekable range display, chapter ticks & hover names, wheel seeking, total/remaining/ms timecodes.
  - **Thumbnail Preview API**: Exposes `user-data/osc/draw-preview` for third-party thumbnailer scripts.
  - **Window Controls & Custom Title Bar**: Native borderless controls plus the persistent `customtitlebar` in `pseudo-gui` / `--profile=custom-title-bar`.
  - **Idle & Audio-Only Screens**: mpv vector logo (with optional December Santa hat), audio-only splash screen, dynamic video/OSD/sub margin boxing (`boxvideo`, `dynamic_margins`), visibility modes (`auto|never|always`), fade/deadzone tuning, customizable button bindings, and up to **99 user-defined custom buttons**.
- **Interactive Console & Fuzzy Picker (`console.lua` + `commands.lua`, `` ` ``)**:
  - Works in **both the video window (ASS OSD) and the terminal**.
  - Emacs/Readline editing, clipboard paste/copy, command history + **Ctrl+R** fuzzy history search + optional persistent history (`~~state/command_history.txt`), `help [cmd]`, colorized live log viewer, context-aware **Tab completion** (commands, properties, options, profiles, filter labels, `$PATH` executables, filesystem paths, async completions), and multi-term `fzy` fuzzy / `'`-prefixed exact list filtering.
- **Context Menu (`etc/menu.conf` + `select.lua` + `context_menu.lua`, Right-Click)**:
  - Hierarchical menu driven by `menu.conf` with dynamic submenus (`$playlist`, `$tracks`, `$video-tracks`, `$audio-tracks`, `$sub-tracks`, `$secondary-sub-tracks`, `$chapters`, `$editions`, `$audio-devices`, `$profiles`) and conditional `checked=`/`disabled=`/`hidden=` expressions.
  - Renders via native **Win32 `HMENU`** on Windows, native **`NSMenu`** on macOS, or the cross-platform **ASS `context_menu.lua`** (with cascading submenus, checkmarks, right-aligned key hints, `&` mnemonic keyboard accelerators, pagination, hover timers, rounded corners) on Linux and D3D11 exclusive fullscreen.
- **On-Screen Statistics Overlay (`stats.lua`, `i` / `I` / `?`)**:
  - **7 Pages**: **Page 1** (Playback/file/video/audio/HDR/cache summary), **Page 2** (Per-pass GPU/VO frame timings + perf graphs), **Page 3** (Input cache stats + live ring-buffer graphs), **Page 4** (Searchable active key bindings + CLI batch dump `stats-bindlist`), **Page 5** (Selected/all tracks detail), **Page 6** (Persistent A/V & presentation sync telemetry with mean/stddev, line graphs, histograms, and drop/delay/mistime event markers), **Page 0** (Internal profiler & Lua/JS script memory usage); also displays live tone-mapping LUT graphs.
- **Interactive Selector Pickers (`select.lua`, 21 bindings)**:
  - Fuzzy pickers for playlist, video/audio/sub/secondary-sub/all tracks, chapters, editions, primary & secondary subtitle lines (jump to line!), audio devices, watch history, watch later entries, key bindings, runtime property inspector, plus quick-open for `mpv.conf`, `input.conf`, online docs, and chat.
- **Interactive Pan & Zoom (`positioning.lua`)**: `pan-x`/`pan-y`, `drag-to-pan`, `align-to-cursor`, and `cursor-centric-zoom` (supports mouse cursor and multi-touch midpoint).

### 13.3 Terminal Interface & Logging
- Customizable live status line (`--term-status-msg`, shows pause/buffering, A/V time/%, speed, A-V sync, encoding ETA, DS ratio, dropped frames, cache status), `--term-osd` (prints OSD & plain subtitles in terminal when headless), `--term-osd-bar` (`--term-osd-bar-chars`), `--term-title`, `--term-playing-msg`, `--term-show-tracks`, `--term-show-editions`.
- Per-module verbosity (`--msg-level=<mod=lvl,...>`), `--quiet`, `--really-quiet`, `--msg-color`, `--msg-module`, `--msg-time`, `--log-file`, `-v`, `MPV_VERBOSE`, and `flush-status-line`.

---

## 14. Window Management & Video Geometry

- **Window State & Chrome**: `--fullscreen` (`--fs`), `--native-fs`, `--border`, `--title-bar`, `--window-minimized`, `--window-maximized`, `--ontop`, `--ontop-level=<window|system|desktop|N>`, `--on-all-workspaces`, `--show-in-taskbar`, `--taskbar-progress`, `--snap-window`, `--focus-on=<never|open|all>`, `--input-cursor-passthrough` (click-through window), `--window-dragging`, `--title` (property-expanded), `--force-media-title`, `--x11-name`, `--wayland-app-id`, `--wid` (native window handle embedding).
- **Window Sizing & Multi-Monitor Placement**: `--geometry` (position, size, percentage, and workspace selection), `--autofit`, `--autofit-larger`, `--autofit-smaller`, `--auto-window-resize`, `--window-scale`, `--window-content-top-padding`, `--force-window-position`, `--hidpi-window-scale`, `--keepaspect`, `--keepaspect-window`, `--screen`/`--screen-name`, `--fs-screen` (`current|all|N`)/`--fs-screen-name`, `--monitoraspect`, `--monitorpixelaspect`, `--force-render`.
- **Cursor & Power Management**: `--cursor-autohide=<no|always|ms>`, `--cursor-autohide-fs-only`, `--stop-screensaver=<no|yes|always>` (XScreenSaver/DPMS, Wayland idle-inhibit, Win32 `SetThreadExecutionState`, macOS `IOPMAssertion`).
- **Video Geometry & Transforms**: `--video-zoom`, `--video-pan-x/y`, `--video-align-x/y`, `--video-scale-x/y`, `--video-margin-ratio-left/right/top/bottom`, `--video-crop`, `--video-rotate` (`0..359` / `no`), `--video-aspect-override`, `--video-aspect-method`, `--video-unscaled=<no|yes|downscale-big>`, `--video-recenter`, `--panscan` (`0..1`).

---

## 15. Input System, Commands, Properties, Clipboard & JSON IPC

### 15.1 All 10 Input Sources
1. **Keyboard**: Layout-translated UTF-8 Unicode (NFKC), control/function (`F1`–`F24`)/keypad keys, `Shift+`/`Ctrl+`/`Alt+`/`Meta+` modifiers, `--input-right-alt-gr`, `--native-keyrepeat`, `--input-ar-delay`/`--input-ar-rate`, `--input-key-fifo-size`, `--input-ime` (Wayland/Windows IME), `CLOSE_WIN`/`UNMAPPED`/`ANY_UNICODE`.
2. **Mouse & Multi-Click**: 20 buttons (`MBTN_LEFT`..`MBTN19`), synthesized double-clicks (`--input-doubleclick-time`), high-resolution fractional scrolling (`WHEEL_UP/DOWN/LEFT/RIGHT`, `--input-preprocess-wheel`), hover/enter/leave tracking, built-in drag-to-move (`--input-builtin-dragging`, `--input-dragging-deadzone`).
3. **Multi-Key Sequences**: Up to 16-key chord sequences (e.g. `g-p`, `a-b-c`) with longest-match resolution.
4. **Touchpad & Trackpad Gestures**: macOS pinch-to-zoom, high-precision 2-finger scroll, macOS Touch Bar, scriptable multi-touch gestures via `touch-pos`.
5. **Multi-Touch**: Native touch on Wayland & Windows (`--native-touch`), multi-point `touch-pos`, optional mouse emulation (`--input-touch-emulate-mouse`).
6. **Graphics Tablet (Wayland `tablet-unstable-v2`)**: Stylus tip/proximity/buttons (`TABLET_TOOL_*`), up to 10 pad buttons, rings/strips, `tablet-pos`, optional mouse emulation (`--input-tablet-emulate-mouse`).
7. **Drag-and-Drop**: X11 `Xdnd` v5, Wayland `wl_data_device`, Windows OLE `IDropTarget` (resolves `.lnk` shortcuts & URLs), macOS `NSDraggingDestination`; auto-detects subtitle drops vs media drops (`--drag-and-drop=<no|auto|replace|append|insert-next>`, `--input-builtin-drag-and-drop`, `dropped-files` property).
8. **Media Keys & OS Media Controls**: Full multimedia keycodes (`PLAY`, `PAUSE`, `STOP`, `NEXT`, `PREV`, `VOLUME_*`, `MUTE`, etc.), `--input-media-keys`, Windows SMTC & macOS `MPRemoteCommandCenter` (`--media-controls`).
9. **SDL2 Gamepad (`--input-gamepad`, `HAVE_SDL2_GAMEPAD`)**: Hotpluggable game controller support mapping 15 buttons + dual analog sticks + triggers with deadzone filtering.
10. **Programmatic & Testing Input**: `--input-test` (dry-run OSD binding inspector), `--input-commands`, `--input-keylist`, `--input-cmdlist`, runtime `mouse`/`keybind`/`keypress`/`keydown`/`keyup`.

### 15.2 Input Sections, Prefixes & All 89 Commands
- **Input Sections**: Stack-ordered binding layers (`default`, `encode`, `discnav`, and script-defined sections via `define-section`/`enable-section`/`disable-section` with `exclusive`, `allow-hide-cursor`, `allow-vo-dragging`, and per-section mouse hit-test areas).
- **All 12 Command Prefixes**: `osd-auto`, `no-osd`, `osd-bar`, `osd-msg`, `osd-msg-bar`, `expand-properties`, `raw`, `repeatable`, `nonrepeatable`, `nonscalable`, `async`, `sync`.
- **All 89 Built-in Commands**:
  - *Playback*: `seek`, `revert-seek`, `frame-step`, `frame-back-step`, `ab-loop`, `quit`, `quit-watch-later`, `stop`, `drop-buffers`, `discnav`.
  - *Properties*: `set`, `del`, `add`, `cycle`, `multiply`, `cycle-values`, `change-list`, `notify-property`.
  - *Playlist*: `loadfile`, `loadlist`, `playlist-next`, `playlist-prev`, `playlist-next-playlist`, `playlist-prev-playlist`, `playlist-play-index`, `playlist-clear`, `playlist-remove`, `playlist-move`, `playlist-shuffle`, `playlist-unshuffle`.
  - *Tracks & Subtitles*: `sub-add`, `audio-add`, `video-add`, `sub-remove`, `audio-remove`, `video-remove`, `sub-reload`, `audio-reload`, `video-reload`, `rescan-external-files`, `sub-step`, `sub-seek`.
  - *Text*: `print-text`, `expand-text`, `expand-path`, `normalize-path`, `escape-ass`.
  - *OSD & Overlays*: `show-text`, `show-progress`, `overlay-add`, `overlay-remove`, `osd-overlay`, `flush-status-line`.
  - *Input & UI*: `ignore`, `enable-section`, `disable-section`, `define-section`, `mouse`, `keybind`, `keypress`, `keydown`, `keyup`, `begin-vo-dragging`, `context-menu`.
  - *Config & Profiles*: `apply-profile`, `load-config-file`, `load-input-conf`, `write-watch-later-config`, `delete-watch-later-config`.
  - *Scripting*: `load-script`, `script-binding`, `script-message`, `script-message-to`.
  - *Subprocess*: `run`, `subprocess` (capture stdout/stderr, stdin data, env, detach).
  - *Screenshots*: `screenshot`, `screenshot-to-file`, `screenshot-raw`.
  - *Filters & Audio*: `af`, `vf`, `af-command`, `vf-command`, `ao-reload`.
  - *Cache*: `dump-cache`, `ab-loop-dump-cache`, `ab-loop-align-cache`.
  - *Clipboard*: `update-clipboard`.

### 15.3 Properties & Observation
- Nearly all CLI options are live read/write properties, supplemented by `options/<opt>`, `file-local-options/<opt>`, `option-info/<opt>`, `user-data/<key>`, `env`, and 150+ runtime state properties covering playback timing, sync, cache, tracks, chapters, editions, playlist, metadata, audio/video/VO/display parameters, hardware decoding, performance passes, OSD/terminal dimensions, input positions, clipboard, menu data, and build/library versions (`mpv-version`, `ffmpeg-version`, `libass-version`, `libplacebo-version`, `subrandr-version`, `decoder-list`, `encoder-list`, `protocol-list`).

### 15.4 Clipboard System (`--clipboard-backends`)
- **All 5 Backends** (default order: `win32,mac,wayland,x11,vo`):
  1. `win32`: `CF_UNICODETEXT` UTF-8↔UTF-16 + sequence-number monitoring.
  2. `mac`: `NSPasteboard.general` + `changeCount` monitoring.
  3. `wayland`: Dedicated thread via `ext-data-control-v1` supporting both `CLIPBOARD` and `PRIMARY_SELECTION`.
  4. `x11`: Dedicated thread via Xlib + `XFixesSelectionNotify` supporting `CLIPBOARD` and `PRIMARY` (with `--clipboard-xwayland` opt-in).
  5. `vo`: Fallback via active VO (`wayland_common` when `ext-data-control-v1` is absent).
- Supports read/write via `clipboard/text` & `clipboard/text-primary`, background monitoring (`--clipboard-monitor`), and on-demand async fetch (`update-clipboard`).

### 15.5 JSON IPC Protocol
- **Transports**:
  - Unix: `--input-ipc-server=<path>` (`AF_UNIX` socket mode `0600` or `@`-prefixed Linux abstract sockets), `--input-ipc-client=fd://<N>`, and automatic anonymous `socketpair` for `.run` scripts.
  - Windows: `--input-ipc-server=<path>` (overlapped duplex Named Pipe `\\.\pipe\...` with user-SID SDDL ACL) and `--input-ipc-client=fd://<N>|handle://<HANDLE>`.
- **Protocol**: Newline-delimited JSON with positional array OR named-argument object (`_name`, `_flags`) commands, `request_id` correlation, non-blocking `"async": true` execution, and raw `input.conf` text fallback.
- **12 IPC-Specific Commands**: `client_name`, `get_time_us`, `get_version`, `get_property`, `get_property_string`, `set_property`, `set_property_string`, `observe_property`, `observe_property_string`, `unobserve_property`, `request_log_messages`, `enable_event`, `disable_event` (plus all 89 input commands and all 19 client API event types).

---

## 16. Scripting Engines, Built-in Scripts & Bundled Utilities (`TOOLS/`)

### 16.1 All 4 Scripting Backends (`--script`, `--load-scripts`, `--script-opts`)
Supports single files and directory scripts (`<dir>/main.<ext>`), each running isolated in its own thread (or detached process for `.run`):
1. **Lua / LuaJIT (`.lua`)**: LuaJIT (preferred), Lua 5.2, or Lua 5.1; memory/CPU profiling, CWD path hardening, lossless `mpv_node` metatables (`mp.ARRAY`/`mp.MAP`), built-in `mp`, `mp.msg`, `mp.options` (with live `script-opts/<id>.conf` reload), `mp.utils` (JSON, filesystem, subprocess, `terminal_display_width`), `mp.input`, `mp.assdraw` (vector ASS drawing), `mp.fzy` (fuzzy matcher), timers, hooks, and overlays.
2. **JavaScript / MuJS (`.js`)**: ES5.1 with CommonJS `require()`, `module.exports`, HTML5 `setTimeout`/`setInterval`, `~~/init.js`, `mp.utils` file read/write/append/getenv, `--js-memory-report`, and full `mp` / `mp.msg` / `mp.options` / `mp.input` APIs.
3. **C Plugins (`.so` / `.dll`, `-Dcplugins`)**: Native shared libraries exporting `mpv_open_cplugin(mpv_handle *)` with full `client.h`/`render.h`/`stream_cb.h` access and `MPV_CPLUGIN_DYNAMIC_SYM` zero-link symbol table on Windows.
4. **Executable IPC Scripts (`.run`)**: Any compiled binary or interpreter script launched detached with `--mpv-ipc-fd=<fd>` for direct JSON IPC automation.

### 16.2 Built-in Embedded Scripts (`player/lua/`)
1. `osc.lua` — On-Screen Controller & custom title bar.
2. `console.lua` — Interactive OSD & terminal input/fuzzy-select engine.
3. `commands.lua` — Interactive mpv command REPL with tab completion and log capture.
4. `stats.lua` — 7-page performance, playback, cache, keybind, track, and sync statistics overlay.
5. `select.lua` — 21 interactive fuzzy pickers & `menu.conf` context menu populator.
6. `context_menu.lua` — Cross-platform ASS-rendered cascading context menu.
7. `positioning.lua` — Interactive pan, drag-to-pan, align-to-cursor, and cursor-centric zoom.
8. `ytdl_hook.lua` (`--ytdl`, `--ytdl-format`, `--ytdl-raw-options`) — Deep **`yt-dlp` / `youtube-dl`** integration for online video/audio sites (YouTube, Twitch, 1000+ extractors): virtual `edl://` multi-format & `!delay_open` track switching, DASH MP4 segment joining, native HLS/DASH manifests, flat playlists & index start, chapters, 22 metadata tags, thumbnails, all subtitles (including `srv3` → `subrandr` & `data://`), cookies/headers/proxies, chunked HTTP range requests, and protocol safety allowlisting.
9. `auto_profiles.lua` (`--load-auto-profiles`) — Reactive Lua `profile-cond` conditional profile engine with automatic `profile-restore` and hook synchronization.

### 16.3 Bundled Example Scripts & CLI Tools (`TOOLS/`)
- **CLI & Analysis Utilities**: `umpv` (single-instance socket launcher), `mpv_identify.sh` (shell property dumper), `idet.sh` (interlace/telecine detector), `stats-conv.py` (PyQt6/pyqtgraph trace viewer for `--dump-stats`).
- **16 Bundled Example Lua Scripts (`TOOLS/lua/`)**: `acompressor.lua` (interactive audio compressor), `ao-null-reload.lua` (WASAPI hotplug reload), `autocrop.lua` (automatic/manual `cropdetect` black-bar cropping), `autodeint.lua` (automatic deinterlace/IVTC), `autoload.lua` (auto-populate sibling directory files into playlist), `cycle-deinterlace-pullup.lua`, `gamma-auto.lua` (ambient-light auto gamma), `ontop-playback.lua`, `pause-when-minimize.lua`, `skip-logo.lua` (`vf_fingerprint`-based intro/logo skipper), `status-line.lua`, plus 6 dev/test scripts.

---

## 17. Recording, Cache Dumping, Screenshots & Transcoding/Encoding

### 17.1 Stream Dumping, Live Recording & Cache Dumping
- **Raw Stream Dump (`--stream-dump=<file>`)**: Writes raw bytes directly from the stream layer to disk without demuxing.
- **Live Remuxing Recorder (`--stream-record=<file>`)**: Remuxes live demuxed packets via `libavformat` (preserving Matroska fonts, handling discontinuities/reordering, toggleable/switchable at runtime).
- **Demuxer Cache Dumping**:
  - `dump-cache <start> <end|no> <file>`: Asynchronously remuxes already-cached ranges (or continuous live capture when `<end>` is `no`) to disk.
  - `ab-loop-dump-cache <file>` & `ab-loop-align-cache`: Dumps the current A-B loop range and snaps A/B points to keyframe boundaries.

### 17.2 Screenshots & Image Output
- **Commands**: `screenshot [subtitles|video|window|each-frame]`, `screenshot-to-file <file> [flags]`, and `screenshot-raw [flags] [bgr0|bgra|rgba|rgba64]` (in-memory capture for scripts/`libmpv`).
- **GPU & Software Paths**: Native GPU high-bit-depth (16-bit FBO) and native colorspace screenshots in `gpu` & `gpu-next`, window capture (`VOCTRL_SCREENSHOT_WIN`), plus software fallback (`--screenshot-sw`).
- **All 5 Image Formats** (also used by `--vo=image`):
  - **JPEG** (`libjpeg` with `--screenshot-jpeg-source-chroma` subsampling preservation + `mjpeg` fallback, `--screenshot-jpeg-quality`).
  - **PNG** (8/16-bit, `sBIT`, colorspace tags, `--screenshot-png-compression`, `--screenshot-png-filter`).
  - **WebP** (lossy/lossless, quality, compression).
  - **JPEG XL (`jxl`)** (high bit depth, colorspace tags, `--screenshot-jxl-distance`, `--screenshot-jxl-effort`).
  - **AVIF** (high bit depth, colorspace tags, `--screenshot-avif-encoder`, `--screenshot-avif-opts`, `--screenshot-avif-pixfmt`).
- **Templates & Options**: `--screenshot-high-bit-depth`, `--screenshot-tag-colorspace`, `--screenshot-dir`, `--screenshot-template` (supports `%n`, `%f`, `%F`, `%x`, `%X{}`, `%p`, `%P`, `%w<>`, `%t<>` strftime, `%{property}`).

### 17.3 Transcoding / Encoding Mode (`--o=<file>`)
- Full FFmpeg `libavcodec`/`libavformat` transcoding via `[encoding]` profile (`vo=lavc`, `ao=lavc`), supporting stdout piping (`--o=-`, `pipe:`).
- Options: `--of` (muxer), `--ofopts`, `--ovc`/`--oac` (encoders), `--ovcopts`/`--oacopts`, `--orawts`, `--ocopy-metadata`, `--oset-metadata`, `--oremove-metadata`.
- Capabilities: VFR & CFR (`--vf=fps=...`), **2-pass encoding** (`flags=+pass1`/`+pass2` with automatic pass log files), hardcoded subtitles/OSD, full filter/deinterlace/IVTC pipelines, audio-only transcoding, encoding from any mpv source (DVD/BD/DVB/network/EDL), live ETA/FPS/size reporting, and reference encoding profiles in `etc/encoding-profiles.conf`.

---

## 18. Configuration, Profiles, CLI & Shell Integration

- **Configuration Hierarchy & Meta-Paths**: Layered search across system `global`, `exe_dir`, macOS `osxbundle`, legacy `old_home`, and user XDG/AppData `home` (plus portable Windows `portable_config/`, `$MPV_HOME`, `--config-dir`, `--no-config`, `include=<file>` up to depth 8, and `load-config-file`). Supports `~/`, `~~/`, `~~home/`, `~~global/`, `~~osxbundle/`, `~~desktop/`, `~~exe_dir/`, `~~cache/`, `~~state/`, `~~old_home/`.
- **Per-File & Per-Directory Configs**: `--use-filedir-conf` (`dir/mpv.conf`, `file.conf`, `config-dir/basename.conf`) applied file-locally without clobbering CLI overrides.
- **Profiles Engine**:
  - Named `[profile]` sections, `profile-desc`, nested `profile=` (max depth 20), runtime `apply-profile <name> [apply|restore]`, `--profile=help`, `--show-profile`.
  - Reversible **`profile-restore`** (`default` | `copy` | `copy-equal`), reactive Lua **`profile-cond`** auto-profiles, and legacy `[protocol.<p>]` / `[extension.<e>]` auto-profiles.
  - **All 13 Built-in Profiles (`etc/builtin.conf`)**: `pseudo-gui`, `builtin-pseudo-gui`, `custom-title-bar`, `libmpv`, `encoding`, `fast`, `high-quality` (alias `gpu-hq`), `low-latency`, `sw-fast`, `osd-box`, `sub-box`, `box`.
- **CLI Option System**: `--opt=val`, `--flag`/`--no-flag`, list action suffixes (`-set`, `-append`, `-add`, `-pre`, `-clr`, `-del`, `-remove`, `-toggle`, `-help`), balanced `[...]` / `%n%` quoting, **per-file CLI scoping (`--{ ... --}`)**, `--reset-on-next-file`, Windows wildcard globbing, and inspection flags (`--list-options`, `--list-properties`, `--list-protocols`, `--input-keylist`, `--input-cmdlist`, `--version`, `--help`).
- **Shell Completions**: Bundled completions for **Bash** (`etc/mpv.bash-completion`), **Zsh** (`etc/_mpv.zsh`), **Fish** (`etc/mpv.fish`), and **PowerShell** (`etc/powershell-completion.ps1`).

---

## 19. `libmpv` Embedding C API

- **Core Client API (`include/mpv/client.h`, v2.7)**:
  - Multi-client handle architecture (`mpv_create`, `mpv_create_client`, `mpv_create_weak_client`, `mpv_initialize`, `mpv_destroy`, `mpv_terminate_destroy`, `mpv_load_config_file`).
  - Typed `mpv_node` data model (`STRING`, `OSD_STRING`, `FLAG`, `INT64`, `DOUBLE`, `NODE_ARRAY`, `NODE_MAP`, `BYTE_ARRAY`).
  - Sync & async options, properties (`mpv_observe_property`), positional/named commands (`mpv_command_node[_async]`, `mpv_abort_async_command`), event ringbuffer + wakeup callbacks (`mpv_wait_event`, `mpv_set_wakeup_callback`), log subscription (`mpv_request_log_messages`), and synchronous lifecycle hooks (`mpv_hook_add`/`mpv_hook_continue`).
  - Clean embedding defaults via built-in `[libmpv]` profile.
- **Render API (`render.h`, `render_gl.h`, `render_d3d11.h`)**:
  - **3 Graphics API Types**: **OpenGL/GLES** (`opengl`, with X11/Wayland/DRM/ANGLE/CGL/EAGL zero-copy hwdec params), **Direct3D 11** (`d3d11`, caller-owned `ID3D11Device` & `ID3D11Texture2D` RGBA8/BGRA8/RGB10A2/RGBA16F, thread-independent with zero-copy `d3d11va`), and **Software CPU** (`sw`, direct memory buffer).
  - **3 Selectable Renderers (`MPV_RENDER_PARAM_RENDERER`)**: **`gpu-next`** (default, libplacebo), **`gpu`** (classic GLSL), and **`sw`**.
  - Advanced control (`vd-lavc-dr` direct rendering, GPU screenshots, `NEXT_FRAME_INFO` presentation pacing, `BLOCK_FOR_TARGET_TIME`, `SKIP_RENDERING`, `FLIP_Y`, `DEPTH`, `ICC_PROFILE`).
  - Dedicated macOS **`cocoa-cb`** Swift layer (`--cocoa-cb-renderer`, `--cocoa-cb-10bit-context`, `--cocoa-cb-output-csp`, `--cocoa-cb-sw-renderer`).
- **Custom Stream Callbacks (`stream_cb.h`)**: `mpv_stream_cb_add_ro` registers custom read-only URI protocols with `read_fn`, `seek_fn`, `size_fn`, `close_fn`, and `cancel_fn`.

---

## 20. Platform & OS-Specific Integrations

### 20.1 Linux / Unix
- **Wayland (18 Protocol Extensions)**: `xdg-shell`, `linux-dmabuf-v1`, `presentation-time`, `viewporter`, `idle-inhibit-unstable-v1`, `xdg-decoration-unstable-v1`, `text-input-unstable-v3` (IME), `tablet-unstable-v2` (stylus/pad), `content-type-v1`, `fractional-scale-v1`, `single-pixel-buffer-v1`, `cursor-shape-v1`, `xdg-activation-v1`, `fifo-v1`, `ext-data-control-v1` (clipboard), `color-management-v1` (HDR/wide gamut/scRGB), `color-representation-v1`, and `xdg-session-management-v1` (`--wayland-session`).
- **X11 (GPL)**: `Xrandr` multi-monitor/refresh rates, `XPresent`, `XScreenSaver` & `DPMS`, `XShape`, `XKB`/`XF86keysym`, `XFixes` clipboard, ICCCM/EWMH (`_NET_WM_STATE`, `_NET_WM_MOVERESIZE`, `_NET_WM_BYPASS_COMPOSITOR`, `_NET_WORKAREA`, `_NET_WM_ICON`), `_MOTIF_WM_HINTS`, `Xdnd` v5 drag-and-drop, per-screen `_ICC_PROFILE`, `Xft.dpi`.
- **DRM / KMS / Atomic**: Headless console playback via GBM/EGL, Vulkan `VK_KHR_display`, or `vo_drm`; atomic modesetting, VRR (`--drm-vrr-enabled`), DRM HDR colorspace signalling, PRIME hardware plane overlays, and TTY VT switching.
- **Hardware & Desktop Integration**: Linux IIO sysfs **Ambient Light Sensor** (`osdep/als-linux.c` → `ambient-light`), localized `mpv.desktop` with auto-generated `X-KDE-Protocols`, AppStream `mpv.metainfo.xml`, hicolor PNG/SVG/symbolic icons, raw `termios` + xterm mouse terminal driver.

### 20.2 Windows & UWP
- **Media & Shell Integration**:
  - **Windows SMTC (`osdep/win32/smtc.cpp`)**: C++/WinRT System Media Transport Controls (works even headless/audio-only) with timeline scrub, playback rate, shuffle/repeat, metadata, embedded/external/Windows Shell artwork thumbnails, and flyout window activation.
  - **Native Win32 Context & System Menus (`video/out/win32/menu.c`)**: `HMENU` popup menus + injected `mpv` system menu.
  - **Windows 10/11 Window Chrome**: Automatic Dark Mode & high-contrast detection (`DWMWA_USE_IMMERSIVE_DARK_MODE`), Windows 11 backdrop materials (`--backdrop-type=auto|none|mica|acrylic|mica-alt`), rounded corners (`--window-corners`), magnetic Aero-compatible edge snapping (`--snap-window`), **Screen Capture Exclusion** (`--window-affinity=excludefromcapture|monitor`), Taskbar progress/state (`ITaskbarList3`), Per-Monitor V2 HiDPI, OLE `IDropTarget` (with `.lnk` resolution), `WM_TOUCH`, `GetICMProfileW` ICC, `DisplayConfig` exact rational refresh rate & HDR SDR white level.
- **System & Distribution**: Native Win32 threading (`-Dwin32-threads`), MMCSS thread priority (`--vo-mmcss-profile`), process priority classes (`--priority=realtime..idle`), `mpv.com` CRT-free console wrapper (`win32-console-wrapper.c`), manifest (UTF-8 codepage, `longPathAware`, `SegmentHeap`), built-in file/protocol/DVD-Audio AutoPlay registry installer (`--register`, `--register-rpath`, `--unregister`, `mpv-register.bat`/`unregister.bat`), and **UWP** build support (`-Duwp`).

### 20.3 macOS & iOS
- **Native Cocoa / Swift App (`osdep/mac/`, `video/out/mac/`, `TOOLS/osxbundle/`)**:
  - Standalone `mpv.app` bundle (`dylib_unhell.py` dependency relocator) registering UTIs and URL schemes.
  - Full **macOS Menu Bar** & native Open File/URL/Playlist dialogs (`NSOpenPanel`/`NSAlert`), native **`NSMenu` Context Menu** (with shortcuts & chapter timestamps), customizable **Touch Bar** (`-Dmacos-touchbar`), and **`MPRemoteCommandCenter` / `MPNowPlayingInfoCenter`** (`-Dmacos-media-player`, including QuickLook artwork thumbnails).
  - Auto-hiding **translucent `NSVisualEffectView` title bar** (18 materials, light/dark/high-contrast appearances, custom ARGB), native & non-native fullscreen, Spaces/All-Workspaces, trackpad pinch-to-zoom, `CVDisplayLink` + Mach-time presentation pacing, `AppleLMUController` **Ambient Light Sensor**, and `NSPasteboard` clipboard.
- **Graphics & iOS**: `CAMetalLayer` / MoltenVK Vulkan & OpenGL `CAOpenGLLayer` (`cocoa-cb`) with **EDR / HDR** (`CAEDRMetadata`, Display P3, BT.2020/2100, PQ/HLG/Linear), VideoToolbox OpenGL & Metal/libplacebo interop; iOS AudioUnit & OpenGL ES (`ios-gl`) VideoToolbox interop.

### 20.4 Android
- **Video**: `ANativeWindow` via JNI (`video/out/android_common.c`, `--wid` Java `Surface`, `--android-surface-size`), OpenGL ES (`egl-android`), Vulkan (`androidvk`), NDK `MediaCodec` (`mediacodec`/`mediacodec-copy`), zero-copy `AImageReader` interop (`hwdec_aimagereader`), and direct embedded `vo_mediacodec_embed`.
- **Audio**: Android NDK `AAudio` (exclusive + low-latency + S/PDIF), JNI `AudioTrack` (float + S/PDIF), and `OpenSL ES`.

---

## 21. Build System, Testing, Fuzzing & Diagnostics

- **Meson Build System (`meson.build`, `meson.options`)**:
  - Granular feature toggles for all 70+ optional backends, libraries, OS integrations, `-Dgpl=true|false`, `-Dcplayer`, `-Dlibmpv`, `-Dbuild-date`, `-Dvector` (GCC vectorization), `-Dpthread-debug`, and documentation generation (`-Dmanpage-build`, `-Dhtml-build`, `-Dpdf-build` via `docutils`).
- **Unit Test Suite (`test/`, `-Dtests=true`)**: 20+ automated test binaries covering `avio_crypto`, `chmap`, `codepoint_width`, `format`, `gl_video`, `img_format`, `json`, `language`, `linked_list`, `paths`, `repack`, `scale_sws`, `scale_zimg`, `swresample`, `timer`, and `libmpv` integration tests (`encode`, `lifetime`, `aes_ctr`, `file_loading`, `lavfi_complex`, `options`, `sdh_filter`, `track_selection`).
- **Fuzzing Harnesses (`fuzzers/`, `-Dfuzzers=true`)**: 6 libFuzzer harnesses (`fuzzer_ipc`, `fuzzer_json`, `fuzzer_load`, `fuzzer_loadfile_direct`, `fuzzer_options_parser`, `fuzzer_set_property`) with generated dictionaries (`TOOLS/gen-fuzzer-dict.py`).
- **Diagnostics & Profiling**: `MPV_LEAK_REPORT=1` talloc leak tracker, `--dump-stats=<file>` timeline trace exporter (visualized via `TOOLS/stats-conv.py`), `stats.lua` page 0/2/3/6 internal profiler, and `--gpu-debug`.
