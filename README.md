# JavaWebRadio

A modern, feature-packed internet radio player built with JavaFX. Search thousands of stations worldwide, save your favorites, and enjoy synced audio visualizations — all without any external dependencies.

![JavaWebRadio 2.1](updated-interface.png)

## What's New in v2.1

- Station rows show names, country, genres and codec; copy a stream URL from the context menu.
- One persistent player bar across Discover and Favorites, with volume, favorite toggle, retry and a collapsible visualizer.
- Filter favorites by name, country, genre or codec.
- Search cancellation prevents old responses from replacing newer results, and failed searches offer Retry.
- Playback sessions own their resources, use network timeouts and stop without waiting on the interface thread.

Favorites are saved as JSON under `${user.home}/JavaWebRadio/favorites-v2.json`. Existing `favorites.txt` entries are imported on first launch and the original file is retained.

## What's New in v2.0

Version 2.0 is a complete rewrite of the audio engine. VLC is no longer required. The app now uses pure Java audio decoding, which means users just download and run — no extra installs needed.

Other improvements include DNS-based server discovery for the Radio Browser API (automatically finds working servers), a synced FFT visualizer that feeds directly from the audio stream instead of capturing from the microphone, proper thread management, and URL-encoded search queries.

## Features

**Global Search** — Find stations worldwide using the Radio Browser API with automatic server failover. Results are sorted by popularity and show codec info.

**Favorites** — Save, organize, and quickly access your favorite stations. Stored locally as JSON with station metadata and searchable by name, country, genre or codec.

**Audio Playback** — Supports MP3, AAC, WAV, OGG Vorbis, and FLAC streams through pure Java decoders. No VLC, no GStreamer, no native installs.

**Synced Visualizer** — Real-time FFT bar visualizer that reads directly from the audio stream. Hanning window, logarithmic amplitude scaling, and frequency boosting for a balanced display.

**Volume Control** — One persistent volume slider with real-time PCM volume scaling.

**Dark Theme** — Eye-friendly dark interface for comfortable listening.

**Persistent Player** — Current station, connection status and playback controls remain visible across tabs.

## Requirements

Java 21 or newer. That's it.

## How to Run

Clone the repo and run with Maven:

```bash
git clone https://github.com/FuLong97/JavaWebRadio.git
cd JavaWebRadio
./mvnw clean compile
./mvnw javafx:run
```

On Windows use `.\mvnw` instead of `./mvnw`.

## Project Structure

```
src/main/java/org/example/
├── Main.java                  — UI, tabs, visualizer, app lifecycle
├── UniversalAudioPlayer.java  — Pure Java audio playback via Sound SPI
├── AudioProcessor.java        — FFT analysis for visualization
└── RadioBrowserAPI.java       — DNS-based server discovery, search

ios/
├── JavaWebRadio.xcodeproj     — Xcode-Projekt der iPhone-App
└── JavaWebRadio/              — SwiftUI-Quellen, Player, Favoriten
```

## Tech Stack

JavaFX 21 for the UI, Java Sound SPI with mp3spi, JOrbis (OGG), and JFlac (FLAC) for audio decoding, JTransforms for FFT, Jackson for JSON parsing, and Ikonli for icons. All dependencies are managed through Maven and bundled automatically.

## Contributing

Contributions are welcome. Some areas that could use work:

- Visualizer improvements (different modes, smoother animations)
- Station metadata display (bitrate and current track)
- Playlist/queue support
- Equalizer
- System tray integration

Open an issue or submit a pull request.

## iPhone-App (iOS)

Neben der Desktop-App liegt unter `ios/` eine native SwiftUI-App für das iPhone. Sie nutzt dieselbe Radio-Browser-API inklusive DNS-basierter Server-Suche und Failover, spielt Streams mit AVPlayer (auch im Hintergrund) und speichert Favoriten lokal auf dem Gerät. Die Desktop-App bleibt unverändert.

Voraussetzung: ein Mac mit aktuellem Xcode (iOS 17 oder neuer als Ziel) und ein iPhone mit iOS 17 oder neuer.

### Öffnen und auf dem iPhone starten

1. Repository klonen oder den Branch mit der iOS-App auschecken.
2. Im Finder `ios/JavaWebRadio.xcodeproj` doppelklicken. Xcode öffnet das Projekt.
3. iPhone per Kabel mit dem Mac verbinden und entsperren. Beim ersten Mal auf dem iPhone **Diesem Computer vertrauen** wählen.
4. Oben in Xcode als Ziel das angeschlossene iPhone wählen (nicht einen Simulator, wenn die App auf dem Gerät laufen soll).
5. Links das Projekt **JavaWebRadio** anklicken, dann das Target **JavaWebRadio**, Reiter **Signing & Capabilities**.
6. **Automatically manage signing** aktivieren und unter **Team** die eigene Apple-ID wählen.
7. **Run** (▶) drücken. Xcode installiert die App auf dem iPhone.

Falls Xcode meldet, dass das Gerät für die Entwicklung aktiviert werden muss: auf dem iPhone **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus** einschalten, das Gerät neu starten und den Modus bestätigen.

### Signieren mit einer kostenlosen Apple-ID (Personal Team)

Eine kostenlose Apple-ID reicht für den eigenen Gebrauch:

1. In Xcode **Xcode → Settings → Accounts** öffnen und die Apple-ID hinzufügen.
2. Beim Target unter **Signing & Capabilities** als Team den Eintrag mit **Personal Team** wählen.
3. Falls die Bundle-ID `com.fulong97.JavaWebRadio` schon vergeben ist, eine eigene eindeutige ID eintragen, zum Beispiel `com.deinname.JavaWebRadio`.

Beim ersten Start blockiert iOS die App oft noch. Dann auf dem iPhone **Einstellungen → Allgemein → VPN & Geräteverwaltung** öffnen, dem Entwicklerprofil der eigenen Apple-ID vertrauen und die App erneut starten.

Mit einem Personal Team gilt eine **7-Tage-Grenze**: Die App und das Provisioning-Profil laufen nach sieben Tagen ab. Danach startet die App nicht mehr, bis sie erneut aus Xcode installiert wird (iPhone anschließen, Projekt öffnen, Run). Favoriten auf dem Gerät bleiben bei einer erneuten Installation über dieselbe App in der Regel erhalten; nach dem Löschen der App sind sie weg. Ein kostenpflichtiges Apple-Developer-Programm ist für diesen persönlichen Test nicht nötig.

Hintergrundwiedergabe ist aktiv: Die Wiedergabe läuft weiter, wenn das iPhone gesperrt wird oder die App in den Hintergrund geht. Die Lautstärke lässt sich in der App und über die Gerätetasten steuern.

AVPlayer spielt die von iOS unterstützten Stream-Formate, vor allem MP3, AAC und HLS. Sender mit OGG Vorbis können auf dem iPhone fehlschlagen; in dem Fall einen anderen Stream derselben Station oder einen MP3/AAC-Sender wählen.

## License

MIT
