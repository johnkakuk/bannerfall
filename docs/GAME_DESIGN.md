# Bannerfall • Game design

Bannerfall is a single-player tactical RPG set in Sengoku Japan. The player begins as a rōnin, joins an existing house, earns independent command, inherits that house after the lord dies and seeks to unify Japan. The reference is the handheld rhythm of Final Fantasy Tactics Advance. Use original characters, writing, maps, interfaces and artwork.

## Campaign and play loop

The opening tavern brawl teaches combat. The rōnin is a good enough unarmed fighter to defeat the local thugs. When a mysterious observer approaches, the rōnin picks another fight and loses decisively. The stranger reveals himself as the lord of a small house and hires him. Only later does the player learn that the lord saw someone who could build the house into a power capable of unifying Japan.

1. **Retainer.** Serve the daimyo, recruit companions and earn trust through local commissions.
2. **Captain.** Lead a company, fight larger engagements and claim territory for the lord.
3. **Succession.** The daimyo dies. Inherit the same house and secure leadership of its divided retainers. House progress carries through succession. The cause of death and historical cast remain open.
4. **Unification.** Compete with rival clans for territory across Japan. Exact victory conditions remain open.

Travel between towns, hear rumors and accept work at a pub, choose a fighting party or dispatch a retainer, then use the rewards to develop the clan. Keep overland decisions consequential. A detour can finish a dispatch or bring a rival to the same town.

### Map and time

The full map follows Japan's shape. Unlock new locations progressively and let the player choose among valid sites so campaigns vary. The balance between fixed historical towns and movable locations is open. The playable map is a stylized vertical Japan scroll with muted colors and enlarged Kansai. Its 28 fixed destinations include seven towns, four forests, four plains, four mountain sites, four river sites and five unmarked blue dots. All sites of a given type share art. Blue dots are travel stops. Placement rules remain open.

Selecting a destination computes a shortest route. Each completed road advances one day. After clan wars unlock, rival avatars sometimes emerge from uncontrolled locations and travel on that same clock. Enemy parties use the rival Ashigaru appearance. Each has a 33% chance to wait each day. Patrols arrive and depart with matching animations, staying for a randomly chosen 10–15 game days. Parties cannot exchange locations along a road. Sharing a location triggers a face-off and a Battle! graphic, followed automatically by deployment. Overworld encounters have no withdrawal option.

### Mission board and clan

Every town or city has a pub for taking missions, reading rumors and abandoning active work. Rumors provide lore, history and mechanical hints.

| Type | Resolution |
|---|---|
| Standard | The clan fights a story or repeatable battle in person. |
| Territory | Win a battle in person to gain control of the location. |
| Dispatch | Select one member who becomes unavailable until a specified number of travel days, enemies defeated by the remaining party, or battles won has elapsed or been reached. |

The clan dashboard shows selectable character sprites and the selected member's stats. Support job changes, equipment, active abilities and dismissal. The supplied roster screenshot informed the selection flow. No original game files are required.

## House progression

These are agreed campaign rules for future milestones. See [Development](DEVELOPMENT.md) for what is playable.

### Roster and recruitment

The opening roster has six level 1 members with randomized, job-appropriate attributes. The protagonist starts as an Ashigaru and may change jobs. The lord already has one Ashigaru, Archer, Herbalist, Monk and Scout. The roster has no cap or upkeep. Each engagement sets a deployment limit, usually four or six.

After each victory, start with a 20% chance of a prospective retainer. Diplomacy improves the odds. Show the candidate before the player accepts or refuses. Generate level, eligible job, attributes, equipment and mastered abilities appropriate to house level, with regional variation. Respect job unlocks.

### House level and skills

House level and all eight skills start at 1 and cap at 99. Missions and victories grant House EXP. Every 100 House EXP advances the house one level. House level influences recruitment and mission availability. House skills persist when members leave.

Level-ups and rival-house victories award general House Points. Players can bank them indefinitely or allocate them to any skill. Missions can also award named skill increases directly, such as +1 Stewardship for restoring a village. Show the rewards before acceptance. No random skill allocation.

