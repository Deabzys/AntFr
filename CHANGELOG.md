# [1.5.2] - AntFr (2026-12-26)

Fixes the plugin, which could not connect to the program in 1.5.0 and 1.5.1. The plugin and the program must both be 1.5.2.

- Without a token, the plugin sent an empty list of headers, and Studio refused every request with "headers value must be a dictionary!". The plugin only said "No answer".
- When a request fails, the plugin now says why.
- Studio refuses addresses like `127.0.0.1` and `192.168.1.20`. The plugin turns `127.0.0.1` into `localhost`, and the phone guide now uses the computer's name.

# [1.5.1] - AntFr (2026-12-25)

The plugin and the dashboard are now in English. The plugin and the program must both be 1.5.1.

- New colors, the same as the Anthill logo and site: neutral blacks and whites, with red only in the top bar and the main button. The default theme is dark, and "Anthill Light" is the light one. "Anthill escuro" from 1.5.0 is gone, and whoever used it gets the default.
- The plugin shows the logo, the current state and the live count in a bar at the top, instead of a status bar at the bottom.
- Themes can color that bar with `HeaderColor` and `HeaderTextColor`.

# [1.5.0] - AntFr (2026-12-25)

First AntFr release, based on CassFr 1.4.0 and its remote host changes. The plugin and the program must both be 1.5.0.

Name and looks

- CassFr is now AntFr: program, plugin, dashboard, access token header (`X-AntFr-Token`) and saved progress file (`antfr-progress.json`).
- Anthill red and white is the default look of the plugin and the dashboard. New dark theme, "Anthill escuro".
- New icons: a red ant on white for the program, a white ant on red for the plugin. `python tools/build_logo.py` makes them from `assets/logo.png`.
- Themes can color the plugin's menu and status bar separately.

Interface

- Dashboard and Studio plugin rebuilt from scratch, in Brazilian Portuguese. They load nothing from other sites. The only hosted image is the toolbar icon, which Studio gets from Roblox.
- The plugin has one menu for everything, a status bar with the live count and themes that follow Studio. Old custom themes are not imported.
- The plugin no longer downloads the Roblox API dump when Studio opens, only when meshes need it.
- The plugin no longer uses `_G`, which clashed with BacFr when both were installed.
- Fixed a warning printed on every poll that had no new ids.
- `python tools/build_plugin.py` packs the plugin without Rojo.

Security

- The cookie, CSRF token and API key are only attached to https requests to roblox.com. Icon downloads used to send the cookie to Roblox's image CDN as well.
- Without an access token, the program refuses requests coming from other websites open in the browser.
- The dashboard page has a strict Content-Security-Policy.

# [1.4.0 Mobile] - CassFr, remote host

Lets phones and tablets use CassFr by pointing the plugin at another device. See MOBILE-SETUP.md.

- New config.ini keys: host (default 127.0.0.1) and access_token. Network mode (host other than 127.0.0.1) refuses to start without an access_token.
- The program no longer listens on every network interface by default.
- New Host and Token boxes in the plugin's Settings tab.
- With a token set, requests must carry it (X-CassFr-Token header, cookie, or ?token= on the dashboard link).

# [1.4.0] - CassFr

Game pass and developer product spoofers.

- New "Gamepass" and "Product" tabs in the plugin, each with Reupload and Reupload Selected. They look for numbers in scripts and values the same way the other tabs do, ask Roblox which of them are game passes (or developer products), and leave every other number alone.
- Each one is created again in the game you are in, with the same name, description, price and icon. A game pass that was off sale stays off sale. If the icon cannot be fetched the item is still created and the console says so.
- The owner is found automatically from the place: if the game belongs to a group the copies are created under that group, otherwise under your account. The group permission check is the same one used for the other asset types.
- Game passes your game already has are skipped. Moderated names are retried as "[Censored]".
- Saved progress for these two types is kept per place, so a rerun never creates duplicates and a different game never reuses another game's ids.
- New config.ini keys: passes_info_rate (lookups per minute, default 600), passes_create_rate (creations per minute, default 30), passes_concurrency (default 24).
- Plugin and executable must both be 1.4.0.

# [1.3.0] - CassFr

Animation R15 <-> R6 conversion.

