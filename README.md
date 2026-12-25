<p align="center">
  <img src="assets/icon-program.svg" width="96" alt="">
  <img src="assets/icon-plugin.svg" width="96" alt="">
</p>

# AntFr

Reuploads the assets of a Roblox game to the account or group that owns it, then replaces the old IDs with the new ones inside Studio. Made by **Anthill**.

It has two parts: a Roblox Studio plugin and a small Windows program that does the uploading on your computer.

[**Download the latest version**](../../releases/latest)

![The AntFr plugin, on the animations page](docs/images/plugin.png)

## What it does

- **Animations, sounds, meshes, game passes and developer products.**
- **Big games.** Roblox limits how much a plugin can send at once, so the IDs go in chunks, one after the other.
- **Saved progress.** If Studio closes halfway, the next run applies the finished IDs and only uploads the rest. This doesn't cover sounds.
- **IDs inside code.** It can also look in scripts and in `StringValue`, `IntValue` and `NumberValue` objects. Turn it on in **Filters**.
- **R15 and R6.** Animations can be converted between rigs before the upload. R15 to R6 is approximate, because R6 has no elbows, knees, hands or feet.
- **Live page.** Progress, speed and errors, at `http://localhost:38073/ui`.

![The live page during a reupload, with sample data](docs/images/dashboard.png)

## Install

You need Windows 10 or newer (64-bit) and Roblox Studio.

1. Download `AntFr-<version>-windows.zip` from [Releases](../../releases/latest) and extract it to a folder of its own.
2. Copy `AntFr.rbxmx` to your plugins folder. In Studio, open it with **Plugins > Plugins Folder**.
3. Restart Studio.

The program isn't signed, so Windows may show a SmartScreen warning. Every release lists the SHA-256 of its files, and you can [build it yourself](#build).

## Use

1. Run `AntFr.exe`. The first time, it asks for:
   - your `.ROBLOSECURITY` cookie;
   - an [Open Cloud API key](https://create.roblox.com/dashboard/credentials?activeTab=ApiKeysTab) with write access to the **Assets** API.
2. Open your game in Studio. It must be published.
3. Open AntFr in the **Plugins** tab, pick the asset type and press **Reupload all**. To do only what is selected, press **Reupload selection**.
4. Keep Studio and the program open until it finishes.

Try it on a copy of your game first. It changes IDs across the whole place.

## Your cookie and API key

The cookie gives full access to your Roblox account. **Never send it to anyone.**

- AntFr keeps both on your computer, **as plain text**, in `cookie.txt` and `api-key.txt` next to the program. Don't share that folder.
- It only attaches them to encrypted requests to `roblox.com`. The check is in [`internal/roblox/guard.go`](internal/roblox/guard.go).
- The program only accepts connections from your own computer, and refuses requests from other websites open in your browser.

To revoke access, log out of Roblox in the browser session the cookie came from, delete the API key in the Creator Hub, and delete both files.

## Themes

The default uses the black, white and red of Anthill. **Themes** also has **Anthill Light**, one that follows Studio, and four more.

![The Anthill Light theme](docs/images/plugin-light.png)

You can import your own from a JSON file. Only `Name` is required, and colors are `[red, green, blue]`:

```json
{
  "Name": "My theme",
  "ForegroundColor": [20, 16, 18],
  "BackgroundColor": [30, 24, 27],
  "TextColor": [252, 246, 247],
  "DimmedTextColor": [189, 166, 172],
  "BorderColor": [88, 48, 57],
  "UnselectedColor": [43, 32, 36],
  "SelectedColor": [202, 17, 48],
  "ToggleBackgroundColor": [212, 18, 54],
  "ErrorColor": [255, 158, 104],
  "Font": "BuilderSans",
  "TextSize": 15
}
```

`MenuColor`, `MenuTextColor`, `MenuDimmedTextColor` and `MenuMarkerColor` change only the menu. `HeaderColor` and `HeaderTextColor` change only the bar at the top.

## Settings

The live page has a settings tab with speed presets. They are saved to `config.ini`, next to the program, where you can also change:

| Key | Default | What it does |
| --- | --- | --- |
| `port` | `38073` | Port the plugin connects to. Change it in the plugin's **Settings** too. |
| `open_dashboard` | `true` | Opens the live page when a reupload starts. |
| `resume_progress` | `true` | Reuses IDs that were already uploaded. |
| `info_rate_start`, `info_rate_max` | `300`, `900` | Asset lookups per minute, 50 IDs each. |
| `animation_rate_start`, `animation_rate_max` | `600`, `1500` | Animation uploads per minute. |
| `animation_concurrency` | `48` | Animation uploads at the same time. |
| `animation_parallel_batch` | `10` | Groups of 50 IDs processed at the same time. |
| `passes_info_rate`, `passes_create_rate` | `600`, `30` | Game pass and product lookups and creations per minute. |
| `host`, `access_token` | `127.0.0.1`, empty | For [phones and tablets](MOBILE-SETUP.md). |

AntFr slows down by itself when Roblox asks it to. If the live page keeps counting limits, Roblox is the bottleneck, and a faster preset won't help.

## Build

You need [Go](https://go.dev/dl/) 1.23 or newer and Python 3. On Windows, run `build.bat`. Or run each part:

```
go test ./...
go build -trimpath -ldflags="-s -w -X main.CompatiblePluginVersion=1.5.1" -o dist/AntFr.exe ./cmd/assetreuploader
python tools/build_plugin.py
```

The version in `plugin/Version.txt` must match `CompatiblePluginVersion`. Icons come from `assets/logo.png`, through `python tools/build_logo.py`.

## Acceptable use

Only reupload assets you have the right to transfer. You are responsible for what you upload, and it must follow the [Roblox Terms of Use](https://en.help.roblox.com/hc/en-us/articles/115004647846-Roblox-Terms-of-Use). AntFr is not affiliated with Roblox Corporation.

## License and credits

AntFr is free software under the [GPL-3.0](LICENSE), with no warranty. If you distribute a modified version, it must stay under the same license, with its source available.

It is a modified version of [CassFr](https://github.com/lindathefossil/CassFr) by lindathefossil (from commit `3fea43b195`, modified on 2026-12-25), which is based on [Asset Reuploader / BacFr](https://github.com/kartFr/Asset-Reuploader) by kartFr. Most of the upload engine is their work. [CHANGELOG.md](CHANGELOG.md) lists what AntFr changed, and [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt) has the licenses of the libraries inside the program.
