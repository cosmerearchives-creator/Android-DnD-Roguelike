# Batch 1 verification, head fits, and Android asset audit

## Shared level-one spellcasting

The v0.3.265 foundation is already implemented and shipped in the v0.3.273 baseline. Keep the existing shared cast validation, action timing, attack/save math, targeting, slots, concentration, rests, ritual handling, and equipment checks. Wizard and War Cleric use those paths. The current scope and deferred Spare the Dying are documented in spellcasting-v0.3.265.md. Remaining classes, pact-specific gameplay, and racial abilities follow their approved later batches. The expanded Batch 1 approval was incorporated from origin/main before integrating the following first increment.

## Expanded Batch 1, first increment

- Detect Magic rituals are explicitly confirmed outside combat and advance the world clock by ten minutes and one action. They spend no first-level slot. Wizards can ritual cast the spell from their spellbook, while Clerics must prepare it. A brief cast uses the existing authored self-cast animation and the shared concentration interruption path.
- The post-rest preparation menu shows capacity and always-prepared domain spells. Keeping the same choices takes no time. A changed level-one list advances the clock by one minute per selectable prepared spell and closes the preparation window.
- Unexpired Grease areas save world position, remaining duration and the caster save DC. Fog Cloud retains its existing concentration save and now gates its mesh by the same streamed-chunk visibility rule as Grease. Saved areas still expire and affect creatures independently of marker visibility.

Locally validated in shared casting regressions on desktop and simulated Android. Remaining Batch 1 work includes the full component/equipped-focus rules, extended non-ritual casting, shared target and friendly-fire previews, spellbook and hotbar, general reaction priority controls, and the higher-slot selection interface. Companion and environmental interactions retain their approved dependency status. No later batch started.

2014 references: [Spellcasting rules](https://www.dndbeyond.com/sources/dnd/basic-rules-2014/spellcasting) and [Class preparation and rituals](https://www.dndbeyond.com/sources/dnd/basic-rules-2014/classes).

## Saving a head fit

In Appearance > Heads, name a fit and select Save Fit. Pick a fit from that head's list and select Load Fit. The saved values are XYZ position, XYZ rotation, and head scale. The key is the mounted head asset path, so Human and Aasimar can share the same male or female Human head fit. Other assets have separate lists. Saving a name again updates that fit. Loading is explicit. Fits are stored in the existing appearance config and included by the existing alignment profile transfer.

## Asset audit

Ranked by runtime use, source image dimensions, and triangle counts. The estimates below describe decoded RGBA8 surfaces. Mipmapped estimates add roughly one third. This is a screening calculation. Allocated Android GPU memory depends on the imported texture channel formats, driver, overlap and residency, and sharing across instances.

| Priority | Source asset | Evidence and investigation |
| --- | --- | --- |
| Forest startup | Male hostile body | 31,277 triangles, four 4096² maps, about 341 MiB at RGBA8 with full mips. The forest prefetches the original male and female hostile bodies, and the arena also uses them. Check pack/texture residency and how long both scene resources stay retained. Instances can share the textures. |
| Forest startup | Weapon animation donor | The animation donor includes a 31,238-triangle body and three 2048² images. Its decoded texture ceiling is about 64 MiB with full mips even though its model is never drawn in a normal forest entry. Consider a separately derived runtime animation resource that keeps every authored track and full rig mapping. |
| Selected player appearance | Male quad body, braid and wavy hair | Male quad body has 28,216 triangles and two 4096² maps. Its sampled imports use lossless texture compression and have mipmaps disabled, giving a 128 MiB RGBA8 ceiling before possible format/channel savings. The female quad body's two imported maps are 2048² with mips disabled, about 32 MiB at RGBA8. Braid and wavy each have 16,000 triangles, two 4096² and two 2048² maps. Each is about 213 MiB at RGBA8 with mips. Profile a bald and a haired character separately. |
| Selected weapons and loot | Dagger variant 2, rapier variant 1, greataxe variant 3 | About 225k, 176k and 682k triangles, respectively. Their atlases include 4096² maps. Prioritize variants that appear on nearby enemies or as loot, and check whether inventory inspection retains assets after it closes. Use a separate approved low-detail runtime variant if profiling justifies it. |
| Repeated forest detail | Ground cover groups | Four GLBs, roughly 170.7 MiB combined at RGBA8 with mips. Instances share textures and the forest already stages streaming. Measure overlapping group loads and residency by quality preset. |
| Creator appearance | Textured heads | All 24 inspected heads are about 3.1k triangles. Three 2048² maps on many heads account for about 64 MiB per loaded set at RGBA8 with mips. Prioritize resource residency during repeated race switches over reducing triangles. |
| Dormant or rarely viewed | Removed tavern and legacy fitting bodies | The tavern asset is 775,506 triangles and includes two 4096² maps, but normal forest generation does not place it. Legacy fitting bodies can have large maps and high counts. They have lower priority while they remain outside the normal forest path. |

No texture quality, resolution, source model, skeleton, or import settings changed. The audit identifies candidates, not a confirmed cause of handset crashes. Measure process memory and frame times over cold forest entry, then repeat with one asset exposure varied at a time on the Galaxy A15 5G, starting with the hostile rigs and donor assets.


## v0.3.275 hostile roster update

Follow-up for v0.3.275: the male hostile body was removed from forest and arena spawns at the user's request pending replacement. Desktop OpenGL readback of current imports measured 256 MiB for the four male hostile maps, 96 MiB for the male player body, 24 MiB for the female player body, and 48 MiB each for the weapon animation donor and sampled female Human head. Those are decoded desktop image payloads. Galaxy A15 residency and frame times remain unmeasured.
