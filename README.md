# Castle Tycoon: Foundation Build (v0.3)

A medieval/fantasy Roblox tycoon under a purple, pixel-moon night sky. Every player gets a muddy camp with a small plain stone and a peasant mining it. Earn gold, upgrade the rock and the peasant, hunt monsters outside your walls, and build your camp up into a full castle.

All parts, models and UI are built from code, so you don't need to model anything in Studio to test it.

---

## Setup

### Option A: open the ready-made place (fastest)
1. Open **Roblox Studio**.
2. **File → Open from File…** and choose `CastleTycoon.rbxlx`.
3. Press **Play** (F5). The world, castles and monsters are generated when the game starts. In edit mode the map looks empty; that's expected.
4. To keep it as your game, use **File → Save to Roblox As…**

### Option B: add the scripts to your own place by hand
1. In Studio, create a new **Baseplate** place.
2. Turn on **View → Explorer** and **View → Properties**.
3. Create these objects (right-click → Insert Object) and paste in the code from the matching file in `src/`:

```
ReplicatedStorage
└── TycoonShared            (Folder)
    ├── Config              (ModuleScript)  ← Config.lua
    ├── Economy             (ModuleScript)  ← Economy.lua
    └── Format              (ModuleScript)  ← Format.lua

ServerScriptService
└── TycoonServer            (Folder)
    ├── GameServer          (Script)        ← GameServer.server.lua
    ├── Build               (ModuleScript)
    ├── CastleBuilder       (ModuleScript)
    ├── CombatService       (ModuleScript)
    ├── MiningService       (ModuleScript)
    ├── MobModels           (ModuleScript)
    ├── MobService          (ModuleScript)
    ├── PlayerData          (ModuleScript)
    ├── PlotBuilder         (ModuleScript)
    ├── PlotManager         (ModuleScript)
    ├── Remotes             (ModuleScript)
    ├── UpgradeService      (ModuleScript)
    └── WorldBuilder        (ModuleScript)

StarterPlayer
└── StarterPlayerScripts
    ├── TycoonUI            (LocalScript)   ← TycoonUI.client.lua
    ├── TycoonVisuals       (LocalScript)   ← TycoonVisuals.client.lua
    └── SkyMoon             (LocalScript)   ← SkyMoon.client.lua
```

- Names must match exactly (`GameServer`, not `GameServer.server`). The `.server` / `.client` part of a file name only tells you which kind of script to make.
- Only **GameServer** is a normal Script. Everything else in `TycoonServer` is a **ModuleScript**.
- You don't need to create RemoteEvents. The game makes them itself in `ReplicatedStorage > TycoonRemotes`.

4. Press **Play**.

### Testing with several players
In Studio, go to **Test → Clients and Servers**, choose 2 players and click **Start**. Each player gets their own castle plot. A server has 4 plots.

---

## How to play
| Action | How |
|---|---|
| Earn gold automatically | Your peasant mines the rock on its own |
| Upgrade the rock | Press **E** at the rock |
| Upgrade the peasant (incl. outfits) | Press **F** at the peasant |
| Build the castle | Walk onto the **glowing golden pad** in your courtyard |
| Forge a better sword | Press **E** at the anvil in the **Blacksmith** (left side of the yard) |
| See goals and achievements | Click the **Chronicle** book on the left |
| Fight monsters | Leave through the gate, cross the road, and click to swing your sword |
| Watch out | Dying costs **75%** of the gold you're carrying |

---

## Features in this build

### Plot → castle
- 4 plots per server; you get one automatically when you join, and you spawn at your own gate
- Each plot has its own banner color (Crimson, Azure, Emerald, Amber) and a sign showing the owner's name
- You start with a mud plot, a canvas tent, a campfire and a crate
- **8 castle stages**, bought in order on the build pad. Each one rises out of the ground with an animation:
  1. Wooden Palisade
  2. Stone Walls: replaces the palisade, turns the mud to grass and adds a cobblestone path
  3. Watchtowers: 4 corner towers with roofs in your color, arrow slits and doors
  4. **Blacksmith** (3,500 gold, about 12 minutes in): an open forge on the left side of the yard with glowing coals, fire, a smoking chimney, an anvil with a red-hot blade, a water barrel, a weapon rack and a hanging sign. Unlocks sword upgrades.
  5. Gatehouse: pillars, arch, raised portcullis, open gates and your emblem
  6. Great Keep: replaces the tent camp; stepped gables, glowing windows and a door
  7. Banners & Torches: wall banners, tower flags, burning torches and braziers
  8. Wizard's Spire: tall tower with glowing rune rings and a floating arcane orb
