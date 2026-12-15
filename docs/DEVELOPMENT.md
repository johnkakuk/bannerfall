# Bannerfall development

Start with the [play guide](../README.md). The local campaign includes the opening, the stolen seal story, territory, schools, trade and dispatches. Names, prices, encounter lineups and chapter requirements are playtest choices. Recruitment, handoff to the map, jobs and quicksave remain available through the original test scenarios.

## Original repository handoff

The original Desktop checkout was read-only to the originating workspace. The local handoff carries the same initial main commit (fe88780), the overworld feature (8d99f55), its merge into dev (516bc06) and the documentation feature. No remote push or pull request was made.

If the Desktop checkout still contains only main, run these commands from its root with the bundle path adjusted to the saved file. Check for local edits or existing branches before importing. The fetch creates local branches without changing origin or main.

```sh
git status -sb
git fetch --atomic "$HOME/Downloads/Bannerfall-handoff.bundle" \
  refs/heads/dev:refs/heads/dev \
  refs/heads/feature/overworld-mvp:refs/heads/feature/overworld-mvp \
  refs/heads/feature/project-handoff:refs/heads/feature/project-handoff
git switch dev
git log -5 --oneline --graph
```

## Scope and architecture

The 640×1440 Japan atlas scrolls only vertically. Hold Q/E to browse. The map hides the mouse pointer and ignores mouse input. WASD moves the caret freely and scrolls the map near the vertical edges, K returns to the avatar, and travel follows the avatar. The fixed calendar shows the season, full month name and day. The year stays internal. The map extends to the bottom edge. All 28 locations are reachable. Dashed blue island crossings have the same day cost as roads. The prototype begins June 1, 1573. This date is provisional. The prototype now includes opt-in rival battles and roster menus. No story, mission board, placement, settings, controller or other seasons yet.

| File | Responsibility |
|---|---|
| project.godot | Godot 4.3+ target, GL Compatibility, 640×360 viewport, 1280×720 window and integer scaling |
| world.tscn / world.gd | Node2D scene, named input bindings, departure and traversal animations, map drawing, UI and audio |
| travel.gd | RefCounted model, 28 location indices, 38 undirected links, nearby marker detection, breadth-first search and calendar |
| tests/check.py | Independent static checks of map bounds, graph connectivity and asset formats |
| tests/travel_test.gd | Godot model assertions for all 784 ordered location pairs, daily increments and June rollover |

The caret moves at 222.5 map pixels per second. Within 28 pixels of a marker it steers slightly sideways on approach and settles on release. A cursor index of -1 means open space. No route is shown there and J is inactive. One J press on another location locks input, raises the tantō for 0.16 seconds, strikes for 0.08 seconds and holds the impact for 0.12 seconds before travel. The caret path is independent of the route taken. A route excludes its origin. The avatar walks at 137.5 map pixels per second along the baked curve. Longer roads take more real time, but each road still commits one day on arrival. The avatar idles for 0.3 seconds at intermediate towns. Navigation stays locked through these pauses and unlocks immediately at the destination. Hold Space (turbo) to run the game at 4× speed, including the departure animation and intermediate stops. Release, focus loss and scene exit restore normal speed. Keep equal costs for BFS. Adding variable costs would require a different routing algorithm.

### Simulation clock

world.gd consumes scaled frame time in fixed steps of 1 / TICKS_PER_SECOND (60 Hz). The remaining fraction carries forward. Each tick advances the active gameplay screen and animation time. Rendering samples the latest tick once per display frame. Keep game timing on this clock and avoid wall-time reads in gameplay. Departure stores its progress explicitly, including camera return. Space uses set_speed to set both Engine.time_scale and AudioServer.playback_speed_scale to TURBO_SPEED (4). Godot already scales frame delta, so each simulation step stays the same size. Audio runs on the mixer clock at the same multiplier. Input presses remain discrete.

Run `godot --headless --script tests/clock_test.gd` for fractional ticks, Status repeat, travel, patrol timing, audio speed and normal-speed restoration. The play suite exercises camera return through the same tick loop.

See Quicksave below for the snapshot format.

## Verification

Run `python3 tests/run.py` for the full check. The runner checks engine output and the completion message for every `tests/*_test.gd`, because Godot can exit with status zero on script errors. The separate restart probe uses `user://test-campaign-restart.bf`. Both campaign and test startup are exercised. Run the graphical checks below for visual changes.

Godot 4.3 stable (77dcf97d8) was verified on Apple Silicon at /Applications/Godot.app/Contents/MacOS/Godot. Substitute that path for godot below. The Python checks, import, travel assertions, headless startup and windowed keyboard simulation passed. Both headless and windowed runs originally reported summer.wav still in use on exit. The world now stops both players and waits 80 ms on scene exit for the audio mixer to release them. Check the logs as well as the exit code when testing other audio devices.

Each road uses a single Curve2D through the intermediate map coordinates in travel.gd BENDS. Enter bends from the lower town index to the higher. The avatar follows the same curve that road_art.gd paints onto the map at startup. Dirt tracks, timber bridges and dashed sea crossings stay static during selection and travel. Check the two Kyoto bridge anchors if the painted river moves. Reverse trips sample it backwards. The travel test checks endpoints, bends and alignment in both directions on all 38 links. When adjusting terrain, check the road crossings and town labels in the running scene.

