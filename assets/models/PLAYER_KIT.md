# Voxel Dawn · Player kit

![Six model previews from source cubes, approximate projection](preview.png)

Open the six free-format .bbmodel files in Blockbench. The preview is a projection of the source cubes. Use Studio to judge lighting, clipping and final proportions. One stud equals four grid units. Forward is −Z.

Run `lune run tools/buildKit.luau` from the repository root after editing. This minimal converter expects axis-aligned cubes, north-face palette colors from dawn32.png and one Body or Root per model. Keep the palette in the converter synchronized with the PNG. Preserve WeaponMount on heroes and Muzzle on guns and Sentry. The brightly marked sockets are hidden at runtime except on Sentry. Commit the new PlayerKit.rbxm with the source.

Rojo includes the kit in Shared/Assets. At server startup EnsureFolders copies missing models into ReplicatedStorage/Assets. An existing Studio import with the same ID takes priority. A play session does not persist these copies back to the place.

The 28px tiles in player_icons.png are HP, Damage, Boost, Split, Blast, Marksman, Engineer, MechGunner. The HUD draws the corresponding pixels natively and hides icons when space is tight.

The two original mono WAV effects in assets/sfx are local shooter cues. Upload them to the experience owner and fill in the IDs in PlayerAudio.luau to enable playback. Blank IDs are silent. Hit confirmation stays with package A.

## Rig regression check (#28)

The exporter stores each moving part's root-relative transform in Weld.C0 with identity C1, including sockets. Regenerate the binary when changing the cubes. External character and gun attachments stay dynamic.

Run `lune run tests/playerKit.luau` and repeat with a Rojo-built place as the first argument. These checks inspect serialized joints. For the physics check, use a fresh Studio Play session with the bundled models. Paste `tools/checkPlayerKitStudio.luau` in each client's Command Bar after both characters load. Repeat after class selection, swapping guns and respawning. Stand still during each sample. Capture Output and a 1x screenshot on both clients. The temporary clones should retain 46/46/47 hero positions and 24/26 gun positions after 0.12 s with drift under 0.001 stud. Existing custom imports may have different joints.
