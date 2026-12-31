# Glutkern Core 7.1 · 7.1 Developer Preview

Experimental fan-made developer preview. Read THIRD_PARTY.md and LICENSE-SCOPE.md before use. Back up previous 7.1 saves first. This candidate deliberately uses the same desktop profile directory, `Glutkern-Kernspiel-Test-71`. For clean tests use a separate local account or an isolated desktop data directory.

## Start

Supply your own legally acquired **DOOM2.WAD**. Keep it outside any source, test archive or distribution directory. Use the original uncompressed IWAD. A ZIP, a mod or the first game's IWAD will not work. The validated copy was the standard 32-map DOOM II archive. Other revisions have not been tested.

- **Linux x86_64** — Extract the ZIP, keep Glutkern.pck beside Glutkern.x86_64 and run `./Glutkern.x86_64`. If the extractor lost permissions, run `chmod +x Glutkern.x86_64`. On Steam Deck, start in Desktop Mode first. The Linux target has no physical Deck certification. If the default renderer cannot start, try `./Glutkern.x86_64 --rendering-method gl_compatibility`.
- **Windows x64** — Extract both Glutkern.exe and its adjacent Glutkern.pck and open the executable. Unsigned, untested on Windows.
- **macOS Apple silicon and Intel** — Extract the inner Glutkern.zip with Archive Utility. Move the app as one bundle. Ad hoc packaging only, no Developer ID signature or notarization. Gatekeeper may block it. The exact bundle was signature-verified and launched on Apple silicon in an isolated profile. Interactive Mac gameplay remains unverified. Do not disable system security protections.
- **Desktop** — Choose the IWAD in the game or drop it onto the file picker. An adjacent DOOM2.WAD is also detected on startup. A command line alternative is `./Glutkern.x86_64 -- --wad "/path/to/DOOM2.WAD"`. The optional old local graphics pack is unnecessary.
- **Web · experimental** — Run `python3 -m http.server 8080 --bind 127.0.0.1` in the extracted folder containing index.html. Open `http://127.0.0.1:8080/`. Keep the WAD outside the served tree, choose it with **Choose file**, then select **Load game**. The browser reads up to 32 MiB locally into the engine's virtual filesystem. Choose it again on reload. Saves and language depend on storage for that browser origin. No server upload or PWA installation is required. Use WebGL2 and WebAssembly. Use the separate A54-based Web package: it corrects framebuffer and pointer-lock issues in a WebKitGTK software-rendered test. Click the canvas to capture the mouse; Escape pauses. Physical mobile and Chromium testing remain incomplete.

## Play

English is the default for new profiles. Use X on the keyboard in the main menu or the language control to choose German. Existing explicit preferences are respected. **Play Modes** has five entries, Classic, Campaign, Endless, DOOM II Remake and Night Train. **Combat Lab** is an additional home-menu action once DOOM2.WAD is loaded. Select the lab and press F5 to run a preset. Individual maps and extras remain separate. The Core package contains five regular game modes plus Combat Lab. Hell on Earth is a separate work-in-progress module requiring the player’s own Eternal installation; the browser package does not include it.

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Jump / dash | Space / Shift | A / B |
| Fire | Left mouse | Right trigger |
| Melee / second slot | F or X / Q | R3 / X |
| Flame Belch | E | Y |
| Shield or mod toggle | M or middle mouse | L3 |
| Weapon wheel | Tab | Right bumper |
| Pause | Escape | Start |

Use the in-game controls menu for custom mappings. Keep the supplied data and executable together. No soundtrack is included. Music preferences may remain visible for compatibility. Local IWAD effects and procedural game cues can still work. Some imported effects, including the dedicated Perfect Dodge sound, are absent. Two roles use different visuals and some surfaces, gloves, shields, icon and font differ from the earlier private test. The logic and save schema were retained.

## Contributor workflow

Start with the separate source archive. Read ORIGINS.tsv, FRAMES.tsv and THIRD_PARTY.md. Use official Godot 4.8 stable (6b1d9928d) and matching templates. Open game/project.godot and run the main scene. From the source root, `python3 -B tools/build.py /absolute/path/to/new-output` checks the sealed source, imports a fresh temporary copy, exports all four targets and audits their resource lists. The output folder must be new and outside the source. The build tool produces private test folders only. Preserve the accompanying notices and keep Web helpers beside index.html. The PCKs themselves are self-contained aside from the user's IWAD and optional local pack.

Only make edits in an independent branch after verifying the original manifest. A changed input requires a new reviewed manifest. Do not copy caches, private paths, test logs, saved profiles or commercial data into the tree. The QA archive records exact candidate hashes. Timestamps, generated IDs, ordering and platform signing can differ between rebuilds. No bitwise guarantee for independently generated binaries.