- Every stage permanently increases **all** your gold income, up to x2.00 with the full castle
- The build pad shows the next stage, its price and its bonus, and disappears when the castle is complete

### Mysterious rock + peasant (the "conveyor")
- The rock starts as a **small, plain gray stone**: no crystals, no glow
- A peasant in a straw hat swings a pickaxe at it on a timer. Each hit pays gold.
- The rock **grows and gets flashier with every upgrade**, and the peasant steps back automatically so his pickaxe still reaches it
- Each hit plays a swing animation, shakes the rock, throws sparks and shows a floating `+gold` number
- Critical hits show an orange **CRIT!** for 5x gold

### Rock upgrades
- **Rock Tier** (7 tiers). Each tier is bigger and flashier and raises gold per hit:

| Tier | Look |
|---|---|
| Plain Stone | Small gray rock, nothing else |
| Amethyst Heart | Purple-tinted, 2 dull glass crystals, faint glow |
| Emerald Monolith | 3 glowing crystals + crown crystal, light, first sparkles |
| Sunfire Crystal | Sandstone body, 5 crystals, brighter |
| Frostveil Shard | Glacier-ice body, 6 crystals, **spinning halo** of light |
| Starfall Meteorite | Basalt body, 7 crystals, halo + **3 orbiting shards** |
| Dragon's Heart | Glowing cracked-lava body, 9 crystals, halo, 5 orbiters, **on fire** |

- **Arcane Enchantment** (25 levels): +10% gold per hit per level. Every level also makes the rock 1.2% bigger, a little brighter and more sparkly, and adds one glowing rune to a magic circle on the ground around it.

### Peasant upgrades
- **Pickaxe** (7 tiers): Wooden → Stone → Iron → Golden → Mithril → Runic → Dragonglass. Multiplies gold per hit (up to x13), and the pickaxe head changes look.
- **Swing Speed** (15 levels): from one swing every 2.0s down to every 0.41s
- **Lucky Strike** (16 levels): up to a 40% chance of a 5x critical hit
- **Royal Wardrobe** (7 outfits): new clothes, a new title above his head, and bonus XP for **you** from slaying monsters:

| Outfit | Look | XP bonus |
|---|---|---|
| Peasant | Brown tunic, straw hat | 0% |
| Villager | Green tunic, red cap | +5% |
| Squire | Blue tabard, leather cap | +10% |
| Man-at-Arms | Chainmail, iron helmet, red tabard | +15% |
| Knight | Plate armor, plumed helm, blue cape, shoulder plates | +20% |
| Royal Guard | Crimson and gold, crowned helm, red cape | +25% |
| **Black Knight** | Black armor, horned helm with glowing red visor, black cape | +35% |

### Monsters outside the walls
- **Rat Warrens** (west): 8 Giant Rats. Fast and weak (40 HP), bite for 6 damage, worth 10 gold.
- **Cursed Graveyard** (east): 6 Skeleton Warriors with glowing eyes, rusty blades and shields. 120 HP, hit for 14 damage, worth 40 gold.
- Monsters wander their zone, chase players who get close, attack, and fight back against whoever hits them
- Monsters never leave their zone, so castles are always safe
- Health bars, a red flash and knockback when hit, and floating damage numbers
- Killed monsters fall apart into pieces and respawn after a few seconds
- Monster gold is also multiplied by your castle bonus

