# Glutkern | Contributor guide

The original Glutkern code is licensed under MIT within the scope in LICENSE-SCOPE.md. Third-party assets and commercial game data are not included in that license. Work from an independent copy and isolated save profile.

## Core and Web

Core uses Godot 4.8 stable 6b1d9928d. The source project is core/game/project.godot. The hangar owns menus and session state. doom_wad.gd reads the local IWAD, actors41.gd mounts the selected sprite set, wardrobe52.gd provides display aliases, combat.gd owns play, and silence.gd supplies the inactive music interface. Keep core/web/ beside core/game/. See core/ORIGINS.tsv, core/FRAMES.tsv, core/THIRD_PARTY.md and core/GODOT-NOTICES.txt.

1. Clone the repository or extract the Core Source ZIP preserving Unix modes. Its release-candidate SHA-256 is `91457117f4ab1532a5dcf07fefb5e63cba62abf6f1c7e4b6808d38b6020e4365`. Enter the `core/` directory. Use Python 3.12, Godot on PATH and matching official 4.8.stable export templates in the Godot data directory. Compare tools/templates.tsv.
2. Run `python3 -IB tools/build.py --check` from the clean source root. Run `python3 -IB tools/build.py /absolute/new-output` with a nonexistent destination outside the source. It imports a temporary copy and exports and audits Windows x64, Linux x64, macOS universal and Web single-thread. Review the generated PCK and runtime lists. For development open a second copy, isolate saves and launch the main scene. Reseal reviewed changes separately.
3. The separately tested Web preview archive has SHA-256 `2eb811601b8a0a05d6fbb99301ac1ec7405d15f297262e77f41764504f374a2a`. It retains the A54 PCK/WASM/runtime. A54's pinned post-export compatibility patch is preserved in `patches/web-a54/`. The matching historical baseline hashes are in its QA.md. Recheck the runtime adapter against each newly exported Godot build. Never apply it to a desktop package.
4. Prior evidence covers Core Linux play and map parsing, A54 WebKitGTK software gameplay, mouse capture and pause. Synthetic touch and controller input had separate coverage. Physical Steam Deck play, Windows play, interactive Mac play and broad browser coverage are not yet certified.

## Eternal integration (work in progress)

The existing Hell on Earth preview is a separate native local-import workflow. It uses a launcher and Python import components to generate a versioned cache from the player's own local supported Steam Eternal installation and DOOM2.WAD. The Core game does not read or package Eternal caches, and the Web preview does not run that importer. The full playable prior build and its source setup are being checked for a rights-conscious release. Do not commit commercial game files, imported meshes, extracted route data, generated caches, protected dialogue, music, or proprietary decoders. Use synthetic fixtures for importer changes and local licensed installations for optional integration tests. See PLAYER-GUIDE.md for player requirements and the eventual separate Eternal package for its concrete build and compatibility instructions.

## How to contribute

1. Open a focused issue first if work overlaps with active development. State the tested version, expected behavior, and reproduction steps. For feature proposals explain the player-facing goal.
2. Fork or create a branch. Keep each change small, preserve existing game modes and profile compatibility, and include tests. For Godot scripts distinguish general reusable engine code from mode-specific gameplay rules.
3. Test changes with your own legally obtained game data. Use the combat lab and reproducible test scenes. Include real measured evidence; do not claim hardware verification from synthetic tests.
4. Keep third-party assets isolated with source, author, license/permission, exact version, and hashes. Do not redistribute commercial assets even if you own the game. Do not use proprietary audio or reconstruct protected music.
5. Open a pull request with a clear change summary, operating systems tested, before/after evidence for graphics or performance, known limitations, and any dependencies. Avoid unrelated formatting changes or private logs. No user WADs, save files, tokens, private paths, or game cache archives in issues or PRs.

## Testing checklist

- Fresh profile and existing profile migration kept separate; launch and exit, English/German settings, mode selection, WAD picker, keyboard/mouse/controller as applicable.
- Core: representative Doom II map, Endless arena, Combat Lab, shield/no-shield, parry, melee, weak points and missing asset fallback.
- Web: local WAD read, progress indication, keyboard start, canvas click pointer capture, pause/resume; test reduced-effects behavior and clean browser storage. Browser does not include Hell on Earth.
- Eternal: new local import, warm cache validation, failure/unsupported build handling, cancel, checkpoint, mission traversal, cutscene skip and resume. Distinguish real tests on supported installed game data from synthetic fixtures.

## Reporting security and privacy issues

Do not post credentials, unredacted logs or other sensitive material in public issues. Report the affected component and minimal non-sensitive reproduction first. Do not transmit proprietary game data or local caches.
