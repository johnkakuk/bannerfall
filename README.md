# bannerfall

## Overworld MVP

Import project.godot in Godot 4.3+ and run the main scene. Hold WASD to move the tantō freely, including diagonally. The view scrolls vertically near its edges. Q/E scroll faster. Hold Space for 4× game speed, including during travel. Release it to return to normal speed. Release near a location to settle on it. Press J once to travel to the selected location. The roads stay static as you browse and travel. The tantō rises and strikes the destination before the avatar sets out. K returns the caret to the avatar while browsing. The retainer faces eight directions and follows each curve at a steady speed, with a short stop at intermediate towns. Each completed road costs one day. The summer region stays green regardless of date.

The painted 640×1440 Japan map scrolls vertically behind a fixed 640×360 view. Its 28 stops include seven towns, four each of forests, mountains, plains and rivers, and five unmarked blue dots. All are travel destinations. Dashed blue crossings connect islands. See the development notes for sprite sizes and map generation.

Audio uses an original 24-second sketch. The starter selection is [Parks of Kyoto by Sight of Wonders](https://www.epidemicsound.com/music/tracks/a31f4d05-1ab7-3915-92ed-d69b460ad449/). No Epidemic Sound audio is distributed. A local audio/overworld.ogg overrides the sketch automatically after editor import. It is ignored by Git. Confirm distribution rights before exporting a build containing that override.

## Verification

Run from the repository root with Godot 4 on PATH.

    python3 tests/check.py
    godot --headless --editor --import
    godot --headless --script tests/travel_test.gd
    godot --headless --quit-after 120

Manual smoke test: move southeast from Kyoto to highlight Iga, return with K, and verify the date remains June 1. Select Iga again and press J once. The avatar should stop in Iga on June 3. Repeat in reverse and check arrival audio.

## Project notes

[Contributor instructions](AGENTS.md) · [Game design](docs/GAME_DESIGN.md) · [Development and verification](docs/DEVELOPMENT.md)
