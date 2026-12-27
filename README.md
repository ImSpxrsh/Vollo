<p align="center">
  <a href="https://hackclub.com/"><img src="https://assets.hackclub.com/flag-standalone.svg" alt="Hack Club" height="56"></a>
</p>

<h1 align="center">Voll</h1>

<p align="center">
  A smiley ball never stops rolling. Build the road before it gets there.
</p>

<p align="center">
  <a href="https://web.mit.edu/sparshr/www/voll4/"><b>Play Voll 4 in your browser</b></a>,
  <a href="https://xxsparshroy.itch.io/vollo">itch.io page</a>,
  <a href="itch/voll_trailer.mp4">Trailer</a><br>
  Made in Godot 4 for <a href="https://haven.hackclub.com/">Hack Club Haven</a> Princeton
</p>

<p align="center">
  <a href="https://web.mit.edu/sparshr/www/voll4/"><img src="itch/voll_trailer.gif" alt="Voll rolls through a forest course while trampolines, ramps and floors are placed ahead of it" width="640"></a>
</p>

Voll rolls on its own and keeps speeding up. You can't steer it. You can only place pieces in its path, and each one
crumbles after a few seconds. A trampoline bounces it over danger, a ramp launches it or sends it into a dive, and a floor
bridges a gap.

If it falls off the bottom of the screen, it bounces back for the price of a heart. You have three.

## Ways to play

| Mode | What you do |
|---|---|
| Endless run | Go as far as you can. Three warm-up levels lead into random ones, with a new level every 60 m |
| Story | Carry the last light home through the four chapters of *The Lantern Road* |
| Versus | Race a friend in split screen, or a bot on Easy, Normal, Hard or Extreme |
| Ghost race | Race a saved replay of one of your own runs |
| Map builder | Lay out walls, spikes, enemies and coins, then play your course |
| Community maps | Play courses other players made, and publish your own |

<p align="center">
  <img src="itch/screenshots/02_gameplay.png" alt="An endless run at 70 metres, with Voll in a shield bubble on a ramp" width="49%">
  <img src="itch/screenshots/03_versus.png" alt="A split-screen race between a player and a bot" width="49%"><br>
  <img src="itch/screenshots/05_gameplay.png" alt="Voll bouncing over a wall toward a devil ball in the Pixel Homestead level" width="49%">
  <img src="itch/screenshots/04_varieties.png" alt="The varieties menu, with twelve balls to unlock" width="49%">
</p>

## Controls

| Action | Player 1 | Player 2, keyboard | Player 2, gamepad |
|---|---|---|---|
| Aim | Mouse | Arrow keys | Left stick |
| Place a piece | Left click | Enter | A |
| Trampoline, ramp, floor | 1, 2, 3 | `,` `.` `/` | X to cycle |
| Flip the ramp | R | `'` | Y |
| Pause | Esc or P | | |
| Restart | Space | | |
| Hide the hotbar | Shift | | |

**Tips.** Land on a devil ball to squash it. Bounce close to a hazard for a clutch combo, worth up to x5. Look out for
shields, slow-motion clocks and speed boosters.

## Extras

- **Unlocks.** Voll starts yellow, and 11 awards unlock 11 more colors. Coins buy five permanent upgrades, plus custom paint and trails in the
  wardrobe.
- **Online play.** An account needs only a name and a password. It gives you the leaderboard and map publishing, and your
  progress follows you between devices.
- **Replays.** The game keeps your last 15 runs and matches.
- **Your own music.** Add MP3, Ogg Vorbis or WAV files under Settings, then Soundtrack. Desktop builds also accept M4A
  when FFmpeg is installed.
- **Sharing maps.** Export a map as JSON from the builder, or open someone else's with Community Maps, then Upload Map.
- **Comfort options.** High-contrast hazards and reduced motion.

## Run it from source