| House skill | Benefit | Example work |
|---|---|---|
| Warfare | Faster House EXP gain | Military commissions |
| Diplomacy | Higher recruitment chance | Mediation and alliances |
| Espionage | More information about rival houses | Investigations |
| Commerce | Better buying and selling prices | Merchant contracts |
| Stewardship | Higher income from controlled territories | Village restoration |
| Craftsmanship | Access to better equipment | Artisan commissions |
| Medicine | Shorter recovery after a KO | Medical relief |
| Training | Faster character EXP and AP gain, plus the ability to found schools and collect tuition | Teaching and school commissions |

### Investment and unlocks

All skills can eventually reach 99. Charge according to the rank being purchased. Direct mission increases bypass the point cost.

| New rank | House Points per rank |
|---|---:|
| 2–20 | 1 |
| 21–40 | 2 |
| 41–60 | 3 |
| 61–80 | 4 |
| 81–99 | 5 |

Preview costs, passive benefits, next milestones and mission unlocks before committing points. Display locked pub missions dimmed with the current and required values. Keep repeatable commissions available so no skill requirement becomes a dead end. Use rumors to point toward relevant work. House titles and milestone rewards recognize accomplishments.

### Injury and recovery

In ordinary engagements, only retainers still KO’d at battle end enter recovery. Reviving a retainer before the end avoids recovery if they finish conscious. Each travel day advances recovery. Show the return date and remaining days in the roster. Recovering retainers cannot deploy or go on dispatch. Apply Medicine improvements to existing injuries, crediting days already served.

| Medicine | Recovery days |
|---|---:|
| 1–9 | 7 |
| 10–19 | 6 |
| 20–34 | 5 |
| 35–49 | 4 |
| 50–69 | 3 |
| 70–89 | 2 |
| 90–99 | 1 |

Clearly flag exceptional locations with permanent death before commitment. Resting at an inn advances the same calendar as travel, including rival movement.

### Open balance questions

Set EXP and AP rates, House Point awards, passive bonus curves, mission and title thresholds, school founding costs and tuition frequency during balancing. Define recruit scaling after house level 99 and the exact permanent-death trigger. Hard mode is deferred.

## Character development

Humans only. No judges, laws, law cards or fantasy monsters. Historically appropriate wildlife encounters are possible. Combat is turn-based on an isometric grid. Elevation, facing, deployment, damage and balance remain open. There is no magic. Techniques spend no resource, and movement and repeated actions cause no fatigue penalty.

### Derived stats

| Stat | Derived from |
|---|---|
| HP | Strength |
| Evasion | Agility |
| Speed | Agility |
| Accuracy | Dexterity |
| Attack | Strength, Agility and Dexterity |
| Defense | Strength and Agility |
| Ability mastery rate | Intelligence |
| Effectiveness of selected abilities, including healing | Intelligence |

Speed determines how often a retainer acts. Agility also influences movement, and Dexterity influences technical skills and stealing. Exact weights, growth rates and turn scheduling remain open.

Higher Intelligence speeds up mastery of all abilities. It also makes certain abilities more effective. For example, with the same equipment and healing technique, an Herbalist with 10 Intelligence restores more HP than one with 5. Decide whether and how much Intelligence affects each technique’s effectiveness when designing it. The house’s Medicine stat governs recovery time after a KO.

### Progression and replay

Character levels have no cap. Battle actions earn character EXP. Mission completion and battle victories award ability points (AP) toward techniques granted by equipped items. Job restrictions govern equipment. Borrowed techniques do not count toward job unlocks. Mastery is permanent and allows compatible use without the teaching item. Cross-job combinations are intentional. A Samurai who switches to Shinobi keeps their mastered Samurai abilities. There is no separate job proficiency track.

Once clan wars open, repeatable engagements remain available without advancing the story. Story encounters have fixed enemy levels. Rival house levels scale, but their equipment and ability combinations generally remain less optimized than a deliberately trained roster. Do not reduce rewards to deter grinding or strengthen enemies to counter a player's build. A player who trains six elite retainers early should be able to overwhelm story encounters.

### Job tree

Each number counts distinct abilities mastered by the same character in the named job. Tier I is open. Tier II requires only the listed mastery, regardless of story progress. Tier III requires both individual mastery and a campaign milestone. The milestone also controls when the job may first appear among recruits and rivals.

