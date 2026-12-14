# bannerfall

## Overworld MVP

Import project.godot in Godot 4.3+ and run the main scene. WASD selects adjacent towns. J previews a journey and J again departs. K cancels the prompt or returns the cursor to your current town. Starting in Kyoto, press A, D, D to preview Osaka → Nara → Iga selections. The actual route travels two roads from Kyoto by shortest path. Travel follows each curve at a steady speed, with a short stop at intermediate towns. Each completed road costs one day. The summer region stays green regardless of date.

The schematic Kansai map uses 640×360 art at 2× scale. Replace art/summer.png (640×360), individual town icons (48×48, ground anchor 24,39), or samurai.png (four horizontal 24×32 frames, first idle). Keep filenames and dimensions. Roads and town coordinates live in travel.gd. The optional Python scripts regenerate placeholders from their respective directories and overwrite edited assets.

Audio uses an original 24-second sketch. The starter selection is [Parks of Kyoto by Sight of Wonders](https://www.epidemicsound.com/music/tracks/a31f4d05-1ab7-3915-92ed-d69b460ad449/). No Epidemic Sound audio is distributed. A local audio/overworld.ogg overrides the sketch automatically after editor import. It is ignored by Git. Confirm distribution rights before exporting a build containing that override.

## Verification

Run from the repository root with Godot 4 on PATH.

    python3 tests/check.py
    godot --headless --editor --import
    godot --headless --script tests/travel_test.gd
    godot --headless --quit-after 120

Manual smoke test: select Iga from Kyoto via Ōtsu (D, D), cancel with J, K, and verify the date remains June 1. Confirm with J twice. The avatar should stop in Iga on June 3. Repeat in reverse and check arrival audio.

## Project notes

[Contributor instructions](AGENTS.md) · [Game design](docs/GAME_DESIGN.md) · [Development and verification](docs/DEVELOPMENT.md)
