# Маленький мир 0.5.0 — art pipeline preview
Android ARM64, Godot 4.4.1 Compatibility. Stable application ID com.littleworld.kids.world. No advertisements, music, Internet or accounts. Keep the 0.4.0 persistent signing key and data formats.
## Art direction
Original matte clay/toy world: cream, sage, muted rose, warm wood, pale blue. Large readable silhouettes, soft bevels, rounded eyes and cheeks, low visual noise. 17 authored GLB assets generated in Blender from shaped mesh profiles. UV coordinates and matte PBR base materials; animated character node hierarchies. Not a manually sculpted studio character pipeline or skeletal skinning. The house, farm, orchard, pet, craft props and map reuse these assets. Older guided-task icons remain to preserve proven interactions. 
## Pipeline
`blender --background --factory-startup --python-exit-code 1 --python art/build_models.py` generates art_assets. CI tests geometry, UVs, budget and named character nodes; Godot tests imported instances in all eight free scenes plus previous regressions and screenshot/pointer tests. The generated GLBs are separate build artifacts. Do not edit generated files by hand: update the art source. Linux software-rendering timings are not Android measurements.
## Data and signature
Unchanged package name, progress, drawings, gallery and ZIP backup. Final distribution APK must be signed with the same RSA-3072 key as 0.4.0; CI may use a temporary key unless secrets configured. Do not install temporary CI APK over the persistent-signed version. Never commit private signing keys.
