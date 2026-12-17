# Маленький мир 0.8.0 — motion and rendering candidate
Android ARM64, Godot 4.4.1 Compatibility. Stable application ID com.littleworld.kids.world. No advertisements, music, Internet or accounts. Keep the 0.4.0 persistent signing key and data formats.
## Art direction
Original matte clay/toy world: cream, sage, muted rose, warm wood, pale blue. Large readable silhouettes, soft bevels, rounded eyes and cheeks, low visual noise. 28 authored GLB assets generated in Blender from shaped mesh profiles. UV coordinates and matte PBR base materials; named animated character parts plus two-bone weighted torso skins and an imported looping breathing animation. Procedural artist-authored meshes, not hand-sculpted characters or full-body locomotion rigs. The house, farm, orchard, pet, craft props and map reuse these assets. Older guided-task icons remain to preserve proven interactions. 
## Pipeline
`blender --background --factory-startup --python-exit-code 1 --python art/build_models.py` generates art_assets. CI tests geometry, UVs, budget and named character nodes; Godot tests imported instances in all eight free scenes plus previous regressions and screenshot/pointer tests. The generated GLBs are separate build artifacts. Do not edit generated files by hand: update the art source. Linux software-rendering timings are not Android measurements.
## Data and signature
Unchanged package name, progress, drawings, gallery and ZIP backup. Final distribution APK must be signed with the same RSA-3072 key as 0.4.0; CI may use a temporary key unless secrets configured. Do not install temporary CI APK over the persistent-signed version. Never commit private signing keys.

## V6 environment pass
Distinct free-play sets, no duplicate background animals, modeled cabinet with hinged door, wicker basket, bed, shelf, window, sofa, fence, flowers and rugs. Geometry, skin weights, animation and 8-scene runtime tests gate the build. Guided activity layout remains stable. Physical-device performance and subjective professional visual quality still require review.

## V7 visual pass
Matte textured wooden surfaces, 6-bone torso/limb skinning, larger eyes, distinct zone surfaces, closer camera, curved map paths, panel-backed headers/footers. Blender merges static geometry by parent/material while keeping animated joints and recolorable surfaces independent. Tests gate mesh budgets and map draw calls. This is still original programmatically authored game art; full-body authored locomotion and physical device verification remain outstanding.

## V8 motion and render pass
Five distinct runtime animation clips generated from the existing six-bone imported rig, selected by actual root movement and gameplay state. Blended movement, joy, idle, feeding and sleeping. Map uses local soft contact shadow textures instead of a dynamic shadow pass; free-play shadow settings unchanged. Continuous viewport rendering remains enabled. Compare timings under the same Linux renderer; no Android FPS claim. Original package and signing requirements unchanged.