### Combat, swords and the Blacksmith
- You start with a **Wooden Sword**, held upright in your hand
- Click to slash (default slash animation and sound). Hits are checked on the server and land on monsters in front of you within 8 studs.
- No PvP
- **Sword upgrades** are forged at the Blacksmith's anvil, in order. Each sword has a **rarity** (Common → Uncommon → Rare → Epic → Legendary → Mythic):

| Sword | Rarity | Damage | Cost | Look |
|---|---|---|---|---|
| Wooden Sword | Common | 25 | start | Carved wood, rope-tied guard |
| Iron Sword | Uncommon | 40 | 1K | Dull iron |
| Steel Longsword | Uncommon | 60 | 3K | Long, bright steel |
| Knight's Blade | Rare | 85 | 8K | Steel with gold guard, blue grip |
| Silver Moonblade | Rare | 120 | 20K | Silver with a glowing blue edge line |
| Runeblade | Epic | 170 | 50K | Dark steel, glowing purple runes, gems |
| Dragonfang | Epic | 240 | 120K | Red blade, bone guard, glowing orange |
| Kingsguard Greatsword | Legendary | 340 | 300K | Huge, gold guard, ruby, sparkles |
| **Excalibur** | Mythic | 500 | 1M | White-silver blade, glowing cyan core, glowing golden runes, sapphire gems, sparkles and light |

- The forge panel lists every sword with a colored rarity tag and shows which ones you've forged, which is equipped, which is next, and which are locked
- A newly forged sword replaces the old one, and goes straight into your hand if you were holding a sword

