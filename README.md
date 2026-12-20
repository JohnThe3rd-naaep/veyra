# Violet

A deep-purple, black-glow anime app for iPhone, inspired by the Netflix layout and Anymex's compact episode/detail style. It's built as an **unsigned IPA** that you sign with your own Apple developer account.

Violet is a legal front end:

- **Metadata, artwork, search, seasonal charts, official links and recommendations** come from [AniList](https://anilist.co)'s public GraphQL API.
- **Legal streaming sites** (Crunchyroll, Netflix, HIDIVE, Prime Video, Disney+, Hulu, Max, Tubi, Pluto TV, RetroCrush, YouTube, Bilibili, iQIYI, Anime Onegai, ADN) are recognised when you paste a link and opened in an in-app browser, where you watch with your own account.
- **Direct links** you're allowed to use — your own Jellyfin/Plex/nginx server, a public-domain or Creative Commons file, etc. — can be played with the built-in player and downloaded for offline viewing.
- It **does not** scrape anime sites, extract or resolve streams from third-party pages, bypass DRM, or rip videos from streaming services. Because of that, there is nothing to break when a streaming site changes its player or adds new anti-bot checks.

> Only play or download content you have the right to access.

---

## Features

**Tabs:** Home · Search · Library · Downloads · Settings

- **Home** — hero banner, Continue Watching, Trending Now, Popular This Season, All-Time Popular, Top Rated, pull-to-refresh, skeleton loading.
- **Search** — live debounced AniList search, genre chips, infinite scroll, and an **Open a Link** mode (the "legal website" feature) in the same tab.
- **Detail page** — banner + poster, stats, airing countdown, expandable synopsis, Library status menu, Where to Watch (official links), **Find on Your Providers**, Episodes & Streams, official episode links, More Like This.
- **Watch / Stream sheet** — pick an episode, paste a direct `.mp4` / `.mov` / `.m4v` (play + download) or `.m3u8` (play only) link. Saves your position when you close the player.
- **Library** — All / Watching / Planned / Completed / Paused / Dropped filters, progress bars, long-press context menu to change status or remove.
- **Downloads** — real background downloads via `URLSession` background session: progress, pause/resume, retry, delete, clear completed, storage summary, offline playback from local files, tab-bar badge for active downloads.
- **Settings** — storage management, reset watch progress, clear library, **Legal Providers manager** (add / edit / delete, JSON import & export, restore defaults), supported legal sites sheet, legal info, version details.

**Design:** near-black `#05030A` base, violet-to-lilac glow gradients (`#6D28D9 → #8B5CF6 → #C084FC`), glowy primary buttons, rounded cards, dark translucent tab bar with lilac tint, custom app icon.

**Tech:** SwiftUI, iOS 17.0+, no third-party dependencies. Uses only `AniList`, `AVKit`, `SafariServices`, and `URLSession`.

---

## The "Open a Link" feature (legal websites)

Open it from the **Open Link** pill on Home or the **Search → Open a Link** toggle.

| What you paste | What Violet does |
| --- | --- |
| Link to a supported legal streaming service (e.g. `https://www.crunchyroll.com/...`) | Shows the service badge and opens the page in an in-app `SFSafariViewController` browser. No login is handled by Violet, no streams are extracted. |
| Link to any other website | Offers to open it in the same in-app browser. Explains that Violet doesn't pull streams out of arbitrary pages. |
| Direct `.mp4`, `.m4v`, `.mov` link | **Play Now** in the built-in player, or **Download File** to the Downloads tab. |
| Direct `.m3u8` (HLS) link | **Play Now** only — HLS is a playlist of segments, not one file, so it is not saved to Downloads. |

The same direct-link rules apply in the detail page's **Watch / Stream** sheet, where playback also updates your episode progress and Continue Watching row. The detail page's **Where to Watch** and **Official episode links** sections come from AniList and always open in the in-app browser.

---

## Legal Providers (search shortcuts + JSON packs)

Violet providers are **plain URL templates** — no scripts, no executable extension code, no scraping runtime. Each provider is just:

```
name           display name, e.g. "Crunchyroll"
baseURL        e.g. https://www.crunchyroll.com   (used to show the host and recognise pasted links)
searchTemplate e.g. https://www.crunchyroll.com/search?q={title}
systemImage    one of a small set of SF Symbol names (optional, defaults to safari.fill)
```

`{title}` is replaced with the anime's title (English title when AniList has one), percent-encoded automatically. On every anime detail page, **Find on Your Providers** shows a card per provider that opens the generated search URL in Violet's in-app browser. In **Open a Link**, pasting a page from a saved provider's domain gets a "Saved provider" badge and the same browser option.

**Manage them in Settings → Legal Providers → Manage Providers:**

- **Add Provider** — name, base URL, search template, icon; live preview for "Frieren" before saving.
- **Edit / Delete** — every provider is editable, including the defaults.
- **Restore Default Providers** — re-adds any missing defaults.
- **Export JSON** — shares a `violet-providers.json` pack through the iOS share sheet (save to Files, AirDrop, etc.).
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
violet/
├─ project.yml                     # XcodeGen project definition (Info.plist, settings, scheme)
├─ Support/                        # XcodeGen writes the generated Info.plist here
├─ Sources/
│  ├─ App/
│  │  ├─ VioletApp.swift           # @main, AppDelegate (background URLSession events), environment objects
│  │  └─ RootTabView.swift         # Tab bar, AppState, SearchMode
│  ├─ Models/
│  │  ├─ Anime.swift               # AniList models + title/score/description helpers
│  │  ├─ UserModels.swift          # LibraryStatus, LibraryEntry, WatchProgress, ContinueItem
│  │  └─ DownloadItem.swift        # Codable download record
│  ├─ Services/
│  │  ├─ AniListService.swift      # GraphQL queries (trending, seasonal, popular, top rated, search, detail)
│  │  ├─ LibraryStore.swift        # JSON-persisted library + watch progress
│  │  ├─ DownloadManager.swift     # Background URLSession download manager (singleton)
│  │  ├─ LinkInspector.swift       # Legal service registry + direct-media detection
│  │  └─ ProviderStore.swift       # Legal providers: validation, URL building, JSON import/export, defaults
│  ├─ Theme/
│  │  ├─ Theme.swift               # Palette, gradients, glow modifier, UIKit appearance
│  │  └─ Components.swift          # Cards, chips, buttons, states, background, formatting
│  ├─ Views/
│  │  ├─ HomeView.swift            # Home + HeroBanner + ContinueWatchingCard
│  │  ├─ SearchView.swift          # Search + genre filters + mode picker
│  │  ├─ LinkCenterView.swift      # Open a Link feature
│  │  ├─ AnimeDetailView.swift     # Detail page
│  │  ├─ StreamSheet.swift         # Episode + direct link sheet
│  │  ├─ PlayerView.swift          # AVPlayerViewController wrapper + progress reporting
│  │  ├─ DownloadsView.swift       # Downloads tab + DownloadRow
│  │  ├─ LibraryView.swift         # Library tab + LibraryRow
│  │  ├─ SettingsView.swift        # Settings + SupportedSitesSheet
│  │  ├─ ProvidersView.swift       # ProvidersSheet (manage/import/export) + ProviderEditorSheet
│  │  └─ SafariView.swift          # SFSafariViewController wrapper
│  └─ Assets.xcassets/AppIcon.appiconset/  # 1024px app icon
├─ examples/providers.example.json # Sample provider pack for Import JSON
├─ scripts/
│  ├─ build-unsigned-ipa.sh        # One-command macOS build
│  └─ make-icon.ps1                # Regenerates the icon (Windows PowerShell + System.Drawing)
└─ .github/workflows/build-ipa.yml # GitHub Actions: builds + uploads Violet-unsigned.ipa
```

---

## Getting the unsigned IPA

This project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) so there is no fragile `.xcodeproj` checked in. Pick whichever option fits your setup.

### Option A — GitHub Actions (no Mac needed)

1. Create a new GitHub repository (private is fine) and push the contents of this `violet/` folder to it (the folder with `project.yml` at its root).
2. On GitHub, open **Actions** and allow workflows if prompted.
3. Push to `main`/`master`, or open **Build unsigned IPA → Run workflow**.
4. When the run finishes, open it and download the **`Violet-unsigned-ipa`** artifact. GitHub wraps artifacts in a zip, so unzip it to get `Violet-unsigned.ipa`.
5. Sign it with your developer account (see below).

The workflow runs on `macos-15` with Xcode, installs XcodeGen via Homebrew, builds with `CODE_SIGNING_ALLOWED=NO`, packages `Payload/Violet.app` into `Violet-unsigned.ipa`, and also uploads `xcodebuild.log` so build errors are easy to inspect.

### Option B — Build on a Mac

Requirements: macOS with Xcode 15 or newer, Homebrew (only to install XcodeGen if missing).

```bash
cd violet
bash scripts/build-unsigned-ipa.sh
```

The script installs XcodeGen if needed, runs `xcodegen generate`, builds a Release device binary with code signing disabled, and writes `Violet-unsigned.ipa` in the project root. `xcodebuild` logs are saved to `xcodebuild.log`.

If you prefer Xcode's UI, run `xcodegen generate && open Violet.xcodeproj`. To install straight from Xcode instead of producing an IPA, pick your team under **Signing & Capabilities** and run on your device.

---

## Signing with your Apple developer account

The IPA is intentionally unsigned — it contains no certificates or provisioning profiles. Use whichever tool you normally use:

- **Sideloadly** (Windows/Mac): connect your iPhone, drag `Violet-unsigned.ipa` in, sign in with your Apple ID, start. Free Apple IDs work but the app expires after 7 days; a paid developer account gives a 1-year profile.
- **AltStore / SideStore**: add the IPA to AltStore and sign with your Apple ID.
- **ESign / Feather / Scarlet**: import the IPA and sign with your certificate + provisioning profile, then install over the air.
- **Xcode / Apple Configurator**: re-sign with your team, or just run the project from Xcode.

**Change the bundle ID before signing** if your account already has a conflicting app or you want your own identifier: edit `PRODUCT_BUNDLE_IDENTIFIER` (and optionally `bundleIdPrefix`) in `project.yml`, then rebuild. The default is `com.example.violet`.

On iOS 16+ you may need to enable **Developer Mode** (Settings → Privacy & Security → Developer Mode) when using a free Apple ID; Sideloadly/AltStore guide you through it. The app targets **iOS 17.0 or newer**.

---

## Using Violet

1. **Home** loads trending, seasonal, popular, and top-rated anime from AniList.
2. Tap any poster for details. Use the **Library** menu to mark it Watching, Planned, Completed, Paused, or Dropped.
3. To watch something you're allowed to stream, tap **Watch / Stream** (or **Choose Episode & Link**), pick the episode, and paste the direct video URL. **Play Now** opens the built-in player; closing the player saves your progress and the show appears in **Continue Watching**.
4. To save for later, use **Download Episode N**. Track it in the **Downloads** tab; when complete, tap **Play** to watch from local storage.
5. To open a legal streaming service, tap **Open Link** on Home, paste the URL, and choose **Open in Violet Browser**.
6. **Where to Watch** on a detail page lists official links AniList knows about for that title. **Find on Your Providers** opens the search page of any saved legal provider (Crunchyroll, Netflix, etc.) for that title in the in-app browser.
7. **Settings → Legal Providers → Manage Providers** lets you add your own legal sites, import a `providers.json` pack (like `examples/providers.example.json`), export your list, or restore the defaults.

---

## Customising

- **Colors / glow:** `Sources/Theme/Theme.swift` (`Color.v*` and `VGradient`).
- **App name / bundle ID / version:** `project.yml` (`CFBundleDisplayName`, `PRODUCT_BUNDLE_IDENTIFIER`, `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`), plus the name in `scripts/build-unsigned-ipa.sh` and `.github/workflows/build-ipa.yml` if you rename the target.
- **App icon:** `powershell -ExecutionPolicy Bypass -File scripts/make-icon.ps1` (Windows), or replace `Sources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` with your own 1024×1024 PNG.
- **Supported legal sites:** edit `LinkInspector.legalServices` in `Sources/Services/LinkInspector.swift`.
- **Default providers:** edit `ProviderStore.defaultProviders` in `Sources/Services/ProviderStore.swift` (must use `{title}` in the search template). Users can also add, edit, import, and export providers inside the app.
- **More metadata rails:** add methods in `AniListService` and call them from `HomeViewModel`.

---

## Good to know / limitations

- **AniList API:** public and key-free, but rate-limited. If you see "AniList is rate limiting requests", wait a few seconds and retry. Official link availability varies by title and region.
- **HLS downloads:** `.m3u8` links stream in the player but are not downloadable as a single file. Use direct `.mp4` / `.m4v` / `.mov` URLs for offline downloads.
- **Download resume across app restarts:** pause/resume works while Violet is running (resume data is kept in memory). If iOS terminates the app mid-download, unfinished downloads come back as **Paused** and resuming restarts that file from zero. Completed files are always kept. If you want persistent resume data, save the resume `Data` next to `downloads.json` in `DownloadManager`.
- **Direct link reachability:** your server must be reachable from the iPhone. App Transport Security is configured to allow plain HTTP for self-hosted links.
- **Background limits:** iOS decides when background URLSession work runs; large downloads continue while the app is suspended, and the Downloads tab shows live progress when you return.
- **No external links are opened inside the app's web view for DRM content extraction** — Safari view controller is only a browser; playback and downloads only ever use the URL you paste directly.

---

## Troubleshooting

- **Workflow fails at `xcodegen generate`:** make sure the repository root is the folder containing `project.yml` (not its parent). The uploaded artifact is a zip — unzip it to find `Violet-unsigned.ipa`.
- **Build fails in Xcode with signing errors:** the project is meant to build unsigned with `CODE_SIGNING_ALLOWED=NO`; if you build from Xcode, select your own team or keep signing disabled for the IPA build.
- **"Untrusted Developer" on iPhone:** after installing, trust the developer certificate in Settings → General → VPN & Device Management.
- **Crunchyroll/Netflix page asks you to log in or open the app:** that's expected — Violet's browser doesn't share cookies or credentials with other apps and is not intended to bypass logins or app-only restrictions. Log in on the site's own page if you have an account.
- **Player shows a black screen for a direct link:** the URL probably isn't a raw media file. It must return video bytes directly (e.g. `https://host/path/episode.mp4`), not an HTML page. HLS playlists must end in `.m3u8`.
