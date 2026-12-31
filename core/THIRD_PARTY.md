# Glutkern Core 7.1 · Developer Preview

**Scope of permissions.** See LICENSE-SCOPE.md for the MIT license covering our own software implementation. No blanket permission to redistribute third-party designs, trademarks, characters, maps or commercial game data is asserted. Technical provenance alone does not establish a right to publish.

## Credited sprite subset

Marauder, Doom Hunter, Whiplash, Prowler, Gargoyle and Mechazombie sprite art by **Hab4n**, from **Ordealland v1.3.3**, [PlanetZDoom asset 253](https://planetzdoom.com/assets/253/ordealland-v1-3-monster-pack). The supplied PlanetZDoom capture identifies category Sprites, version 1.3.3, update December 18, 2026 and the reuse statement **“Free to reuse with credit”**. The supplied archive credits list exceptions, then attribute the rest to Hab4n. Attribution here relies on that statement and exclusion of all listed exceptions. No new permission for third-party IP is inferred. The live listing could not be independently retrieved. Retain the author, source link and reuse statement with any candidate. This art remains a separate third-party component.

| Directory | Keys in the archive | Images | Core views |
|---|---|---:|---|
| marauder | MARA | 145 | WARD |
| doomhunter | HUN1, HUN2, HUNT | 292 | HSHD, HUNT, PILT |
| whiplash | WHIP | 99 | WHIP |
| prowler | PROW, WARP | 89 | PROW and associated effect |
| gargoyle | GRGL | 97 | GRGL |
| mechazombie | MEZB | 86 | MEZB |

The separate `third_party/hab4n/sprites.gks` holds only these 808 PNG payloads with their offsets. Each is byte-identical to both the named archive member and its counterpart in the old private 7.1 bank, including its grAb pivot. FRAMES.tsv records individual source paths, SHA-256, CRC32 and offsets. All non-allowlisted groups were excluded, including the separately attributed battle rifle, chaingun, Shadow, Vassago, centipede, mercenary, Security, grenade launcher, Gauss cannon, ammo art and Hellion. No PK3 scripts, levels, sounds, music, textures or executable code are included.

The other 170 former images, DRON and CANT, came from an independent bake using two unverified input pictures. They are excluded. Local IWAD graphics are used for their visual slots. If the selected set is missing or damaged, all eight roles use local IWAD references. A previously acquired compatible user-owned private pack can still be read from the profile if present and verified. That legacy pack is outside this delivery.

## Runtime and data

- Godot Engine 4.8 stable, official export templates. See GODOT-NOTICES.txt for the MIT licence, authors and component-specific notices. Engine terms apply to the engine and its components. Generated web audio worklets are generic engine support code and contain no soundtrack.
- DOOM II and the required IWAD belong to their respective rights holders. This is an unofficial fan-made compatibility project. The owner selects a lawfully acquired copy locally. No IWAD, commercial installation, downloaded game data or runtime cache accompanies this package.
- Original Glutkern software is made available under MIT within the scope defined in LICENSE-SCOPE.md. Other material retains its applicable rights. A52 generated assets, materials and replacement drawings are identified per file in ORIGINS.tsv in the source kit. Exact generation does not clear underlying designs. The earlier typeface is excluded. The engine provides the fallback font.
- The historical provenance register distinguishes file identity from licensing. The credited assets retain their separate terms; no license to underlying game characters, trademarks or game data is granted by the project. This is a developer preview, not a guarantee of certification or third-party rights clearance.
