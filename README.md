# Create Modpack (working title)

Co-op Minecraft modpack for a group server: Minecraft 1.21.1, NeoForge, Create 6.0.10 at the center.
Design: [docs/superpowers/specs/2026-11-28-create-modpack-design.md](docs/superpowers/specs/2026-11-28-create-modpack-design.md).
What is in the pack and why: [docs/mods.md](docs/mods.md).

## For players

1. Install [Prism Launcher](https://prismlauncher.org/) and sign in with your Microsoft account.
2. Download `Create.Modpack.zip` from the [latest release](https://github.com/ostermannjan/mc-modpack/releases/latest)
   and import it: *Prism → Add Instance → Import → the zip*. Every launch updates the pack from
   `https://raw.githubusercontent.com/ostermannjan/mc-modpack/main/pack.toml`.
3. Shaders are off by default: *Options → Video Settings → Shader Packs* (Complementary Reimagined or Unbound).
   Distant Horizons starts at a conservative 128-chunk LOD radius; raise it in its settings if your PC can take it.

## For developers

Prerequisites: Java 21, [packwiz](https://packwiz.infra.link/) (`go install github.com/packwiz/packwiz@latest`), Prism Launcher.

- Add a mod: `packwiz mr add <modrinth-slug>`. For CurseForge on this network set `GODEBUG=http2client=0` first
  (HTTP/2 to the CurseForge API gets reset), then `packwiz cf add <slug>`. Record every mod in `docs/mods.md`.
- Check the side of every new mod (`side = "client" | "server" | "both"` in its `.pw.toml`).

### Quests

Quests are generated: edit `scripts/gen_quests.py` (chapters, German texts, rewards), run
`python -I scripts/gen_quests.py` and commit the generated `config/ftbquests/quests/`. Do not edit
quests in-game; the editor rewrites the files. The generator refuses more than 1024 spurs of
quest coins per player (rewards are per player).

### Tests

```powershell
powershell -File tests/modpack-lib.Tests.ps1     # helper self-check
powershell -File scripts/smoke-server.ps1        # server: install, boot fresh world (-Xmx12G), run checks
python -I tests/scan_structure_merchants.py      # after a smoke run: no structure merchant without preset offers
powershell -File tests/deploy-plan.Tests.ps1     # deploy plan self-check
powershell -File tests/pack-index.Tests.ps1      # before every push: pack.toml/index.toml hashes match the files
powershell -ExecutionPolicy Bypass -File scripts/build-server.ps1   # server file set (exports/server, exports/server.zip)
powershell -ExecutionPolicy Bypass -File tests/deploy-ftp.Tests.ps1 # after build-server: deploy against a local FTP server (pip install pyftpdlib)
```

`smoke-server.ps1 -ChecksFile <file>` runs a custom check list (handy while iterating).
KubeJS rule: never hook events that fire during world generation (structure placement,
FinalizeSpawnEvent, EntityMountEvent); KubeJS calls from worldgen threads deadlocked the server.

The server smoke test reads `tests/expected-mods.txt`, `tests/forbidden-mods.txt`, `tests/client-only-mods.txt`
and `tests/server-checks.txt` (`<console command> => <expected text>` or `@file <path> => <expected text>`;
in `@file` checks a leading `!` means the file must not contain the text, `\!` is a literal `!`).

Client join test (needs a Microsoft account signed in to Prism):

```powershell
powershell -File scripts/smoke-server.ps1 -KeepRunning   # shell 1: keeps the server and the local pack URL up
powershell -File scripts/smoke-client.ps1                # shell 2: launches Prism, joins, stays 30 s
New-Item .run/stop                                       # afterwards: stops the kept-running server
```
