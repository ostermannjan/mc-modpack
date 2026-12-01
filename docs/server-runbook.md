# Server runbook (DatHost)

How to switch the DatHost server to the pack, start the world and ship updates.
All commands run in PowerShell in this repository unless they are marked as console commands
(DatHost panel → Console).

## One-time switch

1. **Back up the old world.** Panel → Backups → download the latest backup of "Die Burg 2025".
2. **Server type and settings.** Panel → Mods → Server Type: **NeoForge**, version **1.21.1**,
   Advanced settings: Modloader version **21.1.268**, Java **21**; confirm with "Only change type"
   (a reset would also reset the panel settings). Remove any old modpack entry under Mods & Plugins.
   Panel → Settings: Gameplay → PvP **off**, Allow Flight **on**, Difficulty **Normal**;
   World → Level Type **Normal**; Whitelist **on**. DatHost rewrites `server.properties` from these
   panel settings at every start, so change server settings there, not in the file.
3. **Clean slate.** Stop the server. Panel → Files: delete the old `world`, `mods`, `config`,
   `kubejs` and `defaultconfigs` folders (the backup from step 1 keeps the old world safe).
   Keep `server.properties`: the deploy takes the panel's port and IP settings from it.
4. **Build the server files** (the pack URL is the public GitHub `pack.toml`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/build-server.ps1 -PackUrl https://raw.githubusercontent.com/ostermannjan/mc-modpack/main/pack.toml
   ```
5. **Deploy.** FTP details are in Panel → Files (host, user, port). Do a dry run first:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/deploy-dathost.ps1 -FtpHost <host> -FtpUser <user> -FtpPort <port> -DryRun
   powershell -ExecutionPolicy Bypass -File scripts/deploy-dathost.ps1 -FtpHost <host> -FtpUser <user> -FtpPort <port>
   ```
   The script asks for the FTP password and never stores it. It only talks FTP over TLS (FTPS);
   if it stops with an SSL/TLS error, check the FTP settings in the panel. An interrupted deploy
   is repaired by running it again.
6. **First start.** Start the server; wait for `Done (` in the console (first boot takes a few
   minutes). The whitelist is on from the start, so add yourself and make yourself operator:
   console `whitelist add <your name>`, then `op <your name>`.
7. **Pre-generate the world** (console). 188 chunks ≈ 3000 blocks around spawn; runs for hours,
   players can already play meanwhile:
   ```
   pregen start gen radius world SQUARE 0 0 188
   ```
   Progress: the task prints status lines; `pregen` alone shows the documentation link.
   Center and radius are **chunk** coordinates (block ÷ 16): around block 3673 / 3494 with
   5000 blocks radius is `pregen start gen radius burg SQUARE 229 218 313`. Measured on DatHost:
   about 24 chunks/s and about 18 KB of disk per chunk (including Distant Horizons data).
   Distant Horizons builds its far-terrain data on its own as players explore.
8. **Group setup** (console / chat):
   - Whitelist: `whitelist add <name>` for every player (the whitelist itself is already on).
   - One party for the whole group, so quests are shared and claims can be shared:
     the owner runs `/ftbteams party create <name>` in chat, then invites everyone
     (`/ftbteams party invite <player>`); players accept with the chat link.
     Open Parties and Claims uses this FTB party automatically.

## Players

Players install Prism Launcher, sign in with their Microsoft account and import the instance zip
from the [latest GitHub release](https://github.com/ostermannjan/mc-modpack/releases/latest) (Prism → Add Instance → Import). Every launch updates the pack
automatically. Shaders are off by default (Options → Video → Shader Packs).

## Shipping an update

1. Change the pack, run the tests (`README.md`), commit and push to `main` (players update on
   their next launch).
2. Stop the server, rebuild and deploy (steps 4–5 above), start the server.
   The deploy removes mod jars and files that left the pack (e.g. a deleted KubeJS script) and
   uploads new versions; config and KubeJS files are overwritten. Files the server created itself,
   the world and the whitelist stay. `server.properties` comes from `server/server.properties`
   plus the panel's port and IP keys.

## Good to know

- `allow-flight=true` is required: players standing on flying contraptions would be kicked.
- Never add or remove world-generation mods after pre-generation without a plan; existing
  chunks keep their old content.
- KubeJS scripts must never hook events that run during world generation (a deadlock happened
  in testing). `python -I tests/scan_structure_merchants.py` guards the known path.
- Create: Track Map serves a web map on port 3876 inside the server; DatHost does not expose that
  port, so the map is only reachable if DatHost offers an extra port.
