# Veyra

A deep-purple, black-glow anime library for iPhone — discover anime, track what you're watching, and play or download the direct video links you provide. Inspired by modern streaming-app layouts and Anymex's compact episode/detail style. It's built as an **unsigned IPA** that you sign with your own Apple developer account.

Created by **[@JohnThe3rd-naaep](https://github.com/JohnThe3rd-naaep)** · Updates on X: **[@naaepx](https://x.com/naaepx)**.

[![X: @naaepx](https://img.shields.io/badge/X-@naaepx-000000?logo=x&logoColor=white)](https://x.com/naaepx) [![GitHub: @JohnThe3rd-naaep](https://img.shields.io/badge/GitHub-@JohnThe3rd--naaep-181717?logo=github&logoColor=white)](https://github.com/JohnThe3rd-naaep)

> **Release:** [v0.3](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.3) — latest build (`veyra-v0.3.ipa`). The initial release is [v0.1](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.1) (`Veyra-0.1.ipa`).

### What's included

- **Anime library** — AniList for metadata, artwork, search, seasonal charts and recommendations (no key needed). Home rails, Continue Watching, genre chips, local Library with statuses and episode progress tracking.
- **Video colour shaders** — colour grading applied on top of video playback (`Sources/Services/VideoColorShader.swift`) to make anime look more vibrant: **Original, Vibrant** (default 70%), **Anime Pop, Cinema, Warm Glow, Cool Night, Soft HDR**. A colour button in the player opens a panel to switch presets and drag a strength slider live; **Settings → Video Colour Shader** has preset chips, a strength slider and a live sample preview. Streams that reject custom compositions fall back to original colours and say so.
- **Player, downloads & direct links** — built-in AVPlayer with progress saving, background downloads with pause/resume, and the **Open a Link** screen for web pages (in-app browser) and direct `.mp4` / `.mov` / `.m4v` / `.m3u8` links. Episode downloads are tagged `-E01` in the filename.
- **Detail page** — banner + poster with `BackdropImage` (blurred-poster fallback), stats, airing countdown, expandable synopsis, Library button + status dialog, **Find on Your Providers**, Episodes & Streams, More Like This. Content is pinned to the viewport width and the action buttons use explicit half-width frames so the page can never stretch wider than the screen.
- **Providers** — **Settings → Providers → Manage Providers**: add/edit/delete sites as plain JSON search-URL templates, import/export a provider pack (`providers.example.json`), and open each site's search from any detail page. Nothing is bundled by default — you add your own.
- **Extensions** — **Settings → Extensions → Manage Extensions** with **Available / Installed / Repositories** tabs: add GitHub-hosted (or any HTTPS) extension repositories, fetch & validate JSON manifests, install/update/uninstall, enable/disable, refresh, remove, duplicate + version handling, and details with declared API endpoints. Declarative only — no downloaded Swift code, scripts or binaries are executed. Hosted sample repo: `https://raw.githubusercontent.com/JohnThe3rd-naaep/veyra/main/examples/extension-repo/repository.json`.
- **Design** — near-black `#07060B` canvas with two faint violet light leaks, SF Pro typography, solid `#121118` surfaces with hairline borders, a restrained `#7C5CFF` accent, glow limited to primary actions and the brand mark, a quiet solid tab bar, and the "V" tile logo / app icon.
- **Launch screen** — "V" logo + wordmark, brief loading state, **Join our Discord server** card, credits card (*"Thank you to Kyuuuz for the design 💗"*, *"Thank you to JohnThe3rd 💗"*, *"For updates, join the Discord server."*) and **Continue to Veyra** / ✕ to dismiss. **Settings → Community** manages the Discord invite, the launch-screen toggle, a preview and the **Follow @naaepx on X** button.
- **Update prompt** — `UpdateChecker` compares the installed version with GitHub's latest release; when a newer version exists, a popup after the launch screen offers **Get the Update on GitHub** (opens the latest IPA download), **Later** and **Skip This Version**. **Settings → About → Check for Updates** runs it on demand.
- **Settings** — profile header with plain stats, Video Colour Shader, Providers, Extensions, Community, Downloads, Library, Sources & Info, About, Credits. Lazy card list, flat cards and a cached shader preview keep scrolling smooth.

How Veyra works:

- **Anime metadata, artwork, search, seasonal charts and recommendations** come from [AniList](https://anilist.co)'s public GraphQL API (no account or key needed).
- **Direct links** — your own Jellyfin/Plex/nginx server, a media file you host, etc. — can be played with the built-in player and downloaded for offline viewing.
- **Web pages** pasted into **Open a Link** open in Veyra's in-app browser.
- **Providers** are plain URL templates (JSON) that open a site's search results in the in-app browser; no extension code is loaded.

---

## Features

**Tabs:** Home · Search · Library · Downloads · Settings

- **Home** — hero banner, Continue Watching, Trending Anime, Popular in the current season, All-Time Popular, Top Rated, plus the creator footer. Pull-to-refresh, skeleton loading.
- **Search** — debounced anime search on AniList with genre chips, infinite scroll, and an **Open a Link** mode (direct links + web pages) in the same tab.
- **Detail page** — banner + poster, stats, airing countdown, expandable synopsis, studio, Library status dialog, **Find on Your Providers**, Episodes & Streams, More Like This.
- **Watch / Download sheet** — episode picker clamped to the anime's episode count, and a field for a direct `.mp4` / `.mov` / `.m4v` (play + download) or `.m3u8` (play only) link. Closing the player saves your position; finishing an episode rolls over to the next episode and finishing the final episode marks it Completed.
- **Library** — All / Watching / Planned / Completed / Paused / Dropped filters, progress bars, long-press context menu to change status or remove.
- **Downloads** — real background downloads via a `URLSession` background session: progress, pause/resume (with stale-task protection), retry, delete, clear completed, storage summary, offline playback from local files, tab-bar badge for active downloads. Episode downloads are tagged `-E02` in the filename.
- **Settings** — a profile header with plain stats (titles, downloads, providers, extensions), **Video Colour Shader** (presets, strength slider, live sample preview), **Providers manager** (add / edit / delete, JSON import & export), **Extensions manager** (repositories, available, installed), **Community** (Discord invite, launch screen, @naaepx), storage management, library actions, source info and a **Credits** card + signature at the bottom.
- **Credits** — shown at the bottom of Home and in Settings → Credits, crediting **@JohnThe3rd-naaep**, AniList and the Apple frameworks used. Updates are posted on X at **[@naaepx](https://x.com/naaepx)**.

**Design:** near-black `#07060B` canvas with two faint violet light leaks, SF Pro typography, solid dark surfaces (`#121118`) with hairline borders, a restrained `#7C5CFF` violet accent, one soft glow on primary actions, a quiet solid tab bar, and the "V" tile logo / app icon.

**Tech:** SwiftUI + Core Image GPU colour shaders on video playback (`AVVideoComposition` with `CIVibrance`, `CIColorControls`, `CITemperatureAndTint`, `CIExposureAdjust`, `CISharpenLuminance`), iOS 17.0+, no third-party dependencies. Uses AniList, `AVKit`, `SafariServices`, `UniformTypeIdentifiers`, and `URLSession`.

---

## The "Open a Link" feature

Open it from the **Open Link** pill on Home or the **Search → Open a Link** toggle.

| What you paste | What Veyra does |
| --- | --- |
| Direct `.mp4`, `.m4v`, `.mov` link | **Play Now** in the built-in player, or **Download File** to the Downloads tab. |
| Direct `.m3u8` (HLS) link | **Play Now** only — HLS is a playlist of segments, not one file, so it is not saved to Downloads. |
| Link to any website | Offers to open it in the in-app browser, or in the default browser. |

The same direct-link rules apply in the detail page's **Watch / Download** sheet, where playback updates your progress and the Continue Watching row.

---

## Extensions (repository manager)

Open **Settings → Extensions → Manage Extensions**. The sheet has three tabs:

- **Available** — every extension offered by an enabled repository. Install adds the manifest to Installed; if a newer version is offered the button becomes **Update to vX**; installed items show an Installed badge. Extensions with the same `id` in several repositories are de-duplicated (highest version wins) and the other repositories are listed under *Also offered by*.
- **Installed** — persisted list of installed extensions with an enable/disable toggle, **Uninstall**, an update button when a newer version exists, and the source repository name.
- **Repositories** — add, enable/disable, refresh (per repository and **Refresh** all), and remove repositories. The empty state offers **Add Sample Repository**.

Tapping any extension opens **Details**: icon, version, id, category, author, repository, installed/update status, description, homepage link and the declared API endpoints (method, URL template, description).

### How it works

- `ExtensionRepositoryManager` validates repository URLs (`https://` only; `http://` allowed for `localhost` / `127.0.0.1`), downloads the repository JSON and any separate manifests with `URLSession`, decodes them with `Codable`, validates every manifest, caches the result and stores repositories in `Application Support/Veyra/extensions-repositories.json`.
- `ExtensionManager` stores installed extensions (manifest copy + repository info + enabled flag) in `extensions-installed.json`, handles install / uninstall / enable / disable / update, detects duplicate ids across repositories and compares numeric versions (`1.10` > `1.9`).
- **Declarative only:** nothing is executed. Manifests are plain JSON with metadata and endpoint definitions; Veyra stores and displays them but does not run downloaded code or call the endpoint templates.

### Repository manifest (`repository.json`)

```json
{
  "name": "Veyra Sample Extensions",
  "description": "Example extension repository.",
  "author": "Veyra Samples",
  "version": 1,
  "extensions": [ /* inline ExtensionManifest objects (optional) */ ],
  "manifestURLs": [ "extensions/anilist-anime.json" ]
}
```

`manifestURLs` are resolved relative to the repository URL and fetched individually.

### Extension manifest

```json
{
  "id": "com.veyra.sample.anilist-anime",
  "name": "AniList Anime",
  "version": "1.0.0",
  "description": "Declarative provider package describing the AniList GraphQL endpoint Veyra uses for anime metadata, search and seasonal charts. No key required.",
  "author": "Veyra Samples",
  "homepage": "https://anilist.gitbook.io/anilist-apiv2-docs/",
  "category": "metadata",
  "iconSystemName": "sparkles",
  "endpoints": [
    {
      "name": "GraphQL",
      "method": "POST",
      "urlTemplate": "https://graphql.anilist.co",
      "description": "Single GraphQL endpoint for anime search, details, trending and seasonal charts."
    }
  ]
}
```

Validation rules: `id` is 3–80 characters, contains a dot and only letters/digits/dots/dashes; `name` 1–60 characters; `version` numeric (`1`, `1.2`, `1.2.3`, up to four components); `description` ≤ 800 characters; `author` ≤ 80 characters; `homepage` must be `http(s)`; `category` is one of `catalog`, `streaming`, `metadata`, `tools`, `other` (unknown values fall back to `other`); up to 20 endpoints, each `GET`/`POST`, with an `http(s)` URL template (placeholders like `{query}` are allowed, no spaces) and a description ≤ 200 characters. Repositories and manifests are size-limited and must contain at least one valid extension.

### Sample repository (hosted)

The sample repository lives in this repo under `examples/extension-repo/` and is served from GitHub:

```
https://raw.githubusercontent.com/JohnThe3rd-naaep/veyra/main/examples/extension-repo/repository.json
```

It offers one sample extension: **AniList Anime** (`extensions/anilist-anime.json`, metadata). Add it with **Add Sample Repository** or paste the URL into **Add Repository**.

### Hosting your own

1. Create a `repository.json` (and optional manifest JSON files) using the formats above.
2. Push them to a public GitHub repo / GitHub Pages / Gist or any HTTPS static host.
3. Use the raw/HTTPS URL of `repository.json` in **Add Repository**. For local testing, serve the folder with `python3 -m http.server 8000` and add `http://localhost:8000/repository.json` (plain HTTP is allowed for localhost only).

---

## Launch screen & Discord

When Veyra opens, `LaunchOverlayView` covers the app with a splash/loading screen:

- Veyra "V" logo, **VEYRA** wordmark and tagline, brief "Loading your library…" state;
- a **Join our Discord server** card with a **Join Discord Server** button;
- a credits card: *"Thank you to Kyuuuz for the design 💗"*, *"Thank you to JohnThe3rd 💗"*, *"For updates, join the Discord server."*;
- **Continue to Veyra** and a top-corner ✕ to dismiss.

**Discord invite:** the repo does not bundle a Discord server or invite. To connect one:

1. Create a Discord server and generate an invite link (`https://discord.gg/…` or `https://discord.com/invite/…`).
2. In Veyra open **Settings → Community**, paste the invite and tap **Save Invite** (stored on-device under `discordInviteURL`).
3. Toggle **Show launch screen** to control whether the overlay appears on launch; **Preview Launch Screen** shows it immediately.
4. **Follow @naaepx on X** — the same Community section links to [x.com/naaepx](https://x.com/naaepx) for update posts.

Until an invite is saved, tapping **Join Discord Server** shows a short hint pointing to Settings → Community. You can also change the default by setting `discordInviteURL` in `SettingsView` / `LaunchOverlayView` (`@AppStorage("discordInviteURL")`).

---

## Providers (search shortcuts + JSON packs)

Veyra providers are **plain URL templates** — no scripts, no executable extension code, no scraping runtime. Each provider is just:

```
name           display name, e.g. "My Site"
baseURL        e.g. https://example.com   (used to show the host)
searchTemplate e.g. https://example.com/search?q={title}
systemImage    one of a small set of SF Symbol names (optional, defaults to safari.fill)
```

`{title}` is replaced with the anime's English title (or display title), percent-encoded automatically. On every detail page **Find on Your Providers** shows a card per provider that opens the generated search URL in Veyra's in-app browser.

**Manage them in Settings → Providers → Manage Providers:**

- **Add Provider** — name, base URL, search template, icon; live preview for "Frieren" before saving.
- **Edit / Delete** — every provider is editable.
- **Export JSON** — shares a `veyra-providers.json` pack through the iOS share sheet (save to Files, AirDrop, etc.).
- **Import JSON** — pick a pack from Files. Entries are validated (http/https only, `{title}` required, unique names, max 60 providers, max 512 KB); invalid or duplicate entries are skipped and reported.

No providers are bundled — the list starts empty and you add the sites you use.

Pack format (see `examples/providers.example.json`; a bare array of provider objects is also accepted):

```json
{
  "version": 1,
  "providers": [
    {
      "name": "Example",
      "baseURL": "https://example.com",
      "searchTemplate": "https://example.com/search?q={title}",
      "systemImage": "safari.fill"
    }
  ]
}
```

Validation rules: name 1–48 characters and unique; base URL must be `http://` or `https://` (a missing scheme gets `https://` added); search template must start with `http(s)://`, contain no whitespace, contain `{title}`, and still form a valid URL once a title is inserted. Imports never carry executable content and IDs are regenerated.

---

## Project layout

```
veyra/
├─ project.yml                     # XcodeGen project definition (Info.plist, settings, scheme)
├─ Support/                        # XcodeGen writes the generated Info.plist here
├─ Sources/
│  ├─ App/
│  │  ├─ VeyraApp.swift            # @main, AppDelegate (background URLSession events), environment objects
│  │  └─ RootTabView.swift         # Tab bar, AppState, SearchMode
│  ├─ Models/
│  │  ├─ Anime.swift               # AniList Media model and display helpers
│  │  ├─ UserModels.swift          # LibraryStatus, LibraryEntry, WatchProgress, ContinueItem
│  │  ├─ ExtensionModels.swift     # ExtensionManifest, ExtensionEndpoint, ExtensionRepository, InstalledExtension, ExtensionCategory, ExtensionInstallationStatus, version comparison
│  │  └─ DownloadItem.swift        # Codable download record
│  ├─ Services/
│  │  ├─ VideoColorShader.swift    # Colour-shader presets, Core Image pipeline, AVVideoComposition builder, sample preview
│  │  ├─ AniListService.swift      # Anime GraphQL queries (trending, seasonal, popular, top rated, search, detail)
│  │  ├─ ExtensionRepositoryManager.swift # Repository URLs, manifest fetching/validation, refresh, persistence
│  │  ├─ ExtensionManager.swift    # Installed extensions: install/uninstall/enable/update, duplicates, persistence
│  │  ├─ ExtensionRuntime.swift    # Runs a declarative extension endpoint's declared HTTP request template
│  │  ├─ LibraryStore.swift        # JSON-persisted library + watch progress (episode rollover)
│  │  ├─ DownloadManager.swift     # Background URLSession download manager (singleton)
│  │  ├─ LinkInspector.swift       # Direct-media detection
│  │  ├─ ProviderStore.swift       # Providers: validation, URL building, JSON import/export
│  │  └─ UpdateChecker.swift       # GitHub latest-release check + update prompt state
│  ├─ Theme/
│  │  ├─ Theme.swift               # Palette, gradients, glow modifier, quiet UIKit appearance
│  │  └─ Components.swift          # Static background, BackdropImage, VeyraGlyph, cards/chips/buttons, states, formatting
│  ├─ Views/
│  │  ├─ HomeView.swift            # Home rails + HeroBanner + ContinueWatchingCard
│  │  ├─ SearchView.swift          # Anime search + mode picker
│  │  ├─ LinkCenterView.swift      # Open a Link feature
│  │  ├─ AnimeDetailView.swift     # Detail page for anime
│  │  ├─ StreamSheet.swift         # Episode + direct link sheet
│  │  ├─ PlayerView.swift          # AVPlayerViewController wrapper, colour-shader panel, fallback & progress reporting
│  │  ├─ DownloadsView.swift       # Downloads tab + DownloadRow
│  │  ├─ LibraryView.swift         # Library tab + LibraryRow
│  │  ├─ SettingsView.swift        # Settings (shader, providers, extensions, community, storage, about, credits)
│  │  ├─ LaunchOverlayView.swift   # Launch/loading overlay: Discord card, credits, dismiss button
│  │  ├─ UpdatePopupView.swift     # "Update available" popup for newer GitHub releases
│  │  ├─ ExtensionsView.swift      # ExtensionsSheet (Available / Installed / Repositories), AddRepositorySheet, ExtensionDetailSheet, endpoint test sheet
│  │  ├─ ProvidersView.swift       # ProvidersSheet (manage/import/export) + ProviderEditorSheet
│  │  └─ SafariView.swift          # SFSafariViewController wrapper
│  └─ Assets.xcassets/AppIcon.appiconset/  # 1024px app icon
├─ examples/
│  ├─ providers.example.json       # Sample provider pack for Import JSON
│  └─ extension-repo/              # Hosted sample extension repository (repository.json + extensions/anilist-anime.json)
├─ scripts/
│  ├─ build-unsigned-ipa.sh        # One-command macOS build
│  └─ make-icon.ps1                # Regenerates the icon (Windows PowerShell + System.Drawing)
└─ .github/workflows/build-ipa.yml # GitHub Actions: builds veyra-v<version>.ipa + publishes the v0.3 release
```

---

## Getting the unsigned IPA

This project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) so there is no fragile `.xcodeproj` checked in.

### Download from Releases

The [Releases page](https://github.com/JohnThe3rd-naaep/veyra/releases) holds:

- **v0.3 — Latest build:** [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.3) · `veyra-v0.3.ipa`
- **v0.1 — Initial release:** [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.1) · `Veyra-0.1.ipa`

Every IPA is unsigned and needs to be signed with your own Apple developer account. Download it straight from there and sign it (see below).

### Option A — GitHub Actions (no Mac needed)

1. Push to `main`/`master`, or open **Actions → Build unsigned IPA → Run workflow**.
2. When the run finishes, download the **`veyra-ipa`** artifact from the run's summary page. GitHub wraps artifacts in a zip, so unzip it to get `veyra-v<version>.ipa` (for example `veyra-v0.3.ipa`, taken from `MARKETING_VERSION` in `project.yml`).
3. Or use the release asset, which is the same IPA without the extra zip.

The workflow runs on `macos-15`, installs XcodeGen via Homebrew, builds with `CODE_SIGNING_ALLOWED=NO`, packages `Payload/Veyra.app` into `veyra-v<version>.ipa` (e.g. `MARKETING_VERSION 0.3.0` → `veyra-v0.3.ipa`), uploads it as the `veyra-ipa` artifact, uploads `xcodebuild.log` so build errors are easy to inspect, and on pushes to `main` publishes the `v0.3` GitHub release automatically.

### Option B — Build on a Mac

Requirements: macOS with Xcode 15.3 or newer, Homebrew (only to install XcodeGen if missing).

```bash
cd veyra
bash scripts/build-unsigned-ipa.sh
```

The script installs XcodeGen if needed, runs `xcodegen generate`, builds a Release device binary with code signing disabled, and writes `veyra-v<version>.ipa` (for example `veyra-v0.3.ipa`) in the project root. `xcodebuild` logs are saved to `xcodebuild.log`.

If you prefer Xcode's UI, run `xcodegen generate && open Veyra.xcodeproj`. To install straight from Xcode instead of producing an IPA, pick your team under **Signing & Capabilities** and run on your device.

---

## Signing with your Apple developer account

The IPA is intentionally unsigned — it contains no certificates or provisioning profiles. Use whichever tool you normally use:

- **Sideloadly** (Windows/Mac): connect your iPhone, drag `veyra-v<version>.ipa` in, sign in with your Apple ID, start. Free Apple IDs work but the app expires after 7 days; a paid developer account gives a 1-year profile.
- **AltStore / SideStore**: add the IPA to AltStore and sign with your Apple ID.
- **ESign / Feather / Scarlet**: import the IPA and sign with your certificate + provisioning profile, then install over the air.
- **Xcode / Apple Configurator**: re-sign with your team, or just run the project from Xcode.

**Change the bundle ID before signing** if your account already has a conflicting app or you want your own identifier: edit `PRODUCT_BUNDLE_IDENTIFIER` (and optionally `bundleIdPrefix`) in `project.yml`, then rebuild. The default is `com.example.veyra`.

On iOS 16+ you may need to enable **Developer Mode** (Settings → Privacy & Security → Developer Mode) when using a free Apple ID; Sideloadly/AltStore guide you through it. The app targets **iOS 17.0 or newer**.

---

## Using Veyra

1. **Home** loads anime rails from AniList. Pull to refresh.
2. Tap any poster for details. Use the **Library** menu to mark it Watching, Planned, Completed, Paused, or Dropped.
3. To watch something, tap **Watch / Stream** (or **Choose Episode & Link**), pick the episode, and paste the direct video URL. **Play Now** opens the built-in player; closing the player saves your progress and the title appears in **Continue Watching**.
   - Progress is tracked per episode. Finishing an episode rolls to the next one, and marks the entry Completed after the final episode.
4. To save for later, use **Download Episode N** / **Download File**. Track it in the **Downloads** tab; when complete, tap **Play** to watch from local storage.
5. To open a website, tap **Open Link** on Home or use the Search toggle, paste the URL, and choose **Open in Veyra Browser**.
6. **Find on Your Providers** opens the search page of any saved provider for that title in the in-app browser.
7. **Settings → Providers → Manage Providers** lets you add your own sites and import/export a `providers.json` pack. **Settings → Credits** is at the bottom.

---

## Customising

- **Colors / glow:** `Sources/Theme/Theme.swift` (`Color.v*` and `VGradient`).
- **Video colour shaders:** edit or add presets in `Sources/Services/VideoColorShader.swift` (`VideoColorShader.presets`: saturation, vibrance, contrast, brightness, warmth, exposure, sharpness). The selected preset and strength are stored under `videoShaderID` / `videoShaderStrength`.
- **Theme / components:** colours and gradients in `Sources/Theme/Theme.swift`; cards, chips, buttons, logo mark and `BackdropImage` in `Sources/Theme/Components.swift`.
- **App name / bundle ID / version:** `project.yml` (`CFBundleDisplayName`, `PRODUCT_BUNDLE_IDENTIFIER`, `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`), plus the name in `scripts/build-unsigned-ipa.sh` and `.github/workflows/build-ipa.yml` if you rename the target.
- **App icon:** `powershell -ExecutionPolicy Bypass -File scripts/make-icon.ps1` (Windows), or replace `Sources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` with your own 1024×1024 PNG.
- **Direct-link detection:** edit the extension lists in `Sources/Services/LinkInspector.swift`.
- **Providers:** the list starts empty and is stored on-device; users add, edit, import, and export providers inside the app via `ProviderStore`.
- **More rails:** add methods in `AniListService` and call them from `HomeViewModel`.

---

## Good to know / limitations

- **AniList API:** public and key-free, but rate-limited. If you see "AniList is rate limiting requests", wait a few seconds and retry.
- **HLS downloads:** `.m3u8` links stream in the player but are not downloadable as a single file. Use direct `.mp4` / `.m4v` / `.mov` URLs for offline downloads.
- **Download resume across app restarts:** pause/resume works while Veyra is running (resume data is kept in memory). If iOS terminates the app mid-download, unfinished downloads come back as **Paused** and resuming restarts that file from zero. Completed files are always kept.
- **Direct link reachability:** your server must be reachable from the iPhone. App Transport Security is configured to allow plain HTTP for self-hosted links.
- **Background limits:** iOS decides when background URLSession work runs; large downloads continue while the app is suspended, and the Downloads tab shows live progress when you return.
- **Browser view** — Safari view controller is only a browser; playback and downloads only ever use the URL you paste directly.

---

## Troubleshooting

- **Workflow fails at `xcodegen generate`:** make sure the repository root is the folder containing `project.yml` (not its parent). The uploaded artifact is a zip - unzip it to find `veyra-v<version>.ipa`.
- **Build fails in Xcode with signing errors:** the project is meant to build unsigned with `CODE_SIGNING_ALLOWED=NO`; if you build from Xcode, select your own team or keep signing disabled for the IPA build.
- **"Untrusted Developer" on iPhone:** after installing, trust the developer certificate in Settings → General → VPN & Device Management.
- **Player shows a black screen for a direct link:** the URL probably isn't a raw media file. It must return video bytes directly (e.g. `https://host/path/episode.mp4`), not an HTML page. HLS playlists must end in `.m3u8`.

---

## Credits

- **Created by [@JohnThe3rd-naaep](https://github.com/JohnThe3rd-naaep)** — code, logo, providers and everything in between.
- **Design:** Thank you to **Kyuuuz** for the design 💗
- **Thank you to JohnThe3rd 💗**
- **Anime metadata & artwork:** [AniList](https://anilist.co) — thank you for the public GraphQL API.
- **Built with:** SwiftUI, AVKit, SafariServices, UniformTypeIdentifiers and URLSession (Apple).
- **Icons:** SF Symbols (Apple).
- **Updates on X:** [@naaepx](https://x.com/naaepx)

The same credits are shown inside the app at the bottom of Home and in Settings → Credits.


### External catalogue compatibility

Veyra recognises these Mangayomi catalogues:

- Anime: `https://m2k3a.github.io/mangayomi-extensions/anime_index.json`
- Manga + anime: `https://m2k3a.github.io/mangayomi-extensions/index.json`

Use **Extensions → Repositories** and choose the matching **Add Mangayomi … Catalogue** shortcut, or paste either URL manually. Both are saved as catalogue-only repositories. Their entries target the Mangayomi extension runtime, which Veyra does not implement; they are therefore not shown as installable Veyra extensions and their downloaded scripts are never executed. This is catalogue recognition, not runtime compatibility.

## Stremio add-on manifest recognition

Veyra can recognise a Stremio add-on `manifest.json` URL when it is pasted into **Extensions → Repositories → Add Repository**. It reads the add-on name, version, declared content types and catalogue/metadata resource names so the manifest can be identified.

This is manifest recognition only. Stremio add-ons use a different API protocol from Veyra's declarative extension packages. This compatibility layer does not execute add-on code and does not enable stream resources or retrieve media streams. Add-ons are therefore saved as catalogue-only entries, not installable Veyra extensions.
