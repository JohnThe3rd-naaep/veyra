# Veyra

A deep-purple, black-glow streaming library for iPhone — **anime, movies and TV series** in one place, inspired by the Netflix layout and Anymex's compact episode/detail style. It's built as an **unsigned IPA** that you sign with your own Apple developer account.

Created by **[@JohnThe3rd-naaep](https://github.com/JohnThe3rd-naaep)**.

> **Releases:** [v0.11](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.11) (latest — detail page layout fix) · [v0.10](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.10) (video colour shaders + design refresh) · [v0.9](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.9) (extension repository manager) · [v0.8](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.8) (copy & docs cleanup) · [v0.7](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.7) (free public-domain & Creative Commons film catalog from the Internet Archive) · [v0.6](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.6) (launch screen with Discord panel + credits) · [v0.5](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.5) (glass interface, aurora shader, new logo, Settings redesign, series detail fixes) · [v0.1](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.1) (initial release). Every release includes `Veyra-<version>.ipa` named after its release number (for example `Veyra-0.11.ipa`).

### What's new in 0.11

- **Detail page layout fix** — opening a title could lay the detail screen out on a wider-than-screen canvas: the title and section headers were clipped off the left edge, the synopsis ran past both edges, and the **Watch / Stream** + **Library** buttons were pushed half off-screen with their labels landing out of view.
  - `AnimeDetailView` now wraps its scroll content in a `GeometryReader` and pins the content column to the exact viewport width (`.frame(width: contentWidth, alignment: .leading)`), so no child can stretch the page wider than the screen.
  - The **Watch / Stream** and **Library** buttons and the Internet Archive **Play Free** / **Download** row now get explicit half-width frames computed from the available width, instead of relying on flexible intrinsic sizing — both buttons always fit on one row and stay tappable.
- Version bumped to `0.11.0`.

### What's new in 0.10

- **Video colour shaders** — shaders now grade the video itself, applied on top of playback to make anime and movies look more vibrant (`Sources/Services/VideoColorShader.swift`):
  - Seven presets: **Original**, **Vibrant** (default at 70%), **Anime Pop**, **Cinema**, **Warm Glow**, **Cool Night**, **Soft HDR**.
  - GPU colour pipeline: `CIVibrance`, `CIColorControls`, `CITemperatureAndTint`, `CIExposureAdjust`, `CISharpenLuminance`, applied per frame through `AVVideoComposition(asset:applyingCIFiltersWithHandler:)`.
  - **In-player panel**: new colour button in the player opens a panel to switch presets and drag a strength slider (0–100%) live, keeping the playback position. If a stream rejects custom compositions (some HLS playlists), the player retries unfiltered and says so.
  - **Settings → Video Colour Shader**: preset chips, strength slider and a live sample-scene preview of the selected look. Choice persists (`videoShaderID`, `videoShaderStrength`) and applies to every stream, local download and Archive film.
- **Design refresh** (less "generated", more designed):
  - Calmer near-black `#07060B` canvas with two faint violet light leaks; the animated aurora background shader (`Aurora.metal`) and its toggle are gone.
  - SF Pro typography everywhere (the rounded font is removed), restrained `#7C5CFF` violet accent, solid dark surfaces with hairline borders, glow limited to the primary action and brand mark.
  - Cleaner Home hero (editorial meta row, white primary button), restyled poster cards, chips, buttons, tab bar, Settings (profile header with plain stat row, simpler section headers, new Video Colour Shader card), launch overlay and Extensions rows.
- Version bumped to `0.10.0`.

### What's new in 0.9

- **Extension repository manager** — new **Settings → Extensions → Manage Extensions** screen with three tabs:
  - **Available** — extensions offered by all enabled repositories, de-duplicated across repositories (highest version wins, other repositories listed as duplicates), with Install / Update / Installed state and a Details sheet.
  - **Installed** — enable/disable toggle, Uninstall, update badges and one-tap update when a newer version exists; install info persists across launches.
  - **Repositories** — add a repository URL, enable/disable, refresh one repository or all of them, and remove repositories (with confirmation).
- **Add Repository sheet** — validates https URLs (`http://` only for localhost), downloads the JSON manifest with `URLSession`, validates every extension manifest (ids, numeric versions, safe endpoints), shows loading and error states, and has a one-tap **Use the Veyra sample repository** shortcut.
- **Extension details** — icon, name, version, id, category, author, repository, installed/update status, description, homepage button, and the manifest's **Declared API Endpoints** (method, URL template, description).
- **Declarative only** — extensions are JSON manifests stored as data: no Swift code, scripts or binaries are downloaded or executed, and endpoint definitions are displayed as metadata (Veyra does not call them automatically).
- **Hosted sample repository** — `examples/extension-repo/` contains `repository.json` plus separate manifests (`extensions/tmdb-metadata.json`, `extensions/anilist-anime.json`); the hosted copy lives at `https://raw.githubusercontent.com/JohnThe3rd-naaep/veyra/main/examples/extension-repo/repository.json` and lists three sample extensions. The repo is added with the **Add Sample Repository** button on the empty Extensions screen.
- New models/managers in `Sources/Models/ExtensionModels.swift`, `Sources/Services/ExtensionRepositoryManager.swift`, `Sources/Services/ExtensionManager.swift`, UI in `Sources/Views/ExtensionsView.swift`. Version bumped to `0.9.0`.

### What's new in 0.8

- **Copy & docs cleanup** — removed the licence/disclaimer wording throughout the app and this README. Feature names are now simply **Providers**, **Sources & Info** and **Supported Sites**; the Open a Link, stream sheet and footer copy are shorter and neutral. Code identifiers follow suit (`StreamingService`, `StreamingProvider`, `LinkInspector.services`).
- Behavior and sources are unchanged: AniList, TMDB, the Internet Archive free catalog, streaming-site recognition, direct links and JSON providers.
- Version bumped to `0.8.0`.

### What's new in 0.7

- **Free catalog (Internet Archive)** — `Sources/Services/ArchiveService.swift` uses the key-free Internet Archive APIs:
  - `advancedsearch.php` for feature films filtered to `licenseurl:*publicdomain*` or `licenseurl:*creativecommons*`, sorted by downloads.
  - `metadata/{identifier}` for full item details and its list of playable video files (`.mp4` / `.m4v` / `.mov`, h.264 derivatives first).
- **Home** — new rail **Free Public Domain Films** ("Free streams & downloads from the Internet Archive") that loads without any API key.
- **Search** — new **Free** filter chip, and the **All** filter now mixes free films alongside AniList anime and TMDB titles (three-way interleave). Example searches: *His Girl Friday*, *Carnival of Souls*, *Reefer Madness*.
- **Detail page** — archive items get a **Free Streams & Downloads** section: each playable file shows quality, duration and size with **Play Free** (built-in player, progress tracked as a movie) and **Download** (background download manager, tagged as a movie). A license badge shows Public Domain / CC0 / Creative Commons; Where to Watch links to the archive.org item page and license.
- **Free** results are strictly limited to items whose Archive metadata carries a public-domain or Creative Commons license URL, and only direct files hosted by archive.org are played/downloaded.
- Version bumped to `0.7.0`.

### What's new in 0.6

- **Launch screen overlay** (`Sources/Views/LaunchOverlayView.swift`) — appears over the app when it opens: pulsing glass "V" logo, "VEYRA · ANIME · MOVIES · SERIES", a short loading state, then a frosted **Join our Discord server** card, a credits card and a dismiss button ("Continue to Veyra", plus an ✕ in the top corner).
- **Credits on the launch screen** — *"Thank you to Kyuuuz for the design 💗"*, *"Thank you to JohnThe3rd 💗"*, and *"For updates, join the Discord server."*
- **Settings → Community** — paste and save your Discord invite link (`https://discord.gg/…` or `discord.com/invite/…`, stored on-device in `discordInviteURL`), open it for testing, toggle **Show launch screen** on/off, and **Preview Launch Screen**. The Join button opens the saved invite in Veyra's in-app browser; until an invite is saved it shows a short hint pointing to Settings → Community. No invite is bundled in the repo.
- Credits updated in Settings (Design: Kyuuuz 💗) and version bumped to `0.6.0`.

### What's new in 0.5

- **Glass interface** — cards, chips, buttons, icon buttons, score badges, the detail action row and the tab bar now use blurred ultra-thin materials with gradient specular borders and soft violet glow.
- **Animated aurora Metal shader** — the app background is rendered by `Sources/Theme/Aurora.metal` (`[[stitchable]] veyraAurora`): three drifting violet glow blobs with shimmering ribbons, animated through SwiftUI's `TimelineView` + `.colorEffect`. Pauses automatically with Reduce Motion and can be switched off in Settings → Appearance → *Animated aurora shader*.
- **New logo & app icon** — a glassy violet tile with a glowing gradient "V" mark (`VeyraGlyph` in-app, regenerated 1024px icon via `scripts/make-icon.ps1`), plus a new "VEYRA · STREAM LIBRARY" wordmark.
- **Redesigned Settings tab** — glass hero card with the new glyph and live stat tiles (titles, downloads, providers, TMDB on/off), section cards with icon chips, the new Appearance toggle, and a Credits card + signature at the bottom crediting **@JohnThe3rd-naaep**.
- **Series detail fixes** — the Library `Menu` that could stretch the action row past the screen edge and swallow taps was replaced by a normal glass button that opens a status dialog; detail content is width-constrained; backdrops use a new `BackdropImage` (real banner when present, blurred poster fallback otherwise) so banners are no longer stretched.
- Versioning reset: the previous release is now **v0.1**; this release is **v0.5** (`MARKETING_VERSION 0.5.0`).

How Veyra works:

- **Anime metadata, artwork, search, seasonal charts, official links and recommendations** come from [AniList](https://anilist.co)'s public GraphQL API (no account or key needed).
- **Movies & TV series metadata, artwork, search, trending rails, seasons and recommendations** come from [TMDB](https://www.themoviedb.org). Movies and series require **your own free TMDB API key** (or Read Access Token), pasted in Settings → Movies & Series and stored only on your device.
- **Free catalog:** public-domain and Creative Commons films from the [Internet Archive](https://archive.org) (no key needed) — streamed and downloaded directly from archive.org inside Veyra.
- **Streaming sites** (Crunchyroll, Netflix, HIDIVE, Prime Video, Disney+, Hulu, Max, Tubi, Pluto TV, RetroCrush, YouTube, Bilibili, iQIYI, Anime Onegai, ADN) are recognised when you paste a link and opened in an in-app browser, where you watch with your own account. Add your own streaming sites as **Providers**.
- **Direct links** — your own Jellyfin/Plex/nginx server, a public-domain or Creative Commons file, etc. — can be played with the built-in player and downloaded for offline viewing.
- **Providers** are plain URL templates (JSON) that open a site's search results in the in-app browser; no extension code is loaded.

---

## Features

**Tabs:** Home · Search · Library · Downloads · Settings

- **Home** — hero banner, Continue Watching, Trending Anime, Free Public Domain Films (Internet Archive), Popular Movies, Popular Series, seasonal anime, Top Rated Movies, All-Time Popular Anime, Top Rated Series, Top Rated Anime. Pull-to-refresh, skeleton loading. If no TMDB key is set, a card explains how to unlock movies & series.
- **Search** — debounced search with type filters **All / Anime / Movies / Series / Free**, genre chips for anime, infinite scroll, and an **Open a Link** mode (streaming sites + direct links) in the same tab. In the **All** view, anime comes from AniList, movies/series from TMDB and free films from the Internet Archive, interleaved; TMDB anime entries (Japanese + Animation) are skipped there so titles aren't duplicated.
- **Detail page** — works for anime, movies and series: banner + poster, stats, airing countdown (anime), runtime (movies), expandable synopsis, Library status menu, Where to Watch (official links from AniList / TMDB), **Find on Your Providers**, Streams & Downloads, official anime episode links, More Like This.
- **Watch / Download sheet** —
  - Anime: episode picker.
  - Series: **season picker + episode picker**, clamped to each season's episode count.
  - Movies: no episode picker, labelled as a movie.
  - Paste a direct `.mp4` / `.mov` / `.m4v` (play + download) or `.m3u8` (play only) link. Closing the player saves your position; finishing an episode rolls over to the next episode (or next season) and finishing a series/movie marks it Completed.
- **Library** — All / Watching / Planned / Completed / Paused / Dropped filters, progress bars, long-press context menu to change status or remove.
- **Downloads** — real background downloads via a `URLSession` background session: progress, pause/resume (with stale-task protection), retry, delete, clear completed, storage summary, offline playback from local files, tab-bar badge for active downloads. Episode downloads are tagged `S01E02`, movie downloads are labelled as movies.
- **Settings** — a profile header with plain stats (titles, downloads, providers, TMDB status), **Video Colour Shader** (presets, strength slider, live sample preview), **Movies & Series (TMDB key)**, **Providers manager** (add / edit / delete, JSON import & export, restore defaults), **Extensions manager** (repositories, available, installed), **Community** (Discord invite + launch screen), storage management, library actions, supported sites sheet, source info, version details, and a **Credits** card + signature at the bottom.
- **Credits** — shown at the bottom of Home and in Settings → Credits, crediting **@JohnThe3rd-naaep**, AniList, TMDB and the Apple frameworks used.

**Design:** near-black `#07060B` canvas with two faint violet light leaks, SF Pro typography, solid dark surfaces (`#121118`) with hairline borders, a restrained `#7C5CFF` violet accent, one soft glow on primary actions, a quiet solid tab bar, and the "V" tile logo / app icon.

**Tech:** SwiftUI + Core Image GPU colour shaders on video playback (`AVVideoComposition` with `CIVibrance`, `CIColorControls`, `CITemperatureAndTint`, `CIExposureAdjust`, `CISharpenLuminance`), iOS 17.0+, no third-party dependencies. Uses only AniList, TMDB, the Internet Archive, `AVKit`, `SafariServices`, `UniformTypeIdentifiers`, and `URLSession`.

---

## Movies & series: adding your free TMDB key

Anime works immediately. For movies and TV series Veyra uses TMDB, which requires a free API key that belongs to you:

1. Create a free account at [themoviedb.org](https://www.themoviedb.org/signup).
2. Open **Settings → API** at [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api) and request an API key (choose the personal/hobby use option; the form is short).
3. Copy either the **API Key (v3 auth)** or the **API Read Access Token (v4 auth)**.
4. In Veyra open **Settings → Movies & Series**, paste it, and tap **Save Key**.
5. Home, Search, and the **Open a Link** recogniser pick it up immediately. **Remove Key** deletes it at any time.

Notes:
- The key is stored in this app's local preferences on your device and is sent only to `api.themoviedb.org`.
- v3 keys are sent as the `api_key` query parameter; v4 tokens (they start with `eyJ`) are sent as a `Bearer` Authorization header.
- If TMDB rejects the key you'll see a clear "TMDB rejected the API key" message with a shortcut to Settings; anime continues to work either way.
- TMDB attribution: *This product uses the TMDB API but is not endorsed or certified by TMDB.*

---

## The "Open a Link" feature (streaming sites & links)

Open it from the **Open Link** pill on Home or the **Search → Open a Link** toggle.

| What you paste | What Veyra does |
| --- | --- |
| Link to a supported streaming service (e.g. `https://www.crunchyroll.com/...`) | Shows the service badge and opens the page in an in-app `SFSafariViewController` browser. No login is handled by Veyra, no streams are extracted. |
| Link to one of your saved **Providers'** domains | Shows the provider's name with a "Saved provider" badge and the same browser options. |
| Link to any other website | Offers to open it in the same in-app browser. Explains that Veyra doesn't pull streams out of arbitrary pages. |
| Direct `.mp4`, `.m4v`, `.mov` link | **Play Now** in the built-in player, or **Download File** to the Downloads tab. |
| Direct `.m3u8` (HLS) link | **Play Now** only — HLS is a playlist of segments, not one file, so it is not saved to Downloads. |

The same direct-link rules apply in the detail page's **Watch / Download** sheet (anime episodes, series seasons/episodes, or movies), where playback updates your progress and Continue Watching row.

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
  "manifestURLs": [ "extensions/tmdb-metadata.json" ]
}
```

`manifestURLs` are resolved relative to the repository URL and fetched individually.

### Extension manifest

```json
{
  "id": "com.veyra.sample.tmdb-metadata",
  "name": "TMDB Metadata",
  "version": "1.2.0",
  "description": "Declarative provider package describing TMDB v3 endpoints.",
  "author": "Veyra Samples",
  "homepage": "https://developer.themoviedb.org/docs",
  "category": "metadata",
  "iconSystemName": "film.fill",
  "endpoints": [
    {
      "name": "Search movies",
      "method": "GET",
      "urlTemplate": "https://api.themoviedb.org/3/search/movie?query={query}&api_key={apiKey}",
      "description": "Search movies by title."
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

It offers three sample extensions: **Public Domain Films** (inline, catalog), **TMDB Metadata** (`extensions/tmdb-metadata.json`, metadata), and **AniList Anime** (`extensions/anilist-anime.json`, metadata). Add it with **Add Sample Repository** or paste the URL into **Add Repository**.

### Hosting your own

1. Create a `repository.json` (and optional manifest JSON files) using the formats above.
2. Push them to a public GitHub repo / GitHub Pages / Gist or any HTTPS static host.
3. Use the raw/HTTPS URL of `repository.json` in **Add Repository**. For local testing, serve the folder with `python3 -m http.server 8000` and add `http://localhost:8000/repository.json` (plain HTTP is allowed for localhost only).

---

## Free catalog (Internet Archive)

No API key is needed. `ArchiveService` queries two public Internet Archive endpoints:

- **Search** (`https://archive.org/advancedsearch.php`): `collection:feature_films AND mediatype:movies AND (licenseurl:*publicdomain* OR licenseurl:*creativecommons*)`, sorted by downloads. The **Free** search filter adds your text term to `mediatype:movies AND (licenseurl:*publicdomain* OR licenseurl:*creativecommons*)` (Lucene characters are stripped from the input).
- **Detail** (`https://archive.org/metadata/{identifier}`): resolves the title's metadata (title, description, year, creator, subjects, license URL) and its playable files — direct `.mp4` / `.m4v` / `.mov` files hosted on archive.org, with h.264 derivatives first.

What you get in the app:

- **Home → Free Public Domain Films** rail (loads automatically; hides silently if the Archive is unreachable).
- **Search → Free** filter (empty query shows the most-downloaded free films; typing searches titles/descriptions).
- **Detail page → Free Streams & Downloads**: per-file quality / duration / size, **Play Free** (built-in player, tracked as a movie in Library/Continue Watching) and **Download** (background downloads, tagged as a movie), plus a license badge (Public Domain / CC0 / Creative Commons) and archive.org / license links under Where to Watch.
- Poster images come from `https://archive.org/services/img/{identifier}`; items without a thumbnail show the standard gradient placeholder and a blurred-poster backdrop.

Only items carrying a public-domain or Creative Commons `licenseurl` are shown, and playback/downloads only ever use the direct archive.org file URLs listed for that item. Titles/quality depend on what the Archive holds — try *His Girl Friday*, *Carnival of Souls*, *Reefer Madness* or *House on Haunted Hill*.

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

Until an invite is saved, tapping **Join Discord Server** shows a short hint pointing to Settings → Community. You can also change the default by setting `discordInviteURL` in `SettingsView` / `LaunchOverlayView` (`@AppStorage("discordInviteURL")`).

---

## Providers (search shortcuts + JSON packs)

Veyra providers are **plain URL templates** — no scripts, no executable extension code, no scraping runtime. Each provider is just:

```
name           display name, e.g. "Crunchyroll"
baseURL        e.g. https://www.crunchyroll.com   (used to show the host and recognise pasted links)
searchTemplate e.g. https://www.crunchyroll.com/search?q={title}
systemImage    one of a small set of SF Symbol names (optional, defaults to safari.fill)
```

`{title}` is replaced with the title (English title for anime, localized title for TMDB titles), percent-encoded automatically. On every detail page — anime, movie or series — **Find on Your Providers** shows a card per provider that opens the generated search URL in Veyra's in-app browser.

**Manage them in Settings → Providers → Manage Providers:**

- **Add Provider** — name, base URL, search template, icon; live preview for "Frieren" before saving.
- **Edit / Delete** — every provider is editable, including the defaults.
- **Restore Default Providers** — re-adds any missing defaults.
- **Export JSON** — shares a `veyra-providers.json` pack through the iOS share sheet (save to Files, AirDrop, etc.).
- **Import JSON** — pick a pack from Files. Entries are validated (http/https only, `{title}` required, unique names, max 60 providers, max 512 KB); invalid or duplicate entries are skipped and reported.

Default providers (seeded on first launch, search URL formats checked against the live sites): Crunchyroll, Netflix, HIDIVE, Prime Video, Tubi, YouTube, Bilibili, iQIYI, RetroCrush.

Pack format (see `examples/providers.example.json`; a bare array of provider objects is also accepted):

```json
{
  "version": 1,
  "providers": [
    {
      "name": "Crunchyroll",
      "baseURL": "https://www.crunchyroll.com",
      "searchTemplate": "https://www.crunchyroll.com/search?q={title}",
      "systemImage": "play.rectangle.fill"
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
│  │  ├─ Anime.swift               # Unified Media model (AniList + TMDB + Internet Archive fields) and display helpers
│  │  ├─ UserModels.swift          # LibraryStatus, LibraryEntry, WatchProgress (season/episode/movie), ContinueItem
│  │  ├─ ExtensionModels.swift     # ExtensionManifest, ExtensionEndpoint, ExtensionRepository, InstalledExtension, ExtensionCategory, ExtensionInstallationStatus, version comparison
│  │  └─ DownloadItem.swift        # Codable download record (season + movie flags)
│  ├─ Services/
│  │  ├─ VideoColorShader.swift    # Colour-shader presets, Core Image pipeline, AVVideoComposition builder, sample preview
│  │  ├─ AniListService.swift      # Anime GraphQL queries (trending, seasonal, popular, top rated, search, detail)
│  │  ├─ TMDBService.swift         # Movies & series (v3 key or v4 token): trending, popular, top rated, search, detail
│  │  ├─ ArchiveService.swift      # Free catalog: Internet Archive public-domain/CC search, metadata & playable files
│  │  ├─ ExtensionRepositoryManager.swift # Repository URLs, manifest fetching/validation, refresh, persistence
│  │  ├─ ExtensionManager.swift    # Installed extensions: install/uninstall/enable/update, duplicates, persistence
│  │  ├─ LibraryStore.swift        # JSON-persisted library + watch progress (season-aware rollover, movie tracking)
│  │  ├─ DownloadManager.swift     # Background URLSession download manager (singleton)
│  │  ├─ LinkInspector.swift       # Streaming service registry + direct-media detection
│  │  └─ ProviderStore.swift       # Providers: validation, URL building, JSON import/export, defaults
│  ├─ Theme/
│  │  ├─ Theme.swift               # Palette, gradients, glow modifier, quiet UIKit appearance
│  │  └─ Components.swift          # Static background, BackdropImage, VeyraGlyph, cards/chips/buttons, states, formatting
│  ├─ Views/
│  │  ├─ HomeView.swift            # Home rails (anime + movies + series) + HeroBanner + ContinueWatchingCard
│  │  ├─ SearchView.swift          # Catalog search (All/Anime/Movies/Series) + mode picker
│  │  ├─ LinkCenterView.swift      # Open a Link feature
│  │  ├─ AnimeDetailView.swift     # Detail page for anime, movies and series
│  │  ├─ StreamSheet.swift         # Season/episode (or movie) + direct link sheet
│  │  ├─ PlayerView.swift          # AVPlayerViewController wrapper, colour-shader panel, fallback & progress reporting
│  │  ├─ DownloadsView.swift       # Downloads tab + DownloadRow
│  │  ├─ LibraryView.swift         # Library tab + LibraryRow
│  │  ├─ SettingsView.swift        # Settings (appearance, TMDB key, providers, community, credits, …) + SupportedSitesSheet
│  │  ├─ LaunchOverlayView.swift   # Launch/loading overlay: Discord card, credits, dismiss button
│  │  ├─ ExtensionsView.swift      # ExtensionsSheet (Available / Installed / Repositories), AddRepositorySheet, ExtensionDetailSheet
│  │  ├─ ProvidersView.swift       # ProvidersSheet (manage/import/export) + ProviderEditorSheet
│  │  └─ SafariView.swift          # SFSafariViewController wrapper
│  └─ Assets.xcassets/AppIcon.appiconset/  # 1024px app icon
├─ examples/
│  ├─ providers.example.json       # Sample provider pack for Import JSON
│  └─ extension-repo/              # Hosted sample extension repository (repository.json + extensions/*.json)
├─ scripts/
│  ├─ build-unsigned-ipa.sh        # One-command macOS build
│  └─ make-icon.ps1                # Regenerates the icon (Windows PowerShell + System.Drawing)
└─ .github/workflows/build-ipa.yml # GitHub Actions: builds + uploads Veyra-<version>.ipa
```

---

## Getting the unsigned IPA

This project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) so there is no fragile `.xcodeproj` checked in.

### Download from Releases

Every tagged version is attached to the [Releases page](https://github.com/JohnThe3rd-naaep/veyra/releases) as **`Veyra-<version>.ipa`** — the file name matches the release number (`Veyra-0.11.ipa`, `Veyra-0.10.ipa`, `Veyra-0.9.ipa`, `Veyra-0.8.ipa`, `Veyra-0.7.ipa`, `Veyra-0.6.ipa`, `Veyra-0.5.ipa`, `Veyra-0.1.ipa`). Every IPA is unsigned and needs to be signed with your own Apple developer account:

- **v0.11 (latest):** detail page layout fix — content pinned to screen width, explicit half-width action buttons — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.11)
- **v0.10:** video colour shaders (in-player panel + Settings preview) and a calmer design refresh — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.10)
- **v0.9:** extension repository manager (declarative JSON manifests) — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.9)
- **v0.8:** copy & docs cleanup — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.8)
- **v0.7:** free public-domain & Creative Commons film catalog from the Internet Archive — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.7)
- **v0.6:** launch screen with Discord panel + credits, Community settings — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.6)
- **v0.5:** glass interface, aurora shader, new logo, redesigned Settings, series detail fixes — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.5)
- **v0.1:** initial release (anime + movies/series, providers, downloads) — [release page](https://github.com/JohnThe3rd-naaep/veyra/releases/tag/v0.1)

Download the IPA straight from there and sign it (see below).

### Option A — GitHub Actions (no Mac needed)

1. Push to `main`/`master`, or open **Actions → Build unsigned IPA → Run workflow**.
2. When the run finishes, download the **`Veyra-ipa`** artifact from the run's summary page. GitHub wraps artifacts in a zip, so unzip it to get `Veyra-<version>.ipa` (for example `Veyra-0.9.ipa`, taken from `MARKETING_VERSION` in `project.yml`).
3. Or use the release asset, which is the same IPA without the extra zip.

The workflow runs on `macos-15`, installs XcodeGen via Homebrew, builds with `CODE_SIGNING_ALLOWED=NO`, packages `Payload/Veyra.app` into `Veyra-<version>.ipa` (e.g. `MARKETING_VERSION 0.9.0` → `Veyra-0.9.ipa`), uploads it as the `Veyra-ipa` artifact, and uploads `xcodebuild.log` so build errors are easy to inspect.

### Option B — Build on a Mac

Requirements: macOS with Xcode 15.3 or newer, Homebrew (only to install XcodeGen if missing).

```bash
cd veyra
bash scripts/build-unsigned-ipa.sh
```

The script installs XcodeGen if needed, runs `xcodegen generate`, builds a Release device binary with code signing disabled, and writes `Veyra-<version>.ipa` (for example `Veyra-0.9.ipa`) in the project root. `xcodebuild` logs are saved to `xcodebuild.log`.

If you prefer Xcode's UI, run `xcodegen generate && open Veyra.xcodeproj`. To install straight from Xcode instead of producing an IPA, pick your team under **Signing & Capabilities** and run on your device.

---

## Signing with your Apple developer account

The IPA is intentionally unsigned — it contains no certificates or provisioning profiles. Use whichever tool you normally use:

- **Sideloadly** (Windows/Mac): connect your iPhone, drag `Veyra-<version>.ipa` in, sign in with your Apple ID, start. Free Apple IDs work but the app expires after 7 days; a paid developer account gives a 1-year profile.
- **AltStore / SideStore**: add the IPA to AltStore and sign with your Apple ID.
- **ESign / Feather / Scarlet**: import the IPA and sign with your certificate + provisioning profile, then install over the air.
- **Xcode / Apple Configurator**: re-sign with your team, or just run the project from Xcode.

**Change the bundle ID before signing** if your account already has a conflicting app or you want your own identifier: edit `PRODUCT_BUNDLE_IDENTIFIER` (and optionally `bundleIdPrefix`) in `project.yml`, then rebuild. The default is `com.example.veyra`.

On iOS 16+ you may need to enable **Developer Mode** (Settings → Privacy & Security → Developer Mode) when using a free Apple ID; Sideloadly/AltStore guide you through it. The app targets **iOS 17.0 or newer**.

---

## Using Veyra

1. **Home** loads anime rails from AniList, plus movie and TV rails from TMDB once your key is saved. Pull to refresh.
2. Tap any poster for details. Use the **Library** menu to mark it Watching, Planned, Completed, Paused, or Dropped.
3. To watch something, tap **Watch / Stream** (or **Choose Episode & Link** / **Choose Link**), pick the season/episode (series/anime) or skip straight to the link (movies), and paste the direct video URL. **Play Now** / **Play Movie** opens the built-in player; closing the player saves your progress and the title appears in **Continue Watching**.
   - Progress is tracked per episode. Finishing an episode rolls to the next one, crosses into the next season at a season finale, and marks the entry Completed after the final episode or a finished movie.
4. To save for later, use **Download Episode N** / **Download Movie** / **Download File**. Track it in the **Downloads** tab; when complete, tap **Play** to watch from local storage.
5. To open a streaming service, tap **Open Link** on Home or use the Search toggle, paste the URL, and choose **Open in Veyra Browser**.
6. **Where to Watch** lists official links for the title (AniList streaming links and episode links for anime; the official site and TMDB page for movies/series). **Find on Your Providers** opens the search page of any saved provider for that title in the in-app browser.
7. **Settings → Movies & Series** holds your TMDB key; **Settings → Providers → Manage Providers** lets you add your own streaming sites, import/export a `providers.json` pack, or restore defaults. **Settings → Credits** is at the bottom.

---

## Customising

- **Colors / glow:** `Sources/Theme/Theme.swift` (`Color.v*` and `VGradient`).
- **Video colour shaders:** edit or add presets in `Sources/Services/VideoColorShader.swift` (`VideoColorShader.presets`: saturation, vibrance, contrast, brightness, warmth, exposure, sharpness). The selected preset and strength are stored under `videoShaderID` / `videoShaderStrength`.
- **Theme / components:** colours and gradients in `Sources/Theme/Theme.swift`; cards, chips, buttons, logo mark and `BackdropImage` in `Sources/Theme/Components.swift`.
- **App name / bundle ID / version:** `project.yml` (`CFBundleDisplayName`, `PRODUCT_BUNDLE_IDENTIFIER`, `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`), plus the name in `scripts/build-unsigned-ipa.sh` and `.github/workflows/build-ipa.yml` if you rename the target.
- **App icon:** `powershell -ExecutionPolicy Bypass -File scripts/make-icon.ps1` (Windows), or replace `Sources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` with your own 1024×1024 PNG.
- **Supported sites:** edit `LinkInspector.services` in `Sources/Services/LinkInspector.swift`.
- **Default providers:** edit `ProviderStore.defaultProviders` in `Sources/Services/ProviderStore.swift` (must use `{title}` in the search template). Users can also add, edit, import, and export providers inside the app.
- **More rails:** add methods in `AniListService` / `TMDBService` and call them from `HomeViewModel`.

---

## Good to know / limitations

- **No TMDB key → no movies/series.** Anime works fully without any key. Movies, series, their search filters and their rails need the free TMDB key described above.
- **AniList API:** public and key-free, but rate-limited. If you see "AniList is rate limiting requests", wait a few seconds and retry. Official link availability varies by title and region.
- **TMDB API:** rate limits and regional availability apply; the app shows the server's message if something goes wrong. TMDB entries are shown in English (`language=en-US`).
- **"All" search:** TMDB results that are Japanese-language Animation are hidden in the All view to avoid duplicating AniList anime. Switch to **Movies** or **Series** to see everything TMDB returns.
- **Series episode titles:** Veyra uses TMDB season metadata (season names and episode counts) for the picker; individual episode titles/air dates for TMDB shows are not shown.
- **HLS downloads:** `.m3u8` links stream in the player but are not downloadable as a single file. Use direct `.mp4` / `.m4v` / `.mov` URLs for offline downloads.
- **Download resume across app restarts:** pause/resume works while Veyra is running (resume data is kept in memory). If iOS terminates the app mid-download, unfinished downloads come back as **Paused** and resuming restarts that file from zero. Completed files are always kept.
- **Direct link reachability:** your server must be reachable from the iPhone. App Transport Security is configured to allow plain HTTP for self-hosted links.
- **Background limits:** iOS decides when background URLSession work runs; large downloads continue while the app is suspended, and the Downloads tab shows live progress when you return.
- **Browser view** — Safari view controller is only a browser; playback and downloads only ever use the URL you paste directly.

---

## Troubleshooting

- **Workflow fails at `xcodegen generate`:** make sure the repository root is the folder containing `project.yml` (not its parent). The uploaded artifact is a zip - unzip it to find `Veyra-<version>.ipa`.
- **Build fails in Xcode with signing errors:** the project is meant to build unsigned with `CODE_SIGNING_ALLOWED=NO`; if you build from Xcode, select your own team or keep signing disabled for the IPA build.
- **"Untrusted Developer" on iPhone:** after installing, trust the developer certificate in Settings → General → VPN & Device Management.
- **Movies & series show "TMDB rejected the API key":** re-copy the key from themoviedb.org/settings/api and paste it in Settings → Movies & Series. Both the v3 API Key and the v4 Read Access Token work.
- **Crunchyroll/Netflix page asks you to log in or open the app:** that's expected — Veyra's browser doesn't share cookies or credentials with other apps and is not intended to bypass logins or app-only restrictions. Log in on the site's own page if you have an account.
- **Player shows a black screen for a direct link:** the URL probably isn't a raw media file. It must return video bytes directly (e.g. `https://host/path/episode.mp4`), not an HTML page. HLS playlists must end in `.m3u8`.

---

## Credits

- **Created by [@JohnThe3rd-naaep](https://github.com/JohnThe3rd-naaep)** — code, logo, providers and everything in between.
- **Design:** Thank you to **Kyuuuz** for the design 💗
- **Thank you to JohnThe3rd 💗**
- **Anime metadata & artwork:** [AniList](https://anilist.co) — thank you for the public GraphQL API.
- **Movie & series metadata & artwork:** [TMDB](https://www.themoviedb.org) — *This product uses the TMDB API but is not endorsed or certified by TMDB.*
- **Free public-domain & Creative Commons films:** [Internet Archive](https://archive.org) — thank you for keeping public-domain and openly licensed film accessible.
- **Built with:** SwiftUI, AVKit, SafariServices, UniformTypeIdentifiers and URLSession (Apple).
- **Icons:** SF Symbols (Apple).

The same credits are shown inside the app at the bottom of Home and in Settings → Credits.