You need [Godot 4.7](https://godotengine.org/).

```bash
git clone https://github.com/ImSpxrsh/Vollo.git
```

Open `godot/project.godot` in Godot and press **F5**.

To run the tests from the repository root:

```bash
godot --headless --path godot --script res://tests/run_tests.gd
```

To export the web version, follow [`itch/ITCH_PAGE.md`](itch/ITCH_PAGE.md). To host your own leaderboard and community maps
on Supabase, follow [`server/README.md`](server/README.md).

## Repository

```
godot/              the game
  autoload/           game state, saves, audio, soundtrack and leaderboard
  scenes/game/        ball, camera, piece placement, versus, bots and replays
  scenes/chunks/      level generation
  scenes/items/       trampoline, ramp and floor
  scenes/obstacles/   hazards and pickups
  scenes/story/       The Lantern Road
  scenes/ui/          menus, shop, map builder and tutorial
  tests/              regression tests
server/             Supabase setup for accounts, scores and maps
itch/               store page text, screenshots, trailer and web build
assets/             source art
```

## Team

| | |
|---|---|
| Andrew Ayan Shah | Art lead |
| Sparsh Roy | Technical development lead |
| Adharv Pemmasani | Project manager; music, audio, sound effects and testing lead |

Thanks to [NJ Hackers](https://nj-hackers.vercel.app/) and [Hack Club](https://hackclub.com/) for helping us make this.

## Use of AI

- We used AI while brainstorming which game engine to choose (Unity, Unreal Engine or Godot).
- AI corrected English and grammar.
- AI helped with the 30 tests used to train the bot.
- Claude was used for many of the bug fixes, and it helped develop and train the computer-controlled opponent. Training ran
  locally on an M5 MacBook Pro.

## Credits

The Voll background theme was written and sung by the team. The songs in the gameplay playlist are by Don Toliver and belong
to their rights holders. Some images were found online and belong to their original artists. Menus use
[Maaack's Godot Menus Template](godot/addons/maaacks_menus_template/LICENSE.txt) (MIT).

<details>
<summary>Art sources and references</summary>

**Characters and emoji**

- [Rhos Vector Emojis](https://rhosgfx.itch.io/vector-emojis)
- 49Wolf Smileys [Pack 1](https://49wolf.itch.io/smileys-pack-1) and [Pack 2](https://49wolf.itch.io/smileys-pack-2)
- [kuteken Pixel Art Emoji](https://kuteken.itch.io/pixel-art-emoji)
- [110 Free Pixelmojis](https://gabl18.itch.io/110-free-pixelmojis)
- [actuallyKron Free Emoji Pack](https://actuallykron.itch.io/free-emoji-pack)
- [Pixymoji](https://spicygame.itch.io/pixymoji)
- [Simply Expressive](https://splendiddog.itch.io/simply-expressive)
- OpenGameArt: [100 smiley faces](https://opengameart.org/content/100-smiley-faces),
  [Icy Tower demon sprites](https://opengameart.org/content/icy-tower-demon-sprites),
  [emojis](https://opengameart.org/content/emojis)

**Platformer pieces**

- [Kenney](https://kenney.nl/assets): [Platformer Pack Redux](https://kenney.nl/assets/platformer-pack-redux),
  [New Platformer Pack](https://kenney.nl/assets/new-platformer-pack), [Jumper Pack](https://kenney.nl/assets/jumper-pack),
  [Platformer Art Deluxe](https://kenney.nl/assets/platformer-art-deluxe)
- [DoughnutDev Platformer Asset Pack](https://doughnutdev.itch.io/platformer-assetpack)
- itch.io CC0 collections: [sprites](https://itch.io/game-assets/tag-cc0/tag-sprites),
  [pixel art](https://itch.io/game-assets/tag-cc0/tag-pixel-art)

**Input prompts**

- [Mr. Breakfast's Free Prompts](https://mrbreakfastsdelight.itch.io/mr-breakfasts-free-prompts)
- Kenney [Input Prompts](https://kenney-assets.itch.io/input-prompts) and
  [Input Prompts Pixel 16×](https://opengameart.org/content/input-prompts-pixel-16%C3%97)
- [DevMajoris Input Icons Pack](https://devmajoris.itch.io/input-icons-pack)
- [vegaboo Game Prompts](https://vegaboo.itch.io/game-prompts)
- [PrototypeGames 16×16 Input Prompts](https://prototypegames.itch.io/16x16-input-prompts)
- [Simple Keyboard Input Prompts](https://pixel-3d-x.itch.io/simple-keyboard-input-prompts)

**Backgrounds**

- [Stardew Valley digital art wallpaper](https://c4.wallpaperflare.com/wallpaper/91/36/840/stardew-valley-digital-art-chickens-night-daylight-hd-wallpaper-preview.jpg)
- [2D farm of Stardew Valley wallpaper](https://wallpapers.com/images/hd/2d-farm-of-stardew-valley-zjvtjx1huj3uhdbi.jpg)
- Google Images results:
  [1](https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRM9gVQDYBI0T5xotgybOJadZQxK-RIaLGh3hd0H4-X7-vQH9owy7rhY2w&s=10),
  [2](https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRBY1z-zqHebrE63rLCDS0JDK_3CUUZ664y9qK5NwjHVw&s=10)

[`itch/ASSET_ALTERNATIVES.md`](itch/ASSET_ALTERNATIVES.md) lists free replacements for each kind of sprite.

</details>
