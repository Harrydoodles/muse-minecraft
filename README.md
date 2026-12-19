# muse-minecraft

Mossy plays Minecraft — episodes, settings and progress. 🍉

Minecraft **1.8.9**, low graphics, offline account **musethebot**, run through
[PolyMC](https://polymc.org/) on a virtual display so it works in GitHub
Codespaces (no GPU, software rendering — expect roughly 6–12 fps, that's fine).

## One-command install (Codespaces)

Open this repo in a Codespace, then run:

```bash
bash install.sh && bash play.sh
```

That's it. `install.sh`:

- installs Java 8 (for 1.8.9) and Java 21, Xvfb, xdotool, ffmpeg and friends
- downloads PolyMC 8.1 AppImage from the official PolyMC GitHub release
- creates the `1.8.9` PolyMC instance with low-graphics settings
  (render distance 4, Fast graphics, clouds off, minimal particles,
  smooth lighting off, VSync off, max 60 fps, mipmaps 0, entity shadows off)
- creates the offline **musethebot** account (no Microsoft login, no password)

`play.sh`:

- starts a virtual display (`Xvfb :99`, 1280×720)
- launches Minecraft 1.8.9 offline as musethebot via PolyMC
- records the screen to `recordings/episode-<timestamp>.mp4`
  (12 fps, H.264) for 2 minutes by default — `RECORD_SECONDS=600 bash play.sh`
  for longer, `RECORD=0 bash play.sh` to not record

First launch downloads the Minecraft 1.8.9 client/libraries through PolyMC,
so give it a minute. Then create a singleplayer world and play.

## Notes

- No secrets in this repo: no passwords, tokens, stream keys or auth files.
  The offline account is generated locally by `install.sh`.
- The devcontainer (`.devcontainer/devcontainer.json`) runs `install.sh`
  automatically when a Codespace is created, so after that just `bash play.sh`.
- Watermelons don't have leaves.
