# zxc_roundabout

<p align="center">
  <a href="https://shop.zxcaotic.com"><img alt="Shop: shop.zxcaotic.com" src="https://img.shields.io/badge/shop-shop.zxcaotic.com-d8402f?style=for-the-badge"></a>
  <a href="https://github.com/zxcaotic/zxc_roundabout/releases/latest"><img alt="Download the latest release" src="https://img.shields.io/github/v/release/zxcaotic/zxc_roundabout?style=for-the-badge&label=download&color=1c9a8f"></a>
  <a href="https://discord.gg/ZMy7gmz38y"><img alt="Discord" src="https://img.shields.io/badge/discord-join-5865F2?style=for-the-badge&logo=discord&logoColor=white"></a>
</p>

![zxc Roundabout: kick it, hold on, hang out](docs/hype.gif)

A playground roundabout for FiveM. Friends push, riders hold on, and the faster it turns the harder it pulls, until somebody flies off.

Free and open: every Lua file, the page and the texts can be read and changed.

## What it does

- **Six places.** Stand between the handles, sit on the floor or hang out over the edge. Each position holds differently and scores differently.
- **Two ways to push.** Heave the handles from the ground, or kick off with one foot while riding.
- **A real pull.** The speed decides how hard it pulls outwards. Grip runs out, holding tight saves it, and an empty grip throws the rider off.
- **Points and a record.** Every roundabout remembers its fastest ride and who was on it.
- **Three cameras:** the normal one, one that turns along with the rider, and one that watches from the grass.
- **Dizziness** after a fast ride.
- **Own model, own animations and own sounds**, made for this script.
- **23 languages**, picked from `setr ox:locale` or set in the config.
- **Nothing to install besides the folder:** no item, no SQL, no library.
- **Update notice:** the server console tells you when a newer version is out. `Config.VersionCheck = false` turns it off.

One roundabout stands in Mirror Park from the start. Put up more in the game with `/roundabout`.

## Install

1. Download `zxc_roundabout.zip` from the [latest release](https://github.com/zxcaotic/zxc_roundabout/releases/latest) and unpack it into your `resources` folder.
2. Add this line to `server.cfg`:

   ```cfg
   ensure zxc_roundabout
   ```

3. Restart the server.

It needs OneSync and server build 7290 or newer. If you use GitHub's green *Code* button instead, rename the folder from `zxc_roundabout-main` to `zxc_roundabout`.

## Keys

Every key is a normal FiveM key binding. Players change it in the game's settings, the server owner changes the default in `config.lua`.

| Key | Beside it | On it |
|---|---|---|
| `E` | get on | get off, or jump when it is fast |
| `G` | hold to push | kick off with one foot |
| `Shift` | | hold tight |
| `Q` | | stand, sit, hang out |
| `V` | | next camera |
| `H` | | hide or show the help on the screen |

## More roundabouts

| Command | What it does |
|---|---|
| `/roundabout` | look at the ground, turn it with the mouse wheel, `E` puts it there |
| `/roundabout remove` | takes away the nearest one that was put up in the game |

Only players with the ace permission in `Config.Place.ace` may do that. The default, `command`, is what `group.admin` has in a normal `server.cfg`. Places that should always be there go into `Config.Places`.

## Settings

Everything is in [`config.lua`](config.lua), with a short note on every line:

| Part | What you decide there |
|---|---|
| `Config.Places`, `Config.Place` | where they stand, who may put up more |
| `Config.Spin` | how strong a push is, how fast it gets, how soon it stops |
| `Config.Ride` | the positions, their grip and points |
| `Config.Grip`, `Config.Throw` | when a rider loses hold and how far they fly; `Config.Grip.enabled = false` means nobody is thrown off |
| `Config.Dizzy` | how dizzy a ride makes, or not at all |
| `Config.Camera`, `Config.Sound`, `Config.Blip`, `Config.Keys` | cameras, volume, map marker, keys |

## Framework

Qbox, QBCore and ESX are found on their own, and it runs without any of them. The framework is only asked for the character's name in the record. That code is in [`bridge/`](bridge), together with two hooks you may want:

- `Bridge.canUse(src)` on the server: return `false` to refuse a player.
- `Bridge.notify(message, kind)` on the client: send the messages to your own notification script.

Other scripts can ask `exports.zxc_roundabout:isRiding()` on the client.

## What has been tried

Version 1.0.0 has been played in the game on Qbox, with one player. Several riders at once, QBCore, ESX and running without a framework have been checked with simulated servers and players, not yet in the game. If something is wrong there, please open an issue or tell us on Discord.

## Licence

You may use and change it on any server, also on one that earns money, and share it for free with the credit left in. You may not sell it or put it into something you sell. The full text is in [LICENSE](LICENSE). The font Mali is under the SIL Open Font License, see `web/fonts/LICENSES.txt`.

## More from zxcaotic

This one is free. If you like how it is made, have a look at our other scripts for Qbox, QBCore, ESX and standalone servers at **[shop.zxcaotic.com](https://shop.zxcaotic.com)**.

| [![zxc Sketchbook](docs/shop-sketchbook.webp)](https://shop.zxcaotic.com/package/zxc-sketchbook/) | [![zxc Sunline HUD](docs/shop-hud.webp)](https://shop.zxcaotic.com/package/zxc-sunline-hud/) |
|:---:|:---:|
| **[zxc Sketchbook](https://shop.zxcaotic.com/package/zxc-sketchbook/)**<br>A sketchbook your character really holds | **[zxc Sunline HUD](https://shop.zxcaotic.com/package/zxc-sunline-hud/)**<br>HUD with a weapon wheel |
| [![zxc Sunline 3D Minimap](docs/shop-3d-minimap.webp)](https://shop.zxcaotic.com/package/zxc-sunline-3d-minimap/) | [![zxc Sunline Full Pack](docs/shop-full-pack.webp)](https://shop.zxcaotic.com/package/zxc-sunline-full-pack/) |
| **[zxc Sunline 3D Minimap](https://shop.zxcaotic.com/package/zxc-sunline-3d-minimap/)**<br>The matching minimap | **[zxc Sunline Full Pack](https://shop.zxcaotic.com/package/zxc-sunline-full-pack/)**<br>Both Sunline scripts in one bundle |

Help, ideas and news: [Discord](https://discord.gg/ZMy7gmz38y)