- New toggles in the plugin's Animation tab: "Convert R15 -> R6" and "Convert R6 -> R15" (one at a time). While reuploading, each animation is downloaded as usual (including the place-id route), converted by the plugin, then uploaded.
- Conversion works on the keyframe data (forward kinematics on the source rig, solved onto the target rig), so nothing is posed in the workspace. Based on the idea of Andree's R15 to R6 Animation Converter plugin.
- Animations that are already the target rig, or are not KeyframeSequences (CurveAnimations), are uploaded unchanged and the console says so.
- Converted runs keep their own saved progress, so they never reuse ids from an unconverted run.
- New local endpoints used by the plugin: GET /convert/next and POST /convert/result.
- Keep Studio open with the plugin until the reupload finishes, the plugin does the converting.
- With conversion on, animations you or your group already own are reuploaded too (normally they are skipped because they work as they are).
- R15 -> R6 is approximate: R6 has no elbows, knees, hands or feet. See ARM_BLEND / LEG_BLEND in AnimationConverter.luau.

# [1.2.2] - CassFr

Sound spoofer fixes and credit wording.

- Fixed a crash: if the creator's places could not be loaded, the sound batch kept going with an empty place list and panicked. It now stops and reports the error.
- Fixed a second crash risk when the asset location lookup used for permission checks failed, or returned an empty error list.
- Sounds that no place could deliver are no longer dropped silently. Each one is reported as a failure with the reason Roblox gave (and a hint to add the original game's place id).
- Removed the wrong author credit from the UI footer and README. The LICENSE file is unchanged.

# [1.2.1] - CassFr

Plugin fix for Studio crashing and slow id replacement.

- New background applier in the plugin. Incoming new ids are queued and applied in the background instead of one burst per poll.
- Scripts: every script is now rewritten in a single pass with all of its ids at once (before, each id searched the whole source, one id at a time) and at most about every 3 seconds, plus once at the end. Uses UpdateSourceAsync.
- Animations, sounds and other instances are changed in small time slices spread over frames, so Studio keeps responding.
- The Output window no longer gets a line for every batch. It prints a short summary about every 5 seconds, and only the first few failures.
- The plugin applies everything that was already received before it reports finished, and also when stopped by an error or disconnect.
- Meshes still use the old one-by-one path, which is slow for very large amounts.

# [1.2.0] - CassFr

- New plain web UI with a Settings tab. Presets (Gentle, Balanced, Turbo, Custom), Studio apply speed (1s, 0.5s, 0.25s), saved progress and open-on-start toggles, all saved to config.ini. Carries a "vibecoded, not a web designer" note.
- Saved progress: finished ids are written to cassfr-progress.json and skipped on the next run (not for sounds). Can be cleared in Settings.
- Dashboard shows the current upload speed and how many 429 (slow down) responses Roblox has sent.
- The plugin reads the poll speed from the executable when a reupload starts.
- Settings can only be changed from the dashboard page itself (custom header and origin check), so other websites cannot change them.
- config.ini reads and writes are now thread safe.

# [1.1.0] - CassFr

- Faster. Asset info lookups used a fixed 100 requests a minute and animation uploads a fixed 420 a minute. Both now start higher and adapt: they speed up while Roblox allows it, halve on a 429 and recover afterwards. The learned rate carries over to the next chunk.
- New config.ini keys: `info_rate_start`, `info_rate_max`, `animation_rate_start`, `animation_rate_max`, `animation_concurrency`, `animation_parallel_batch`.
- Asset info requests now understand 429 responses (with Retry-After) and retry up to 6 times instead of 3.
- Sounds and meshes are unchanged.

# [1.0.0] - CassFr

CassFr is a fork of BacFr (1.7.x).

## Executable and plugin

- Removed the 1024 KB size limit. The plugin now splits the ids into chunks that fit under Roblox's request limit and sends them one at a time. Each chunk is reuploaded as fast as it can, then the next one starts automatically.
- Added a live dashboard at `http://localhost:<port>/ui` with overall progress, per-chunk progress, stats and a live log. Opens automatically (`open_dashboard=false` in `config.ini` turns that off).
- Plugin title bar shows the current chunk while reuploading.
- The executable prints which chunk it is on and the dashboard link.
- `Export json when done` now writes a single file across all chunks and is written at most every 2 seconds instead of after every asset.
- Fixed pending id replacements being dropped if they arrived while the plugin was polling.
- Opening the port in a browser no longer consumes pending replacements, and `/favicon.ico` style requests no longer reach the polling endpoint.
- The plugin reports `failed` starts instead of hanging, and no longer checks the upstream plugin for updates.
- Renamed the executable and release files to CassFr.

# [1.4.1](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.4.1) - September 15th, 2025
- Got rid of atomic writing (very naive to put that in lmaooo)
- (actually) Fixed mesh changing colors.
- Fixed case in animations where if the owner had a place it wouldn't look at the place list. (oops)

Okay pls read this...
Spoofing has to be different now, due to roblox updates its no longer as simple as getting it from thin air.
We now HAVE to provide a place id with the animation, which in some cases is fine if its from a public game.
If its from a private game you guys will have to provide the ID under filter. 
Keep in mind that asset permission is based off universe the universe. But the api itself is based off places, so you only have to provide 1 place from that universe.

# [1.4.0](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.4.0) - August 6th, 2025

- Changed it so writing to files is now atomic. ([#58](https://github.com/kartFr/Asset-Reuploader/pull/58))
- Fixed saving cookie for mac users. ([#27](https://github.com/kartFr/Asset-Reuploader/pull/27))
- Fixed reupload filter not taking into account whether it was reuploading to a group or user. ([#51](https://github.com/kartFr/Asset-Reuploader/pull/51))
- Fixed rate limit window going into the negatives when resetting. ([#53](https://github.com/kartFr/Asset-Reuploader/pull/53))
- Fixed default config not getting set if it failed to read the config file. ([#57](https://github.com/kartFr/Asset-Reuploader/pull/57))
- Fixed mesh changing colors. ([#71](https://github.com/kartFr/Asset-Reuploader/pull/71))
- Fixed animation spoofing and made place id input a global setting. ([#73](https://github.com/kartFr/Asset-Reuploader/pull/73))

Place ids do not affect mesh ids yet, hopefully this is fine.

### Accessibility changes ([#46](https://github.com/kartFr/Asset-Reuploader/pull/46))

- Added port to startup message.
- Added message to tell user you can rerun without restarting when finished reuploading.
- Added a + button to text input to make it more accessible.
- Changed default port from `61048` to `38073`
- Changed valid port range from `2049-65535` to `1024-49151`
- Fixed stats displaying on failure to start reuploading.
- Fixed notification header being tiny.

### Mesh fixes ([#55](https://github.com/kartFr/Asset-Reuploader/pull/55))

- Changed error handling, should properly handle errors for transferring attributes, tags, and children.
- Fixed sandbox not enabled error message.
- Fixed reuploading meshes not changing joints. (this will be laggy for now, performance improvements will come in v2.0.0 as code needs a big revamp in some areas for this)
- Fixed reuploading trying to reparent touch interests.

# [1.3.1](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.3.1) - April 27th, 2025

- Changed client timeout from `15s` to `30s` ([#24](https://github.com/kartFr/Asset-Reuploader/pull/24))

# [1.3.0](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.3.0) - April 27th, 2025

- Added a changelog. Adds changelog to releases ([#16](https://github.com/kartFr/Asset-Reuploader/pull/16))

## Executable

- Added fixed window limiter instead of naively sleeping. (big change very good for reuploading 😇) ([#18](https://github.com/kartFr/Asset-Reuploader/pull/18))
- Fixed `ErrNoCreateItemPermission` saying `permissios` instead of `permission`. ([#19](https://github.com/kartFr/Asset-Reuploader/pull/19))
- Fixed blank error messages ([#21](https://github.com/kartFr/Asset-Reuploader/pull/21))

## Plugin 1.2.1

- Changed audio tip to be more clear ([#10](https://github.com/kartFr/Asset-Reuploader/pull/10))
- Fixed tip bar theme not updating

# [1.2.0](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.2.0) - April 18th, 2025

## Executable

- Changed client context timeout from `10s` to `15s`
- Added ratelimit to reuploading animations. ([#5](https://github.com/kartFr/Asset-Reuploader/pull/5))
- Added micro optimizations that nobody will ever notice.

## Plugin 1.2.0

- Added notification border
- Some other stuff nobody will ever care about (me fr)
- lmk if you read this :p

### Theme changes

- Changed `Foreground` to `MainBackground`
- Added Background image
- Added Text size

# [1.1.0](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.1.0) - April 16th, 2025

## Executable

- Added `Unauthorized` status on sound and mesh reupload requests to provide proper warnings for the plugin.
- Added an editable configuration file.
- Changed client context timeout increased `5s-10s`
- Changed group error messages to be clearer.
- Fixed issue where reuploading wasn't happening in goroutines.

## Plugin 1.1.0

- Changed IDs to replace on new threads.
- Changed Input element to it's own class.
- Added preloading for theme assets.
- Fixed reuploaded selected using filter options. ([#3](https://github.com/kartFr/Asset-Reuploader/pull/3))

# [1.0.0](https://github.com/kartFr/Asset-Reuploader/releases/tag/1.0.0) - April 12th, 2025

Initial release
