# Glutkern 7.1 | Player guide

## Choose the right package

| Goal | Use | Bring |
|---|---|---|
| Play the five Core modes or train | Glutkern 7.1 desktop or Web preview | Your uncompressed commercial DOOM2.WAD |
| Hell on Earth demake | Not included in this release; planned separate preview | Your own DOOM Eternal installation when the module becomes available |

The desktop and Web Core preview do not include the Hell on Earth import. The full commercial WAD and Eternal installation are never supplied by this project.

### Core 7.1

Extract to a new folder. On Windows run Glutkern.exe. On Linux run ./Glutkern.x86_64. Keep Glutkern.pck beside either executable. On macOS unpack the inner Glutkern.zip with Archive Utility and keep the app together. Windows is unsigned and the Mac build is ad hoc. Respect operating system warnings. On Deck start with Desktop Mode. On a PC with driver trouble try the Linux option `--rendering-method gl_compatibility`.

Select or drop your own DOOM2.WAD in the desktop picker. A file next to the executable also works. The tested IWAD has 32 maps. For Web, use a WebGL2 and WebAssembly browser at https://pixel6slayer.github.io/glutkern/. For local testing run `python3 -m http.server 8080 --bind 127.0.0.1` in the extracted Web preview directory and open http://127.0.0.1:8080/. Keep the WAD outside it. Choose file, then Load game. The 32 MiB browser limit applies. Select it again on reload. Click the game for mouse capture. Site storage holds browser preferences and saves. No Hell on Earth on Web and effects are reduced.

New Core profiles start in English. Use X on the main menu or the language button for German. Back up existing 7.1 profiles before testing. Play Modes contains Classic, Campaign, Endless, DOOM II Remake and Night Train. Combat Lab is separate on Home after WAD selection. F5 runs a preset. Maps & Extras is another home entry.

| Core action | Keyboard / mouse | Controller |
|---|---|---|
| Move and look | WASD and mouse | Sticks |
| Jump / dash | Space / Shift | A / B |
| Fire / wheel | Left click / Tab | RT / RB |
| Melee / second slot | F or X / Q | R3 / X |
| Flame Belch / shield-mod switch | E / M or middle click | Y / L3 |
| Pause | Esc | Start |

Use the in-game binding list for remaps. No soundtrack. Some effects and graphics differ from earlier tests. The six credited roles use Hab4n’s Ordealland 1.3.3 sprite subset. DRON and CANT use local IWAD art. See THIRD_PARTY.md and FRAMES.tsv in the respective Core packages.

### Hell on Earth (future preview)

The Eternal demake is not available in this release. Its separate local importer and mission preview are still being verified. The intended workflow requires your own supported Steam installation of DOOM Eternal and DOOM2.WAD; no game data is provided. Follow the separate release and its own documentation once available.

## Bug reports

Report the exact package, OS, browser or renderer, input method, selected mode, last working checkpoint, expected result and minimal steps. Include whether this was a clean profile or reused cache and any short error code. Remove account names, paths and tokens. Never attach WADs, game data, cache files, full logs or private builds. Physical Deck, Mac, Windows and individual browser results must be reported separately.