```sh
python3 tests/check.py
godot --version
godot --headless --editor --import
godot --headless --script tests/travel_test.gd
godot --headless --quit-after 120
godot --path .
```

Inspect output for script or import errors. The model test should print “Travel tests passed”. The test compares routes to independently computed shortest distances. Update both tests when the map expands.

1. Press K at the opening roster to go directly to the map. Check Kyoto, June 1, and the idle avatar. J opens the outfitter without advancing time. Press K to leave.
2. Hold D toward Ōtsu. Check the caret passes fully through it if held and settles if released nearby. Press K and move southeast to Iga. Expect two days. K returns the caret to Kyoto without moving.
3. Move the caret through Osaka and Nara to Iga. Check J has no effect between locations. The route should still cost two days. Press J once. Check the rise, strike and impact cue, then automatic departure. For a distant destination the camera eases vertically back to the stationary avatar before walking starts. The scroll takes 0.12–1.2 seconds depending on distance and is skipped when already centered. Space speeds up the sequence. The play test samples the return from both ends of the map. Extra J and K presses during the animation must have no effect. Check the brief idle stop at Nara on June 2. Confirm the two daily increments and arrival in Iga on June 3.
4. Move northwest to Kyoto and press J once. Check June 5. Repeat trips across the month boundary. Check that keys during travel do not divert the avatar.
5. Confirm cursor and sprite animation, readable labels, four sound cues and music repeating at the track end (24 seconds for the fallback). Check for clipping and input errors at 1280×720.

6. Scroll to both ends with Q/E. Confirm mouse clicks, wheel and edge motion have no effect. Check the tantō stays still above both named locations and blue dots. Check the fixed HUD and vertical limits. Press K to return to Kyoto, move slightly left and north to an unmarked blue dot, and press J once to travel. Check the camera follows the avatar. Test a multi-island trip as well.

7. Hold Space while browsing, departing and walking. Check that movement quadruples, release restores normal speed mid-road, and switching away while holding Space clears turbo. Verify one day per road.

## Replaceable assets