| Tier III job | Required campaign milestone |
|---|---|
| Gunner | The Portuguese arrive with firearms. |
| Kensei | Complete the mission in which the house establishes its first school. |
| Spymaster | Complete a major story mission involving the Shinobi. Its details remain open. |

| Tier | Job | Required mastery | Skill set |
|---|---|---|---|
| I | Ashigaru | — | Battle Tech |
| I | Archer | — | Aim |
| I | Herbalist | — | Herbal Tech |
| I | Monk | — | Monk Tech |
| I | Scout | — | Steal |
| II | Samurai | 2 Ashigaru | Samurai Tech |
| II | Sniper | 2 Archer | Sniper Tech |
| II | Physician | 2 Herbalist | Medicine |
| II | Warrior Monk | 2 Monk | Monk Tech |
| II | Shinobi | 2 Scout | Shinobi Tech, Assassinate |
| III | Kensei | 1 Samurai + 1 Warrior Monk | Samurai Tech, final techniques |
| III | Spymaster | 1 Shinobi + 1 Sniper | Assassinate, final techniques |
| III | Gunner | 1 Sniper + 1 Samurai | Sharpshoot, final techniques |

Track the job credited for mastery separately from the displayed skill set. Monk and Warrior Monk share a menu, yet Kensei requires Warrior Monk mastery. The protagonist follows the same mastery requirements as other retainers.

## Battlefield movement

Both sides may move through friendly units and any KO unit. Standing opponents block passage. Units cannot end movement on another unit.

## Critical hits

Each successful damaging action on either side has a 10% chance to score a critical hit. Critical hits display a distinct impact and floating gold lettering below the damage digits. Combat indicators use stylized pixel lettering without a speech bubble.

## Presentation and controls

Aim for the warmth of a handheld RPG with larger modern graphics. Target 16:9 at 1280×720 with a provisional 640×360 pixel grid and nearest-neighbor integer scaling. Use restrained parchment colors for the atlas, with green and ochre land, blue water and dark earth roads. Roads stay static with no route preview. Plan for three to seven variants per season later. Keep terrain rules independent of seasonal art.

| Action | Keyboard | Controller intent |
|---|---|---|
| Navigate | W A S D | D-pad |
| Depart / return caret to avatar | J / K | A / B |
| Scroll map north / south | Q / E | L / R |
| Start / select | Return / right Shift | Start / Select |

Hold Space for 4× game speed. This keyboard shortcut is separate from the handheld controls. Turbo accelerates the whole game, including music, sound effects, held cursor movement and animations. The long-term goal is to support save states during play.

John plays exclusively by keyboard. Design around the ten handheld inputs. Rebinding and controller support come later. Pressing J on a destination starts travel immediately with a rise and downward strike of the tantō. The map ignores mouse input. WASD moves a downward-pointing tantō freely. It gently attracts to nearby locations and the map scrolls vertically as it approaches the top or bottom edge. See [Development](DEVELOPMENT.md) for the implemented subset.

### Double Sword

Shinobi teaches a permanent passive that Ashigaru, Samurai, Kensei, Scout, Shinobi and Spymaster can equip alongside a secondary technique. Ordinary attacks resolve two full-strength hits with independent accuracy, critical rolls and feedback. There is no Speed penalty. A first-hit KO ends the action. Special techniques keep their own damage rules. Both swords teach abilities.

All six jobs share a drawn pair while idle, moving and fighting. Samurai has a longer follow-through. Kensei replaces its single-sword draw and return with a fast pair, crossing silver flashes and an afterimage. Victory raises both swords. Scout shares Ashigaru’s animation set, Shinobi shares Samurai’s, and Spymaster shares Kensei’s, including the spinning leap.

### Weapon selection

The first four weapons are Tanto, Wakizashi, Katana and Dai-katana. Each has its own appearance, carried art and sprite dimensions. Job animations adapt to the equipped artwork in each hand.

For playtesting, all six sword jobs can freely select any of the four in either unlocked slot, including identical pairs. Default loadouts, bonuses and lessons are provisional. See [Development](DEVELOPMENT.md) for current values.

### Quicksave

One persistent quicksave slot. F5 overwrites it and F9 restores it without confirmation, including during travel and combat. Preserve pending actions and random outcomes. Show brief feedback without blocking play.
