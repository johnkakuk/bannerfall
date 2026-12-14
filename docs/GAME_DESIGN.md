# Bannerfall • Game design

Bannerfall is a single-player tactical RPG set in Sengoku Japan. The player starts as a samurai serving a daimyo, earns independent command, inherits the clan after the lord dies and seeks to unify Japan. The reference is the handheld rhythm of Final Fantasy Tactics Advance. Use original characters, writing, maps, interfaces and artwork.

## Campaign and play loop

1. **Retainer.** Serve the daimyo, recruit companions and earn trust through local commissions.
2. **Captain.** Lead a company, fight larger engagements and claim territory for the lord.
3. **Succession.** The daimyo dies. Secure leadership of a divided clan. The cause of death and historical cast remain open.
4. **Unification.** Compete with rival clans for territory across Japan. Exact victory conditions remain open.

Travel between towns, hear rumors and accept work at a pub, choose a fighting party or dispatch a retainer, then use the rewards to develop the clan. Keep overland decisions consequential. A detour can finish a dispatch or bring a rival to the same town.

### Map and time

The full map follows Japan's shape. Unlock new locations progressively and let the player choose among valid sites so campaigns vary. The balance between fixed historical towns and movable locations is open. The playable map is a stylized vertical Japan scroll with muted colors and enlarged Kansai. Its 28 fixed destinations include seven towns, four forests, four plains, four mountain sites, four river sites and five unmarked blue dots. All sites of a given type share art. Blue dots are travel stops. Placement rules remain open.

Selecting a destination computes a shortest route. Each completed road advances one day. After clan wars unlock, rival avatars sometimes emerge from uncontrolled locations and travel on that same clock. Simultaneous arrival at a location triggers battle. Crossing on a road has no agreed encounter rule.

### Mission board and clan

Every town or city has a pub for taking missions, reading rumors and abandoning active work. Rumors provide lore, history and mechanical hints.

| Type | Resolution |
|---|---|
| Standard | The clan fights a story or repeatable battle in person. |
| Territory | Win a battle in person to gain control of the location. |
| Dispatch | Select one member who becomes unavailable until a specified number of travel days, enemies defeated by the remaining party, or battles won has elapsed or been reached. |

The clan dashboard shows selectable character sprites and the selected member's stats. Support job changes, equipment, active abilities and dismissal. The supplied roster screenshot informed the selection flow. No original game files are required.

## Character development

Humans only. No judges, laws, law cards or fantasy monsters. Historically appropriate wildlife encounters are possible. Combat is turn-based on an isometric grid. Initiative, elevation, facing, deployment, damage and balance are still design work.

| Innate attribute | Influences |
|---|---|
| Strength | Physical damage |
| Agility | Movement, evasion and turn frequency |
| Dexterity | Accuracy, technical skills and stealing |
| Intelligence | Medicine, healing and tactical abilities |

Keep proficiency separate per member and job. Switching preserves previous training while the new profession uses its own proficiency. Costs, growth rates and stat formulas remain open. Job restrictions govern equipment. Some items grant techniques while worn. Earn ability points through battles and missions until mastery permits compatible use without that item. Borrowed abilities do not count toward unlocks.

### Job tree

Each number counts distinct abilities mastered by the same character in the named job. Tier I is open. **Every Tier III job also requires a mission unlock.** Whether those missions unlock access clan-wide remains open.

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

Track the job credited for mastery separately from the displayed skill set. Monk and Warrior Monk share a menu, yet Kensei requires Warrior Monk mastery. Decide how the protagonist's starting samurai status interacts with Tier II prerequisites before implementing recruitment.

## Presentation and controls

Aim for the warmth of a handheld RPG with larger modern graphics. Target 16:9 at 1280×720 with a provisional 640×360 pixel grid and nearest-neighbor integer scaling. Use restrained parchment colors for the atlas, with green and ochre land, blue water and dark earth roads. Roads stay static with no route preview. Plan for three to seven variants per season later. Keep terrain rules independent of seasonal art.

| Action | Keyboard | Controller intent |
|---|---|---|
| Navigate | W A S D | D-pad |
| Depart / return caret to avatar | J / K | A / B |
| Scroll map north / south | Q / E | L / R |
| Start / select | Return / right Shift | Start / Select |

Hold Space for 4× game speed. This keyboard shortcut is separate from the handheld controls. Music and cues keep their normal pitch and tempo.

John plays exclusively by keyboard. Design around the ten handheld inputs. Rebinding and controller support come later. Pressing J on a destination starts travel immediately with a rise and downward strike of the tantō. The map ignores mouse input. WASD moves a downward-pointing tantō freely. It gently attracts to nearby locations and the map scrolls vertically as it approaches the top or bottom edge. See [Development](DEVELOPMENT.md) for the implemented subset.
