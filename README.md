# Glutkern 7.1 — Developer Preview

**Classic DOOM meets modern combat in an HD-2D first-person shooter.** Glutkern is an independent fan project built in Godot, with pixel-art enemies and modern lighting, movement and combat.

## Play

- **[Desktop downloads](https://github.com/pixel6slayer/glutkern/releases)** — Windows x64, Linux x64 (including experimental Steam Deck support), macOS universal.
- **[Browser preview](https://pixel6slayer.github.io/glutkern/)** — experimental WebGL2 version, with reduced graphics effects.
- **[Player guide](PLAYER-GUIDE.md)** — installation, controls and troubleshooting.

Bring your own legally obtained, uncompressed **DOOM2.WAD**. Commercial game files are not included. Extract the desktop archive, start Glutkern and select your WAD. In the browser choose your WAD locally and select Load game. English is the default for new profiles; German is available.

## What's in this preview

- DOOM II Remake, Classic, Campaign, Endless (roguelike), Night Train and a separate Combat Lab.
- Fast movement, glory kills, weapon mods, destructible demon parts and weak points, melee, shield parries and runes across the appropriate Core modes.
- Pixel-art sprites in 3D environments, with advanced effects on native graphics backends.

**DOOM Eternal: Hell on Earth demake is a separate work in progress, not part of this release.** Our goal is an optional HD-2D module using the player's own local Eternal installation, with Eternal-specific gameplay. It will be released separately once the local importer and redistribution scope are verified. No Eternal data or importer package is supplied here.

This is an early developer preview, not a finished game. Native Linux gameplay and WebKitGTK browser gameplay were checked; physical Steam Deck, Windows, interactive Mac and broad mobile/browser compatibility still need community testing. The Mac app is ad hoc signed, not notarized. The Windows build is unsigned. No soundtrack is included. Web effects are reduced. Back up your existing saves.

## Help develop Glutkern

We welcome testers, Godot developers, pixel artists and level designers.

- [Contributor guide](CONTRIBUTING.md) — source layout, build instructions, test checklist and asset provenance.
- [Core start and build details](docs/CORE-START.md)
- [Source project](core/game/project.godot) — Godot 4.8 stable; build scripts in `core/tools/`.
- [Report an issue](https://github.com/pixel6slayer/glutkern/issues) — share platform, mode, version, reproduction steps and expected behavior. Never attach commercial game data, private saves, caches or unredacted logs.

## Credits and licensing

Original Glutkern software is available under [MIT](LICENSE-MIT.txt), within the [license scope](LICENSE-SCOPE.md). Third-party code and artwork keep their own terms. See [third-party credits](core/THIRD_PARTY.md), [asset origins](core/ORIGINS.tsv) and [frame attribution](core/FRAMES.tsv), including the credited subset of Hab4n's Ordealland 1.3.3 sprites.

Glutkern is an unofficial fan project, not affiliated with or endorsed by id Software or Bethesda. DOOM names, characters, trademarks and commercial game content belong to their respective owners. No license to those materials is granted.