### Health, death and experience
- **Health bar** in the bottom-left corner, always visible (Roblox's default one is hidden). Color by health:
  - green above 75%
  - light green at 75%
  - orange at 50%
  - red at 25% or less, where it also pulses
- **Dying** costs you **75%** of the gold you're carrying (change `DeathGoldLoss` in Config)
- **Experience:** only slaying monsters gives XP (rats 10, skeletons 35, plus your peasant's outfit bonus). Floating "+XP" and "LEVEL UP!" text appears when you earn it.
- **Level bar** under the health bar shows your level and XP towards the next one. Level also appears on the leaderboard. Levels don't give rewards yet.

### The Chronicle (book button)
- The upgrade buttons on the left are gone. The rock, peasant and Blacksmith panels now open with E or F next to them.
- A leather **book** on the left opens the **Royal Chronicle**, which has two tabs:
  - **Goals**: your next steps with progress bars. Next castle building, next rock tier, Blacksmith or next sword, next outfit, next level, and your next achievement.
  - **Achievements**: 22 deeds such as *Rat Catcher*, *Grave Warden*, *Master Builder*, *Heart of the Dragon*, *The Black Knight*, *The Once and Future King* (wield Excalibur) and *Millionaire*. Each has a progress bar, and completed ones turn gold.
- A gold pop-up says "Achievement unlocked", and a red badge on the book counts the ones you haven't looked at yet

### Interface
- Gold counter with a coin icon and a little bounce whenever gold goes up
- Income per second and current castle bonus
- "Next build" goal tracker under the gold bar
- Rock / Peasant / Castle panels styled like parchment, with level, current effect, next effect and price for each upgrade. Buy buttons turn green when you can afford them and red when you can't.
- Toast notifications for purchases, errors and the welcome message
- Leaderboard shows Gold and Castle stage
- The panel scales down on small screens (phones)

### World
- **Purple night sky**, now twice as bright (`ExposureCompensation = 1`): purple atmosphere and horizon, stars, a soft purple color grade, and Roblox's default sun and moon hidden
- **Pixel-art moon**: a big chunky moon with 3-tone shading, craters and a dithered glow, drawn from colored squares (no image upload needed). It stays fixed in the sky behind the castles, and buildings can block it.
- The King's Road connects every castle gate to both monster zones
- **Road lanterns**: hanging iron lanterns on wooden posts, zig-zagging along both sides of the road, each lighting the road with warm light. Gaps are left where paths cross the road.
- Signposts at each zone, a forest line, a dead-tree graveyard with tombstones, crosses, wisps and an iron fence, and a rat warren with holes, mounds, bones and broken crates

### Under the hood
- The server checks every purchase, so the client can't cheat prices
- All balance numbers are in one file: `Config`
- All formulas are in one file: `Economy`, shared by the server and the UI
- Visual effects run on each player's computer for smooth animation, and are skipped when you're far away
- Plots reset when their owner leaves

---

## Not included yet (on purpose)
- **Saving progress.** There's no DataStore yet; progress resets when you leave. Add it when you're ready to publish.
- Rebirths, gamepasses, pets, sword upgrades, quests, sounds and music

---

## Tweaking the game
Open `ReplicatedStorage > TycoonShared > Config`:
- `RockTiers`, `PickaxeTiers`: names, prices, gold, colors
- `Upgrades`: max levels, costs, how strong each level is
- `CastleStages`: prices and bonuses
- `Mobs`: health, damage, speed, rewards, respawn time
- `MobZones`: how many monsters, where they live
- `Swords`, `Rarities`: every sword's rarity, damage, price and look
- `Outfits`: the peasant's outfits, prices and XP bonuses
- `Sword`: swing range, cooldown and grip angle (`GripTilt`)
- `Achievements`: add or change achievements
- `Leveling`: how much XP each level needs
- `DeathGoldLoss`: share of gold lost on death
- `Sky`: time of night, sky and ambient colors, moon size, position, colors and pixel count
- `Lanterns`: spacing, brightness and color of the road lanterns
- `PlotCount`: castles per server

To use your own models instead of the generated ones, edit the builder function for that piece (for example `builders.Keep` in `CastleBuilder`) so it clones your model into `model`.

## File overview
| File | What it does |
|---|---|
| `Config` | Every balance number |
| `Economy` | Costs, gold-per-hit, speed, crit and bonus math |
| `Format` | Number formatting (1.2K, 3.4M…) |
| `GameServer` | Starts everything and handles players joining and leaving |
| `Remotes` | Creates the RemoteEvents |
| `PlayerData` | Player stats, attributes and leaderboard |
| `Build` | Part helpers and the rise and fade animations |
| `PlotBuilder` | Floor, rock, peasant, camp, sign and build pad |
| `CastleBuilder` | The 7 castle stages |
| `PlotManager` | Plot claiming, build pad purchases, prompts and reset |
| `UpgradeService` | Rock and peasant upgrade purchases |
| `MiningService` | The peasant mining loop |
| `MobModels` | Rat and skeleton models |
| `MobService` | Monster spawning, AI, damage, rewards and respawn |
| `CombatService` | The sword |
| `WorldBuilder` | Ground, lighting, roads, zones and decoration |
| `TycoonUI` | All the on-screen UI |
| `TycoonVisuals` | Swing animation, sparks, floating numbers and spinning rock effects |
| `SkyMoon` | The pixel-art moon |

## Changelog
**v0.3**
- Fixed the sword's grip so the blade stands upright
- New castle stage: **Blacksmith** (after the Watchtowers, about 12 minutes in)
- **9 swords** with rarities, ending in Excalibur. Forged at the Blacksmith.
- **Royal Wardrobe** peasant upgrade: 7 outfits ending as the Black Knight, each giving bonus XP
- **Experience and levels** from slaying monsters
- **Health bar and level bar**, always visible in the bottom left. The health bar changes color as you lose health.
- Dying costs 75% of the gold you're carrying
- The left-side upgrade buttons are replaced by the **Chronicle** book (goals and achievements)
- The sky is twice as bright

**Known balance issue:** a simulation of a typical player completes the **whole castle by about minute 13**. The upgrade multipliers stack so fast that income explodes after about minute 11. The next update should be an economy rebalance.

**v0.2**
- The rock starts small and plain, and grows flashier with every Rock Tier and Arcane Enchantment level (rune circle, halo, orbiting shards, flames). The peasant repositions as it grows.
- Knight's Sword replaced by a Wooden Sword (same damage)
- Purple night sky with a pixel-art moon (new `SkyMoon` LocalScript)
- Lanterns along the King's Road
- Tier 1 renamed from "Mysterious Stone" to "Plain Stone"
