# AuraPlayer

A modern, dark glassmorphism media player for Windows built with C# and WinForms, featuring a vinyl turntable deck, live waveform visualizer, persistent library, and `libmpv` video support.

## Features

- **Dark Glassmorphism UI** — Custom frosted-glass title bar, translucent cards, aurora background glow, and switchable mood themes (*Dreamy*, *Calm*, *Sunset*, *Midnight*) with an adjustable window opacity slider.
- **Recent Page First** — Opens directly to your **Recent** tab (like modern Windows Media Player) showing recently played songs and videos in order.
- **Broad Video & Audio Support** — Uses `libmpv` (`libmpv-2.dll`) with hardware decoding when available, plus a Windows MCI fallback. Supports `.mp4`, `.mkv`, `.webm`, `.avi`, `.mov`, `.wmv`, `.m4v`, `.3gp`, `.flv`, `.ts`, `.m2ts`, `.mts`, `.mpg`, `.mpeg`, `.vob`, `.ogv`, `.asf`, `.divx`, and `.f4v`, alongside common audio formats (`.mp3`, `.wav`, `.ogg`, `.opus`, `.flac`, `.m4a`, `.aac`, `.wma`).
- **Persistent Library** — Automatically saves added folders, files, favorites, recent tracks, volume, and playback speed to `%LOCALAPPDATA%\AuraPlayer\state.txt`.
- **Vinyl & Waveform Visualizer** — Spinning vinyl record with animated tonearm and a reactive waveform bar visualizer.
- **Playback Controls** — Shuffle, repeat-one, variable playback speed (`0.75x`–`2.0x`), fullscreen video mode, drag-and-drop import, search, and keyboard shortcuts (`Space`, `Left`/`Right`, `Esc`).

## Build & Run

1. Download or clone this repository on Windows.
2. Double-click **`RUN_ME_TO_BUILD_EXE_v14.bat`**.
3. It compiles `AuraPlayer.exe` in the same folder using the built-in .NET Framework compiler and launches it automatically.

> **Optional:** Place `libmpv-2.dll` next to `AuraPlayer.exe` (or in `%LOCALAPPDATA%\AuraPlayer\mpv\`) for full codec and hardware-accelerated video playback.

## License

MIT License — see [LICENSE](LICENSE) for details.
