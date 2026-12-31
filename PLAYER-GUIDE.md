# Glutkern 7.1 | Player guide

## Choose the right package

| Goal | Use | Bring |
|---|---|---|
| Play the five Core modes or train | Glutkern 7.1 desktop or Web preview | Your uncompressed commercial DOOM2.WAD |
| Play Hell on Earth (work in progress) | Separate native local-import preview, pending final release verification | That IWAD, your local Steam installation of DOOM Eternal, Proton and space for the import |

The desktop and Web Core preview are separate from the optional Hell on Earth import. Do not copy the Web or Core pack over the Eternal pack. The full commercial WAD and Eternal installation are never supplied by this project.

### Core 7.1

Extract to a new folder. On Windows run Glutkern.exe. On Linux run ./Glutkern.x86_64. Keep Glutkern.pck beside either executable. On macOS unpack the inner Glutkern.zip with Archive Utility and keep the app together. Windows is unsigned and the Mac build is ad hoc. Respect operating system warnings. On Deck start with Desktop Mode. On a PC with driver trouble try the Linux option `--rendering-method gl_compatibility`.

Select or drop your own DOOM2.WAD in the desktop picker. A file next to the executable also works. The tested IWAD has 32 maps. For Web, use a WebGL2 and WebAssembly browser. For local testing run `python3 -m http.server 8080 --bind 127.0.0.1` in the extracted Web preview directory and open http://127.0.0.1:8080/. Keep the WAD outside it. Choose file, then Load game. The 32 MiB browser limit applies. Select it again on reload. Click the game for mouse capture. Site storage holds browser preferences and saves. No Hell on Earth on Web and effects are reduced.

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

### Hell on Earth local-import preview (work in progress)

The following requirements and controls were established for the existing 6.9.4 branch. An updated public-compatible package is being verified; follow its own start instructions if they differ. Steam App 782330, build **25216728**, local Proton and the installed game’s own decoder are required for a fresh import. Keep 10 GiB free for setup and at least 3 GiB free when generating the optional prologue. Its WAD check requires exactly SHA-256 `5e701c806a8d3a03700f7fef97b7ad62d0aed50fd240dfac26cdf39ac3d0a8d5`. Check locally with `sha256sum DOOM2.WAD`. Other revisions may fail.

1. Preserve the previous folder and saves. Extract the complete separate authorized preview ZIP with Ark onto a Linux filesystem. Open Glutkern-6.9.4 in Desktop Mode and run Glutkern-Eternal-Pruefer. Do not launch bin/Glutkern directly. The menu may start in German. Select the local WAD if prompted or put it in Downloads.
2. Select **Neues Spiel · Prolog (Vorschau)** for the optional import or **Ohne Prolog · CP01** for mission entry. An unavailable prologue may fall back to CP01. Continue loads the last recognized checkpoint. Do not move the validated cache. Start pauses, B or Esc skips the intro. Release the buttons after skipping.
3. For Gaming Mode add the launcher as a non-Steam game and set Start In to its containing folder. Use native Linux for this launcher. Proton is used internally for local import. A confirms, B goes back, Start or Esc pauses during play. Use this branch’s own equipment and settings. F3 or D-pad left toggles Slayer presentation in supported shots. F4 or D-pad right toggles Khan in the finale.
4. The 14 section tests leave the active run and do not write ordinary progress. The optional Fortress preview requires the extra import and normal completion through the Citadel. It is not a full second campaign. Back out by restoring the previous Steam target and working folder. The 6.9.4 profile uses glutkern-694-p63, separate from Core.

## Bug reports

Report the exact package, OS, browser or renderer, input method, selected mode, last working checkpoint, expected result and minimal steps. Include whether this was a clean profile or reused cache and any short error code. Remove account names, paths and tokens. Never attach WADs, game data, cache files, full logs or private builds. Physical Deck, Mac, Windows and individual browser results must be reported separately.
