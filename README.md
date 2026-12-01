# Castle Tycoon: Foundation Build (v0.1)

A medieval/fantasy Roblox tycoon. Every player gets a muddy camp with a glowing mysterious rock and a peasant mining it. Earn gold, upgrade the rock and the peasant, hunt monsters outside your walls, and build your camp up into a full castle.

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
    └── TycoonVisuals       (LocalScript)   ← TycoonVisuals.client.lua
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
| Upgrade the rock | Press **E** at the rock, or click **Rock** on the left |
| Upgrade the peasant | Press **F** at the peasant, or click **Peasant** |
| Build the castle | Walk onto the **glowing golden pad** in your courtyard |
| See the castle plan | Click **Castle** on the left |
| Fight monsters | Leave through the gate, cross the road, and click to swing your sword |

---

## Features in this build

### Plot → castle
- 4 plots per server; you get one automatically when you join, and you spawn at your own gate
- Each plot has its own banner color (Crimson, Azure, Emerald, Amber) and a sign showing the owner's name
- You start with a mud plot, a canvas tent, a campfire and a crate
- **7 castle stages**, bought in order on the build pad. Each one rises out of the ground with an animation:
  1. Wooden Palisade
  2. Stone Walls: replaces the palisade, turns the mud to grass and adds a cobblestone path
  3. Watchtowers: 4 corner towers with roofs in your color, arrow slits and doors
  4. Gatehouse: pillars, arch, raised portcullis, open gates and your emblem
  5. Great Keep: replaces the tent camp; stepped gables, glowing windows and a door
  6. Banners & Torches: wall banners, tower flags, burning torches and braziers
  7. Wizard's Spire: tall tower with glowing rune rings and a floating arcane orb
- Every stage permanently increases **all** your gold income, up to x2.00 with the full castle
- The build pad shows the next stage, its price and its bonus, and disappears when the castle is complete

### Mysterious rock + peasant (the "conveyor")
- A big colored rock made of stone chunks with glowing crystals, a light and rising sparkles
- A peasant in a straw hat swings a pickaxe at it on a timer. Each hit pays gold.
- Each hit plays a swing animation, shakes the rock, throws sparks and shows a floating `+gold` number
- Critical hits show an orange **CRIT!** for 5x gold

### Rock upgrades
- **Rock Tier** (7 tiers): Mysterious Stone → Amethyst Heart → Emerald Monolith → Sunfire Crystal → Frostveil Shard → Starfall Meteorite → Dragon's Heart. Each tier changes the rock's color and size and raises gold per hit.
- **Arcane Enchantment** (25 levels): +10% gold per hit per level

### Peasant upgrades
- **Pickaxe** (7 tiers): Wooden → Stone → Iron → Golden → Mithril → Runic → Dragonglass. Multiplies gold per hit (up to x13), and the pickaxe head changes look.
- **Swing Speed** (15 levels): from one swing every 2.0s down to every 0.41s
- **Lucky Strike** (16 levels): up to a 40% chance of a 5x critical hit

### Monsters outside the walls
- **Rat Warrens** (west): 8 Giant Rats. Fast and weak (40 HP), bite for 6 damage, worth 10 gold.
- **Cursed Graveyard** (east): 6 Skeleton Warriors with glowing eyes, rusty blades and shields. 120 HP, hit for 14 damage, worth 40 gold.
- Monsters wander their zone, chase players who get close, attack, and fight back against whoever hits them
- Monsters never leave their zone, so castles are always safe
- Health bars, a red flash and knockback when hit, and floating damage numbers
- Killed monsters fall apart into pieces and respawn after a few seconds
- Monster gold is also multiplied by your castle bonus

### Combat
- Every player gets a **Knight's Sword** each time they spawn
- Click to slash (default slash animation and sound). Hits are checked on the server and land on monsters in front of you within 8 studs.
- No PvP

### Interface
- Gold counter with a coin icon and a little bounce whenever gold goes up
- Income per second and current castle bonus
- "Next build" goal tracker under the gold bar
- Rock / Peasant / Castle panels styled like parchment, with level, current effect, next effect and price for each upgrade. Buy buttons turn green when you can afford them and red when you can't.
- Toast notifications for purchases, errors and the welcome message
- Leaderboard shows Gold and Castle stage
- The panel scales down on small screens (phones)

### World
- Grass ground, warm afternoon lighting with atmosphere haze
- The King's Road connects every castle gate to both monster zones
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
- `Sword`: damage, range, cooldown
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
| `TycoonVisuals` | Swing animation, sparks and floating numbers |
