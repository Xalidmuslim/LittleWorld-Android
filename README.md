# Маленький мир 0.4.0 — release candidate
Godot 4.4.1 Compatibility. Android ARM64. No network, ads, accounts, music, or analytics.
All eight previous play zones and guided tasks remain. Free play now includes actual 3D drag/snap sorting and puzzles, matched cards, fruit collection, individual animal models with blinking/tail motion, lamp lighting, cabinet and sink interactions, and pet feeding/sleeping states. Original procedural assets are retained and refined. 
## Data
The new stable package is com.littleworld.kids.world. Previous previews use different package names and lost temporary signing keys; they must remain installed if their data matters. The new package keeps compatible progress.cfg, drawing.png and gallery formats and supports parent-gated ZIP export/import. Import validates entries and dimensions, preserves existing gallery images and takes progress/settings from the selected backup. Android file picker is not device-tested. 
## Signing
CI builds a temporary debug artifact if a persistent secret is absent. Never commit signing keys. For persistent CI signing, set LITTLEWORLD_SIGNING_KEY_B64 and LITTLEWORLD_SIGNING_PASSWORD from the same private keystore used for offline signing (alias littleworld). The final distributable APK may be re-signed locally with Android apksigner and independently verified. Keep the private key in a secure backup. Future releases must use the same key and stable package name. 
## Verification
Content tests, smoke, v2/v3/v4 regression tests, screenshot and injected pointer tests, Android export and signature verification. Linux software-rendering timings are not Android measurements. Device verification is still required.
