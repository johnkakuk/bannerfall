# Bannerfall

A keyboard-driven tactical RPG in Godot 4.3. The playable campaign follows Ren from a tavern brawl in Kyoto to independent command at Fuji.

## Play

From the repository root on macOS, launch the campaign directly.

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path . -- --campaign
```

Without `--campaign` the game opens on the combat test roster. C starts the story, K goes to the map and Return opens formation. Q/E toggles the quick win and defeat scenarios. F9 loads your quicksave from any screen.

| Screen | Controls |
| --- | --- |
| Anywhere | Hold Space for 4× speed. F5 replaces the single quicksave. F9 loads it. |
| Dialogue | J reveals the line or advances. |
| Travel | WASD moves the caret. Q/E scrolls. J travels. K returns to the party. |
| Orders | Shift after joining the house, or Shift in the ledger. Locate the objective or a nearby town, check a dispatch or call out rivals. |
| Town | P opens the pub. A/D changes tabs. W/S selects. J confirms. K cancels. O opens the outfitter at your location. |
| Ledger | Return opens the roster. Q/E changes tabs. A/D switches retainers. W/S browses. J applies. K closes. |
| Deployment | J toggles retainers. Return enters formation. J picks, places and confirms facing. Return starts combat. |
| Combat | W/S chooses a command. WASD moves or aims. Q/E cycles targets. J confirms. K steps back. |
| Recap | Q/E inspects recruit and retainer details. J/K returns to the summary. On the summary, J accepts and K declines a recruit. |

**First commission.** At dawn in Kyoto, press P and select Borrowed crest. Confirm twice and leave with K. Shift → Objective → J centers the map on Iga. J travels there. Press J again at the gold pennant to deploy. Defeat the leader marked with a gold diamond. The other commissions and patrols remain available for training.

## Development roadmap

**Current build — Milestone 4 is playable on `dev`.** Ren can earn the rank of Captain and lead six retainers into the northern territories. The next playtest should cover the full climb to Captain, both with early grinding and with a party following the story directly.

| Milestone | Status | What the player can do |
| --- | --- | --- |
| 1. Overworld travel | Playable | Navigate 28 locations, follow roads, advance the calendar and encounter rival patrols. |
| 2. Tactical combat | Playable | Choose a team, arrange formation and facing, fight on regional maps and review the outcome. |
| 3. House development | Playable | Recruit and train retainers across 13 jobs, master abilities, combine skills, invest House Points and manage recovery. |
| 4. Retainer to Captain | Playtesting | Join the house, take pub commissions, dispatch retainers, trade supplies, found schools, claim territory and earn independent command. |
| 5. Succession | Planned | Inherit the existing house when the lord dies. Keep its roster, territory and progress while securing the loyalty of divided retainers. |
| 6. Unification | Planned | Compete with rival houses for control of Japan. The final victory conditions are still open. |

### Milestone 4 playtest path

1. **Join the house.** Play the tavern brawl and the stranger’s challenge, then accept service as an Ashigaru.
2. **Follow the stolen seal.** Complete *Borrowed crest* in Iga, *Paper shadows* in Kumano and *Ships at dawn* in Hakata. The latter two satisfy the story requirements for Spymaster and Gunner.
3. **Build the roster.** Repeat commissions and patrol battles as often as desired. *The first school* in Kyoto satisfies the Kensei story requirement. All three advanced jobs still require individual mastery. Story enemies stay at their posted levels.
4. **Earn command.** Reach House level 6 and Warfare 3, then complete *A blue banner* at Fuji. Try *North wind* and *Cold water* with six deployed retainers.

### Before succession

- Test mission requirements, payouts, tuition, recovery and the pace of EXP and AP gains across both play styles. Preserve the advantage earned by training early.
- Check F5/F9 continuity through promotions, dispatch returns, recruitment decisions and interrupted journeys.
- Decide how the lord dies, which retainers contest the succession and how exceptional battles with permanent death should work. Hard mode remains deferred.

The [game design](docs/GAME_DESIGN.md) records campaign intent and open decisions. The [development notes](docs/DEVELOPMENT.md) cover implemented rules, provisional values and tests.

## Overworld

Import project.godot in Godot 4.3+ and run the main scene. Hold WASD to move the tantō freely, including diagonally. The view scrolls vertically near its edges. Q/E scroll faster. Hold Space for 4× game speed, including during travel. Release it to return to normal speed. Release near a location to settle on it. Press J once to travel to the selected location. The roads stay static as you browse and travel. The tantō rises and strikes the destination before the avatar sets out. K returns the caret to the avatar while browsing. The retainer faces eight directions and follows each curve at a steady speed, with a short stop at intermediate towns. Each completed road costs one day. The summer region stays green regardless of date.

The painted 640×1440 Japan map scrolls vertically behind a fixed 640×360 view. Its 28 stops include seven towns, four each of forests, mountains, plains and rivers, and five unmarked blue dots. All are travel destinations. Dashed blue crossings connect islands. See the development notes for sprite sizes and map generation.

Audio uses an original 24-second sketch. The starter selection is [Parks of Kyoto by Sight of Wonders](https://www.epidemicsound.com/music/tracks/a31f4d05-1ab7-3915-92ed-d69b460ad449/). No Epidemic Sound audio is distributed. A local audio/overworld.ogg overrides the sketch automatically after editor import. It is ignored by Git. Confirm distribution rights before exporting a build containing that override.

## Verification

Run `python3 tests/run.py` from the project root. The runner uses `GODOT`, then a `godot` executable on PATH, then the macOS app path above. It checks map data, imports assets, runs the Godot suites, tests saving across two launches with a separate slot, and starts both modes.

## Project notes

[Contributor instructions](AGENTS.md) · [Game design](docs/GAME_DESIGN.md) · [Development and verification](docs/DEVELOPMENT.md)