- art/atlas.png is the painted 836×1881 Japan background. Godot samples it once onto the 640×1440 map. Keep the coastline aligned with the roads and crossings.
- art/locations.png is a transparent 1536×1024 sheet. The two rows contain town, forest, mountain and plains, river, blank respectively. world.gd uses ICON_REGIONS to crop the six shared sprites. Named sites are 60 pixels wide and blue dots are projected at 45° above the map plane (22×16 pixels plus a one-pixel rim). Icons fade slightly under the retainer. The old art/atlas.py only regenerates the retired prototypes.
- Keep travel.gd NAMES, TYPES and POINTS aligned. CROSSINGS identifies the links to render as dashed blue routes. Show names under the tantō and at the idle retainer's location. From the departure animation through intermediate pauses, show only the destination name. Blue markers stay unlabeled.
- art/retainer.png is the 1024×1536 transparent retainer sheet viewed from roughly 25° above horizontal. Rows face south, southeast, east, northeast and north. Columns are rest and two stride poses. art/battle/retainer_half.png supplies two shorter steps in columns two and three with the same row layout. retainer.gd registers the feet using BASELINES, prepares 36×48 frames once and mirrors the three right-facing views for eight directions. Keep the frame anchors aligned when replacing art. art/samurai.png is the retired placeholder.
- Check that the retainer turns with the curves in both travel directions, starts facing south and holds the incoming walking direction at both intermediate and final stops, and stays in step under turbo. The current-site caret clears the topknot.
- audio/summer.wav is the original fallback. The four cues are move, confirm, cancel and arrival. Optional local audio/overworld.ogg takes priority after import.
- The [Epidemic Sound candidate](https://www.epidemicsound.com/music/tracks/a31f4d05-1ab7-3915-92ed-d69b460ad449/) is “Parks of Kyoto” by Sight of Wonders. The full mix was tested as a local override (122.9 seconds). John reports commercial use rights for the catalog and intends personal use only. Use Epidemic Sound for future music selections. Keep recordings local and out of Git. Git ignores the override, but exports may still include it.
- Running art/build.py or audio/build.py from its own directory overwrites placeholders. The art generator uses Pillow. Neither generator is required to run the game.

## Character progression

Run `godot --headless --script tests/character_test.gd`. Starting attributes vary by one around job profiles. Each 100 EXP grants three weighted attribute rolls in the active job. Levels are uncapped. All formulas are provisional.
Job gates count distinct mastered techniques by teaching job. Tier III also checks campaign events supplied by the caller.
Each job offers two reusable teaching items. Equip one and optionally pair its technique with any one mastered technique. Partial progress persists. Intelligence adds 5% AP per point and scales healing.

Run `godot --headless --script tests/house_test.gd` for roster, mission checks, rewards, recruitment and recovery. House ranks persist in the quicksave. All eight skills have initial effects. The House tab shows current benefits and upcoming thresholds.
Return opens the roster while idle. Q/E change tabs, A/D switch retainers, W/S select, J applies, K closes. Run `godot --headless --script tests/play_test.gd` for scene integration.
In the sandbox, Shift toggles three enemy Ashigaru patrols while idle. In the campaign, use Shift → Rival patrols. Aim at your destination first. One starts a road away from your first stop, with two more elsewhere on the map. Natural patrols also appear after territory capture. Each patrol independently rolls a 33% wait chance once per travel or rest day. Each patrol draws an inclusive 10–15 day lifetime at spawn. On arrival, a shared stop takes priority on the final day. Other expired patrols immediately release their roads and reverse the 0.56 second entrance animation. Shift removal uses the same effect. The others aim for the nearest legal neighbor to your next stop. All starting locations and claimed patrol destinations are reserved for the day. A patrol with no legal road waits.

Reaching a shared stop ends the route and starts a 3.35 second face-off. The Battle! burst and fade lead automatically to deployment. K can return from formation to the roster. It cannot leave a map encounter or withdraw from the Command menu. If the entire roster is recovering, the calendar advances to the first available retainer before deployment. Only the opposing patrol leaves after results.

Run `godot --headless --script tests/rival_test.gd` for the seeded wait rate, lifetime boundaries, matching animation progress, stationary encounters and reservations on every road. The play suite checks route interruption, automatic deployment and blocked withdrawal.
Towns and plains allow six, other sites four. W/S navigate and J toggles eligible members.

## Combat playtest

Startup opens roster selection for the Red Pine House encounter. The default Quick defeat setup starts three allies at 1 HP. Return twice launches the ambush. Three Red Pine archers with Hawk crests act first using normal AI and combat resolution. With default placement the final KO takes about seven seconds, followed by the 5.4 second defeat animation. The normal recovery rules apply for the session. Q or E at the initial roster switches between Quick defeat and Quick win. Quick win gives three rivals 1 HP each and lets the player act first. K from the roster skips it. Map encounters retain normal deployment limits, rival scaling and full HP. tests/play_test.gd checks both setups. K then J withdraws from the startup test battle at the Command menu. J dismisses results and returns to Kyoto. On the map, hover Ōtsu, press Shift once and J to depart, then wait for deployment if the patrol meets you. Press Return for formation and Return again to start the fight. Use F5 to keep progress across sessions. No story flags unlock Tier III through play yet.

- Use WASD to browse the blue zone. J picks a unit, J previews placement or a swap, WASD sets facing and J commits. Return starts combat.
- W/S selects Move, Action, Wait or Status. J confirms, K goes back. In Move, WASD follows the isometric axes. D goes down-right and S down-left. Select a blue tile and press J. K from Command undoes an uncommitted move.
- Action offers Attack and Techniques. Pick a target with WASD or cycle valid targets with Q/E. J opens the damage or healing forecast. J again executes and K cancels. Each turn permits one move and one action in either order. An executed action cannot be undone.
- Wait skips remaining steps. WASD sets final facing and J ends the turn. Status lets Q/E browse units. Holding Space accelerates combat. J accepts a candidate at results and K refuses.
- Quick opening attack with the default roster and formation: E, Return twice, J, D three times, J. After the walk, J selects Action, J selects Attack, J previews and J executes. After impact choose facing and press J.

Run `godot --headless --script tests/battle_test.gd` for battle rules, `godot --headless --script tests/engagement_test.gd` for a seeded level-one battle through results and `godot --headless --script tests/play_test.gd` for startup, menus, map integration and redeployment.

Outside the Quick defeat ambush the first deployed unit opens. Speed schedules subsequent turns by adding 100 / Speed to each acting unit’s next turn time. Steps allow one height level. Each height advantage adds 10% base damage. Side and rear attacks add 7 and 15 percentage points to hit chance. Both sides can cross allies and any KO tile at normal step cost. Standing opponents block movement. Only vacant tiles or the starting square are legal destinations. Shove cannot stack units. KO tiles remain occupied for revival. Actions earn 20 base EXP. A rival victory grants 30 base AP, 50 base House EXP and one point plus any level rewards, before Training, Intelligence and Warfare bonuses. Rivals field one fewer unit (minimum one) at house level. Five 9×8 battlefield layouts share three regional panoramas. Exceptional permanent-death rules remain open.

### Deployment update

Startup and subsequent encounters open the roster. J toggles eligible units. Return opens a two-column formation zone with the selected team staged in order. J picks, J places or swaps, WASD sets facing and J confirms. Return starts combat. K cancels a pending edit or goes back to the roster. Battlefield steps now take 0.2133 seconds. Hold a direction in Status for 220 ms to repeat every 65 ms of game time. Cursors and tile highlights stay still.
Local deployment and combat music uses [Ferocious Fire by Isaku Kageyama](https://www.epidemicsound.com/music/tracks/312708d3-1a2d-4c04-8227-c0a35640dfdf/) at audio/combat.ogg. The map score is the fallback. Keep both licensed files and import sidecars out of Git.

Battlefield materials live in art/battle/terrain.png. Godot splits the sheet into soil, grass, paving and masonry in reading order and projects them onto the existing tile surfaces and retaining walls. Keep the original texture atlas intact. backdrop.gd selects the lake for Ōtsu and rivers, the cedar shrine for Iga, forests and mountains, and the sunset valley elsewhere. It scales the panorama to 672×378 once and clamps the pan to the overscan. Terrain light and the breeze are visual only.


### Unit artwork

See [art prompts](ART_PROMPTS.md) for the four original sheets in art/battle. class_art.gd registers rows by job and the columns as friendly front, friendly rear, enemy front and enemy rear. Mirror horizontally for the other two directions. The game trims faint alpha during load and derives 46-pixel poses. Each NPC sheet has matching _left, _right, _half_left and _half_right walking sheets. gait.gd assembles two 48×48 contact poses once at load from the existing painted sheets. A crossing knee obscures the far foot, then the standing pose passes into a wider contact. The same head layer dips two pixels on both contacts. At 60 samples per second the soldier near the lower right of the 1m21s recording holds these poses for 16, 8, 16 and 8 samples respectively. Keep source NPC poses 46 pixels tall with the waist at about row 28. The retainer uses the same layout for diagonals and separate side and straight-on views. tests/play_test.gd checks the head alignment and relative sandal spans of the diagonal poses. A cycle lasts 0.52 seconds while moving and 0.80 seconds in place. The same cadence applies on the map. Movement speed and travel days stay unchanged. Steps over elevation changes follow a short arc and units sort by their current projected feet. The protagonist keeps the original animated retainer sheet. tests/play_test.gd checks 260 unique NPC poses, contact timing at both speeds, attack poses and the keyboard path through deployment.
In formation and after acting, four dots above the unit show the four isometric directions. WASD changes the gold dot and J accepts. Menus and text hide while choosing.

attack_motion.gd selects a visual style at windup for either faction. Archer and Sniper attacks and bow techniques release at 0.60 seconds and resolve at 0.88 seconds. Sword attacks resolve at 0.57 seconds. Other actions resolve at 0.40 seconds. tests/play_test.gd checks the delays before damage and XP. Melee and ranged attacks share one hit roll. A miss spins the defender toward the attacker without moving the unit off its tile or applying damage. A diagonal tie favors the board X axis. tests/battle_test.gd covers the miss outcome and all sixteen starting and ending facing combinations.
Targeting highlights range in green and hostile targets in red. The target card marks the HP change on a successful hit, including capped healing and overkill. Walking hides the HUD and marks the destination until landing.
J on a valid target opens a centered Do it / Cancel selector. W/S switches the radio selection. J commits the selected choice and K returns to targeting. The forecast stays between the unit cards.
Fallen poses use two 4×4 atlases with paired ally and enemy cells. A KO settles on the occupied tile with orbiting lights. Revival returns the retainer to their feet. Multi-hit trails and volleys are visual only and still resolve once.

### Battle ending

After the last KO, surviving allies celebrate with the corresponding pose in art/battle/cheer.png. The victory title and fade last 5.4 game seconds. J after the first half second skips to the fade. The map score resumes as the map returns. The map remains locked until the recap is dismissed. J or K during the reveal completes it without deciding on a recruit. Once the full recap is visible, J accepts and K declines. Defeat and withdrawal go straight to their map recap.

The recap uses actual action EXP, AP applied to the equipped technique up to mastery, changes in House EXP and points, coins taken and recovery days. It does not award anything a second time. tests/play_test.gd checks the transition and dismissal. tests/engagement_test.gd checks the full simulated battle and result gate.

### Weapon resources

Each entry in character.gd's SWORDS catalog loads an item resource from art/battle/gear. Duplicate katana.tres to add an item and register it under its title. weapon.gd defines allowed jobs, per-hit ATK, equipped DEF and the lesson index in each job's kit. The lessons dictionary supports explicit per-job overrides. The initial tuning is provisional.

| Item | ATK | DEF | Job technique | Animation family |
| --- | --- | --- | --- | --- |
| Tanto | 0 | 2 | First | Compact |
| Wakizashi | 1 | 1 | Second | Compact |
| Katana | 2 | 0 | First | Standard |
| Dai-katana | 3 | 0 | Second | Heavy |

For new artwork, duplicate sword.tres and assign the item’s art field to the copy. Use native pixel coordinates from the top left for grip, second_grip, collar, tip and sheath_origin. The collar marks the end of the visible hilt at rest. The sheath extends left from its origin. The hand spacing, carry_scale and family control the pose, scale and visual approach. Animation timing, Speed and targeting remain independent of sprite size. Both factions use the equipped art. The combat view retains default art for borrowed techniques. Bow resources use string_top and string_bottom.

Run `godot --headless --script tests/weapon_test.gd` to check sprite anchors, return alignment, all 16 pairs for each sword job, AP, bonuses and training selection.

For the standard Katana animation, both hands follow the same sword transform through the lift, diagonal cut and low follow-through. The 175 ms sweep uses a continuous cosine curve aligned with contact at 0.57 seconds. The tip trail samples earlier poses. Recovery lasts 0.49 seconds. With the standard animation, Twin strike, Cleave and Moonfall retain a preliminary swing and a single damage roll. The animator draws the supporting arm, body, weapon and gripping fingers in depth order. The full pose mirrors at the unit's chest. Both parts of the arrow animation share this transform even on shots projected vertically up or down. The play test checks the anchor position across all facings and the arrow release point.

### Local battle audio

Kyoto uses Ferocious Fire. Other battle sites use [Immovable Mountain by Isaku Kageyama](https://www.epidemicsound.com/music/tracks/3f4aebda-4314-4f9d-a89f-ed465efc1566/) when audio/local/mountain.ogg is installed. Otherwise they use the same score as Kyoto. All music falls back to the map score and then the bundled WAV. Keep audio/local/ and the two root OGG overrides out of version control and public exports. The licensed downloads are for John's personal build.

Optional 44.1 kHz mono WAVs in audio/local/ come from Epidemic Sound. Each has its own player so the swing and impact can overlap. Real steps trigger sounds, idle marching stays silent and turbo increases playback speed and pitch for the score and effects. Missing effects fall back to the bundled cues or silence. tests/play_test.gd checks the order of attack and victory events.

| Cue | Source | Start and duration in seconds |
|---|---|---|
| swing | [Whoosh Close 01](https://www.epidemicsound.com/sound-effects/tracks/21c5b85e-8cf4-49d5-9bd5-1d4c5ac74d91/) | 3.98, 0.47 |
| release | [Arrow Release 02](https://www.epidemicsound.com/sound-effects/tracks/4e3f1d1c-fc40-413a-b940-3b2adbf3f466/) | 0, 0.48 |
| clash | [Metal Impact Clash 01](https://www.epidemicsound.com/sound-effects/tracks/a74831ad-e19a-4538-84cf-861aee45b753/) | 0.42, 0.95 |
| body | [Body Impact Short 02](https://www.epidemicsound.com/sound-effects/tracks/131d6755-aadd-4242-85af-ab785e113569/) | 1.34, 0.45 |
| step_a and step_b | [Boots Dirt Walk Close](https://www.epidemicsound.com/sound-effects/tracks/a7b66c66-0da4-46a0-aec6-f6d1d6f61119/) | 8.51 and 10.38, 0.29 each |
| remedy | [Koshi Aria Chime](https://www.epidemicsound.com/sound-effects/tracks/6a5c41f3-172c-4ab6-ae91-67d836bd153c/) | 0.31, 1.50 |
| victory | [Taikos Hit Multiple](https://www.epidemicsound.com/sound-effects/tracks/9c737362-ac9e-4dde-ac44-8fa0a65cfefc/) | 0.06, 1.92 |

The transparent victory.png and defeat.png titles in art/battle share a 306×102 reveal anchored to the viewport center before cropping in outcome.gd. The play test checks both emblem centers at the game resolution and a larger viewport. Victory has gold confetti and cheers. Defeat uses ash and two animated blood spatters. Press J after half a second to skip to the fade. Both recaps animate on the map. Withdrawal in a test battle skips the emblem.

### Portraits

house_faces.png and pine_faces.png use the first 14 cells of a 4×4 atlas in class_art.gd ORDER. Trim five pixels inside each cell and cache 56, 80 and 128 pixel portraits. Rivals face left. Ren keeps his own likeness across jobs. Other retainers currently share the portrait for their job and faction. The play test checks 28 distinct portraits and all three sizes. Inspect deployment, ledger, forecast and recruit offers after changing the art.

### Hit reactions

The 4×4 house_kneel and pine_kneel sheets use ClassArt.ORDER like the portraits. Each pose is trimmed and scaled to 33 pixels tall. KO transitions through stagger, kneel and the existing fallen pose. Revive reverses the sequence. Reactions draws directional sparks, misses, restorative leaves and level-up glints. Battlefield snapshots HP at windup for the trailing bar. Battle.resolve still commits once at contact. The play test checks 28 distinct poses and both directions of the HP animation.

Monk and Warrior Monk basic attacks, Palm strike and Mountain fist use the empty-hand pose in attack_motion.gd. Shove moves both hands together. The shared 0.4 second contact and existing combat rules are unchanged. The play test covers style selection including cross-job techniques.

Ren uses the original retainer palette during movement, idle and attacks, like the world map. The house standard and HP bar carry the team color.

### Critical hits

Battle.resolve makes one 10% roll per landed damaging action, including techniques, regardless of the number of visual strikes. The initial tuning is 1.5× normal damage rounded to the nearest integer. Healing, revival and misses skip the roll. The forecast shows normal damage and the critical chance separately. The critical burst and extra recoil accompany staggered damage digits and freestanding gold “Critical” lettering. Critical impact holds for 1.45 seconds on both sides. combat_text.gd draws an original seven-row bitmap alphabet at 2× for damage, healing, misses, criticals and coin pickups. The game supplies signed amounts and loot separately. Menus, forecasts and other UI keep their existing typography. tests/battle_test.gd compares seeded rolls, damage and RNG state for 500 enemy actions. tests/play_test.gd exercises a player critical KO.

### Samurai and Kensei attacks

The current job selects the animation for basic sword attacks and sword techniques. Samurai and Kensei also use their signature animation for Resolve. Cross-job bow, healing and unarmed skills keep their own animations. Ren retains his protagonist sprite across jobs.

Samurai has a high hold, a gold crescent and a low finish with contact at 0.72 seconds. Kensei has a silver flash at 0.50 seconds and a 1.64 second recovery that keeps the sheathing motion visible on enemy turns too. Both read the equipped art. signature_motion.gd animates the hand overlap and tip alignment from 1.16 to 1.55 seconds, followed by the sliding crop through 1.98 seconds. The default Katana shows the first 18 pixels of katana.png at rest. The frames use original game art. The reference video is not part of the project.

The play test checks all four facing transforms, job selection, scabbard alignment, audio events, HP before and after contact, and recovery for both factions. The opening roster, job prerequisites and damage rules are unchanged.

### Hip sprites

hip_art.gd attaches the sheathed sword to the anatomical left hip for all six sword jobs. Use the eight-way facing index from retainer.gd independently of gait flips. Screen position and depth are independent. The left hip is on the far side for eastward headings (7, 0, 1) and on the near side for westward headings (3, 4, 5). In the opening formation this puts the allied sheath behind the torso and the rival sheath in front. The straight-on map views shorten the projected sprite. The drawing follows the character through deployment, map travel, combat, stagger, KO and celebration. During sword actions the sheath stays visible and only the moving sword supplies the hilt. The Kensei pose owns both layers throughout the draw and return. The play test covers job selection, facing, guide alignment and recovery.

For away-right map and battlefield poses (facing 7), the sheathed handle is hidden behind the torso. Keep the sash between the sleeves with its knot on the far side. Check both contacts and the passing frame with the Dai-katana.

For rear-facing sword poses, draw the torso and head after the moving hands, blade and Kensei flash. Front poses retain the near arm over the torso. Check both rear diagonals during the overhead hold, contact and Kensei return. The blade should disappear where it passes behind the back.

The default Katana uses 88% scale around the hip anchor. hip_art.gd draws a woven sash with a tied cord and places the resting hand relative to that anchor. The far-side hand sits beneath the torso layer. While marching in place and walking, all six sword jobs replace the painted left arm with a sleeve and hand attached to the sheath. The right arm uses the original swing. The added sash stops at the inner edge of the free sleeve. Ren’s forward hand crosses the center on the second front-right contact, so the visible band shortens for that frame. His east-facing profile uses the painted waist. Check both contacts and the passing frame in formation and on the map. Recon sprites keep their painted belts. hip_art.gd clips only the left sleeve on each facing before compositing the grip. Ren’s passing pose also restores the skirt behind the lowered fist. Action poses, reactions and Double Sword use their own layers. The drawn sword retains its original size. Kensei blends between the two scales during the draw and return. The play test checks the hand position in all eight directions.

On the map and battlefield, the sash, sheath and resting hand follow the torso frame. They stay level through both planted beats and rise one pixel only on the passing frame. There is no separate vertical oscillation. The sheath tip tilts about one pixel either side of neutral over the full 44-unit stride. Marching in place has half the swing of walking. Combat actions, KO poses and deployment thumbnails use a neutral angle. The play test checks the fixed pivot, loop seam, hand alignment and relative swing in all eight directions.

### Class sprite test

Run `godot --path . -- --class-test` for the optional training formation. Use `--double-sword` instead to start the same lineup with Double Sword mastered and equipped for the test session. During training selection, W/S chooses a retainer, Q/E cycles the main weapon and A/D cycles the off hand with Double Sword. Return twice starts combat. S and J open Action. J selects Attack, J previews the adjacent rival, then J confirms. The training selection includes only Haru (Scout), Nao (Shinobi) and Aya (Spymaster), with their usual job abilities. Ren remains in the house and off the training field. Normal startup is unchanged.

### Double Sword

The current tuning uses the Shinobi Crow cloak for 500 AP alongside Ambush. In Abilities, choose Double Sword on a compatible job. Passive / None removes the off hand. Equipment offers independent Main and Off choices. The default pair is Katana and Wakizashi. Each distinct lesson gets the full AP award once, even when several items teach it. The recap lists gains in teaching item, main and off order, skipping duplicates. Each hand uses its own artwork throughout the animation.

`godot --headless --script tests/double_sword_test.gd` checks roster controls, training, restrictions, equipment, the nine possible pairs of hit outcomes, forecasting, timing, single-action EXP, techniques and first-hit KO. Battle.resolve runs both contacts synchronously for simulations. Battlefield uses begin_action and complete_pair to synchronize them to dual_motion.gd. A borrowed bow technique retains its bow pose.

Double Sword uses two descending overhead arcs. The light trails begin at the high point and both Kensei flashes travel downward. The dual pose replaces both painted sleeves and hands during the walk, pass, strike, afterimage and recovery. The Double Sword suite checks each arc at three target slopes for each job.

Kensei's Double Sword opening uses a 31-pixel leap and a full turn through four directional poses before contact. The shadow stays grounded and the standard clears the silhouette during windup. This affects presentation only, including on a first-hit KO. The Double Sword suite checks the jump height, landing, four directions and return to the attack heading. Damage values settle closer to the target with room for two separate numbers, wider values and critical labels.

### Scout and Shinobi artwork

The Scout and Shinobi use dedicated transparent sheets in `art/battle/scout.png` and `art/battle/shinobi.png`. Each has five 280-pixel pose rows with four columns in the usual friendly front, friendly rear, rival front and rival rear order. `recon_faces.png` has Scout above Shinobi, friendly left and rival right. `recon_poses.png` has victory, kneeling and fallen rows at the offsets in `class_art.gd`. Each row pairs friendly and rival Scout, then friendly and rival Shinobi. Shinobi uses a dark sleeve tint during attacks. The original shared sheets remain intact.

These four PNGs were generated for Bannerfall with the built-in image generation tool using the original class sheets for style reference. Check both jobs in `--class-test` and run the play suite for sprite dimensions, distinct frames, walk silhouettes and portrait sizes.

Spymaster now uses `art/battle/spymaster.png` for movement, `spymaster_faces.png` for both portraits and `spymaster_poses.png` for victory, kneeling and KO. These original ImageGen sheets use the same column order as Scout and Shinobi for movement. The two-column portrait and reaction sheets put the friendly variant on the left. The compact hood sits over a separate mask. The belt is black and only the upper armband carries the faction color. The old design remains in the original shared atlases.

### Scout line animations

Scout shares Ashigaru motion, Shinobi shares Samurai motion and Spymaster shares Kensei motion for single and paired attacks. Character art, belts, armbands and gloves follow the actual job. Rush, Ambush, Shadow and Extort visually close the gap at range. Position, reach and hit count still come from battle.gd. Double Sword uses the same mastery and equipment rules across all six jobs. The play and Double Sword suites exercise the additional styles and contact timings.

### Quicksave

F5 replaces one local slot at `user://quicksave.bf`. F9 restores it from any screen, including startup. Both bypass gameplay input locks. Version 11 stores Godot binary variants with object decoding disabled, a SHA-256 checksum and temporary-file replacement. Member and fighter references use roster and unit indices. Reconnect field signals and restore RNG states after rebuilding members. Presentation assets are regenerated, music seeks to the saved position and transient sounds stop. Held keys follow the physical keyboard. Version 1 slots load with their previous funds, no accessories and a closed shop.

Run `godot --headless --script tests/quicksave_test.gd` for deployment, version migration, shop transactions, travel, a pending second hit, recruitment, results and corrupt-file rejection. Tests use a separate slot.

### Regional battlefields

`terrain.gd` selects the layout by location. Towns keep Kyoto's original terraces. Ōtsu and rivers use two bridge crossings. Iga and forests use a sunken trail, mountains have a ridge, and plains and blue dots have low rolling ground. Heights and materials are eight rows of nine cells. The two deployment columns and rival starting cells must stay dry. Deep water blocks movement and Shove. Range and attacks still follow the usual rules. The draw code and battle rules read the same terrain tables. Quicksaves rebuild terrain from the region.

Run `godot --headless --script tests/terrain_test.gd` for all 28 sites, including dry starting positions, terrain connectivity, water exclusion and legal enemy destinations.

### Remedy actions

Herbalist, Physician and both Monk jobs share a packet animation for their recovery skills. A borrowed healing technique uses the same action. The packet leaves the palm at 0.43 seconds and lands at 0.80 seconds, when HP and the remedy cue resolve. Revivals use a red tie and land near the fallen sprite. Self-treatment keeps the packet in hand. The quicksave test reloads mid-flight and checks the resulting HP.

### Town outfitter

K returns the cursor to the party. At a town press J there to shop. A/D switches Buy and Sell, W/S selects, J reviews and confirms, K cancels or leaves. In the ledger (Return), Q/E to Equipment, then use Wear to equip one accessory or remove it with None. Teaching kits and sword choices remain freely available for testing.

Provisional tuning gives a new house 100 coins and awards 25 plus five per house level on victory, in addition to theft. Commerce reduces purchase prices and raises resale prices by 0.25 percentage points of base price per rank above one. Base resale is 40%. House stock includes equipped copies. Only spare copies can be sold or assigned. Run `godot --headless --script tests/shop_test.gd` for payouts, affordability, equipment effects and trading.

### Pub commissions

P in a town opens the Reed & Bell. A/D selects commissions, the journal, rumors, the inn or dispatch. W/S browses, J reviews and confirms, K backs out. One battle commission can be held. A gold pennant marks the objective. Press J there to deploy, O for the outfitter if the site is a town. Abandon through the journal. Enemies have the posted level regardless of house level. The posted bonuses stack with ordinary victories. A loss or unrelated patrol leaves the job open. Names, payouts and requirements are provisional.

Save version 3 adds board, assignment and mission battle state. Earlier slots start without a contract. Run `godot --headless --script tests/pub_test.gd` for travel, abandonment, gates, encounter isolation, fixed levels, payouts and quickloading.

### Territory

Three one-time territory jobs begin with Harima watch. Held sites fly blue banners. Each road or inn night pays two coins plus Stewardship per site. The House tab shows treasury and daily income. After the first capture, every fifth travel day attempts to add a patrol two to four roads away, up to three. Neither natural spawns nor Shift challenges originate on held sites. Patrols can still enter held sites. Losing a patrol battle does not transfer ownership. Version 4 persists holdings. The pub and rival suites cover capture, reload, income, spawning and road reservations.

### Dispatch

The Dispatch tab allows one separate dispatch alongside a battle job. W/S selects a retainer, J reviews and confirms. Ren stays with the party. Recovering units cannot depart. The assignee cannot deploy or change loadout. Return is automatic after three roads or inn nights, four enemy units down at encounter ends, or two victories, depending on the assignment. A recall forfeits progress. A return report stays on the map until J, K or Shift. Version 5 persists progress, recipient, picker and report. The pub suite exercises the three counters, recall, availability, selection and restoration.

### House milestones

Provisional requirements for The first school are House level 2 and Training 3. Win in Kyoto to satisfy the Kensei story requirement. Individual mastery is still required. A Sendai school follows at House level 4 and Training 6. Each pays five plus Training coins per day. School milestones use the existing saved events. Craftsmanship 2 and 4 unlock Jade turtle and Daybreak. Espionage 2 reveals rival levels when hovering and 4 adds days remaining. Run the pub and shop suites to verify.

### Campaign opening

Press C at the initial Quick defeat or Quick win roster, or launch with `godot --path . -- --campaign`. J reveals or advances dialogue. Ren uses the unarmed Monk moveset for the introductory brawl and duel. The inn is an interior at region -1 with a flat board, original lanterns, screens and patterned floor. Losing the brawl offers a retry. The stronger stranger fights through the normal AI. The duel leads to the offer of service. These two tutorial battles do not grant lasting EXP, injuries, coins, recruits or AP. Ren joins as a level 1 Ashigaru. The map and pub are then available with the regular six retainers. Dialogue and balance are provisional.

Version 6 includes the current scene, line and reveal time. Earlier slots resume in the existing sandbox. Run `godot --headless --script tests/opening_test.gd` to drive both battles through their menus with reloads and check the handoff to the pub.

### Retainer dashboard

Return opens the ledger. The Retainers tab shows the deployment miniatures, remaining injury days and dispatch status. X requests dismissal for an eligible retainer. J confirms, K keeps them. Ren and the current assignee cannot be dismissed. Accessories go back into spare stock. Version 7 preserves the confirmation screen. The pub suite verifies cancellation, reload, accessory return, assignment identity and the solo roster.

### Story commissions

The provisional Borrowed crest, Paper shadows and Ships at dawn sequence follows the false collectors from the opening. Take the first job from any town. Fixed enemy rosters use the posted level. J advances the briefing. Defeat the leader with the gold diamond to win without clearing the entire field. Review the usual rewards, then J returns from the ending card. The latter jobs add the Shinobi mission and Portuguese arrival events for Spymaster and Gunner respectively. Mastery remains mandatory. Existing save fields store encounter mode and completed events. Run `godot --headless --script tests/story_test.gd` to check objective resolution with surviving enemies, chapter order, reloads and both unlocks.

### Inn

Select the Inn tab in the pub. Review the projected recovery count and choose one, three or seven nights. The current rate is five coins per night. J reviews and confirms. Nightfall runs on the common clock. Each night advances the calendar, recovery, dispatch time, income and rival patrols. An attack interrupts sleep and leaves unspent nights uncharged. Version 8 stores night progress and migrates the Dispatch tab selection. Run `godot --headless --script tests/rest_test.gd` for mid-stay persistence and interruption.

### Consumable supplies

The last three outfitter rows sell Herb wrap, Salve and Smelling salts. They share saved stock with accessories. Use Action → Items when carrying supplies. Herb wrap restores up to 25 HP and Salve up to 60 HP. Smelling salts revive with 18 HP. Self or adjacent allies only. Canceling a forecast costs nothing. Confirmed actions spend one copy on contact. Enemy and tutorial turns do not use house inventory. The existing save format includes stock, input mode, technique and target. Run `godot --headless --script tests/items_test.gd` for purchase, cancellation, quickloads before and after contact, revival and self-use.

### Rival companies

Red Pine Guard, Outriders and Vanguard patrols retain their identity while traveling. Their roster depends on house level, company and cleared story gates. From level 4 they gradually field veteran jobs. At level 12 their captain can use a Tier III job only after the corresponding event. They use a single kit, leaving mastery combinations to the player. Espionage 2 reveals the company name and level, 3 previews a full deployment at the hovered site and the actual opposing lineup during selection, 4 adds remaining days. Version 9 stores the company on each active or departing patrol. Run `godot --headless --script tests/company_test.gd` to check patrol identity, unlocks and deployment across loads.

### Job guide

The Jobs tab previews all 13 jobs with a class sprite, tier, individual prerequisites, required commission, teaching items and mastery bars. Crow cloak shows its active and passive lessons separately. The patrol AP estimate uses current Intelligence and Training, before the cap for each individual lesson. The character and play suites cover the catalog, mission mapping and job changes.

### House orders

In the campaign, Shift opens orders. In the test sandbox Shift still toggles patrols directly. Shift inside the ledger opens orders in either mode. Check the current objective, travel estimate, available retainers, income and dispatch progress. J on Objective or Nearest town centers the caret and scrolls the map without starting travel. J again follows the usual travel or local action. Rivals can be called out or dispersed from the final row. Version 10 stores the orders cursor and open state. The opening suite checks the camera handoff after quickload.

### Battle records

After results appear, Q/E browses individual combat records. Animated bars separate prior progress from earned AP. Newly mastered skills also appear on the summary. Q from the summary inspects a prospective recruit when present. J or K inside details returns to the summary without deciding. On the summary J accepts and K refuses. New recruits choose a secondary distinct from their current technique when possible. Save version 11 persists the inspected page and animation phase. Quickload and house tests cover these transitions and high-level recruits.

The opening suite also accepts Borrowed crest, locates Iga through House orders, travels two days, deploys and plays the first story battle to completion through combat actions. It verifies the reward, recruitment decision screen, epilogue and return to Iga.

### Captain

A blue banner follows Ships at dawn and currently requires House level 6 and Warfare 3. Winning at Fuji promotes Ren, awards three additional House Points and opens two northern territory commissions, North wind and Cold water. Both field six opponents. Cold water also requires Medicine 3. The House ledger and orders reflect the promotion, which uses the saved event list. The story suite checks the promotion, bonus, gate conditions and valid six-on-six deployments. Chapter names, story details, requirements and rewards are provisional. Succession and unification remain open.
