# BackInBlack

Standalone clap launcher for macOS.

What it does:
- listens for a clap with the Mac microphone
- opens the AC/DC YouTube video
- opens Codex
- opens Cursor
- tries to place the browser and apps into your saved layout

Files:
- `clap_launch.swift`: native microphone listener
- `layout_windows.js`: window placement logic
- `run_clap_launcher.sh`: one-command runner

Run:

```bash
cd /Users/nikola.nnaumovski/projects/BackInBlack
./run_clap_launcher.sh
```

Optional:

```bash
./run_clap_launcher.sh --browser-app "Google Chrome"
./run_clap_launcher.sh --codex-app "Codex" --cursor-app "Cursor"
./run_clap_launcher.sh --clap-threshold 0.65 --rms-threshold 0.10
```

Required macOS permissions:
- Microphone
- Accessibility

If window placement fails, macOS is blocking Accessibility for the app you launched it from.
