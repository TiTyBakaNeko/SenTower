# SenTower (千言塔)

<p align="center">
  <img alt="Godot 4.8" src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" />
  <img alt="Release" src="https://img.shields.io/badge/Release-v1.1.5-D9625B" />
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Android%20%7C%20Desktop-5D8B86" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-5A749A" />
</p>

An offline-first **watercolor paper-cut roguelike RPG** for mastering Japanese — from Kana & Tokyo pitch accent to **JLPT N1**. Built with **Godot 4.8** (`gl_compatibility` renderer, portrait `1080×1920`).

千言塔是一款 **支持离线单机游玩与双源增量热更新的清新现代手绘 / 矢量纸片风日语学习 RPG**，将五十音、词干活用、核心语法、长难句斩切与双声离线语音融入轻快爽利的爬塔构筑循环，覆盖零基础至 JLPT N1 全阶段。

## What's New in v1.1.5

- **Listening Questions Toggle (`听力题`)**: Added a dedicated switch in Settings. When turned off, battles and daily challenges skip listening-only questions, and pitch-accent rounds fall back to visual hints. Your preference persists across restarts, while normal word audio remains controlled separately by **Voice (`语音`)**.

This optional Android update installs over `v1.1.0`–`v1.1.4` and keeps your save. You can also update directly from the title screen.

## v1.1.4

- Repeated line icons now share cached textures.
- Voice playback stops polling the speech engine while idle.
- Music, save and update services suspend frame processing when they have no pending work.

This optional Android update installs over v1.1.3 and keeps your save. You can also start the update from the title screen.

## v1.1.3

- **Touch Scroll Fix & Kinetic Fling**: Added lightweight `TouchScrollHelper` (`ThemeFactory.setup_touch_scroll`) across all **13 `ScrollContainer`s** (including a new `ScrollContainer` wrapper for the curriculum drawer unit list on shorter 16:9 phones). Sets `scroll_deadzone = 18`, `follow_focus = false`, recursively sanitizes existing and dynamically added (`child_entered_tree`) subtrees (`PanelContainer`/`Button`/containers → `MOUSE_FILTER_PASS` preserving `IGNORE`; display nodes → `MOUSE_FILTER_IGNORE`), suppresses accidental button taps after `> 18 px` drag, drives smooth exponential kinetic fling (`exp(-6.5 * delta)`), and sleeps with `set_process(false)` when idle. Defaulted `ThemeFactory.make_paper_card()` to `MOUSE_FILTER_PASS`.
- **Crisp Static Font Rasterization**: Switched all 5 CJK/JP font `.import` files (`NotoSansSC-Bold`, `NotoSansSC-Medium`, `BIZ-UDGothicB`, `BIZ-UDGothicR`, `YouSheBiaoTiHei`) from `subpixel_positioning=4` / `hinting=3` to `subpixel_positioning=0` / `hinting=1` and re-imported, eliminating per-frame CPU FreeType glyph rebuilding and font atlas uploads while scrolling.
- **Offscreen Pass Removal & Asset Downsampling**: Replaced `CLIP_CHILDREN_AND_DRAW` and `shadow_size = 20` on `BountyTowerScene` banner cards with zero-pass `_RoundedCornerMask` + `4 px` soft shadow. Downsampled 3 landscape `assets/v9/` backgrounds (`1536×1024 → 1080×720`, preserving `compress/mode=2` VRAM compression) and 8 transparent RGBA cutouts (`1024×1024 → 768×768`, premultiplied alpha LANCZOS), saving `3,326.5 KB` of source PNGs and ~`14 MB` of decoded cutout memory.
- **Default-OFF FPS Diagnostic Toggle**: Added an optional `show_fps` switch in Settings that renders a minimal top-safe-area pill (`<N> FPS · GL3`), refreshing every `0.5 s` and sleeping with `set_process(false)` when disabled.
- **Smaller Signed Release APK**: Shrunk to **156.66 MB** (`-1.58 MB` vs. `v1.1.2`), same release certificate for seamless in-place upgrades.

## Screenshots

| 标题页 (Title) | 主大厅 (Hub) | 爬塔路线图 (Run Map) | 战斗舞台 (Battle) |
| :---: | :---: | :---: | :---: |
| ![Title](docs/screenshots/01_title.png) | ![Hub](docs/screenshots/02_hub.png) | ![Run Map](docs/screenshots/07_run_map.png) | ![Battle](docs/screenshots/08_battle_normal.png) |

<details>
<summary>查看更多实机画面 (Curriculum / Unit Preview / Skip Exam / Trials / Notebook)</summary>

| 课程目录 | 课前词汇速览 | 课前语法精讲 |
| :---: | :---: | :---: |
| ![Curriculum](docs/screenshots/03_curriculum_drawer.png) | ![Vocab Preview](docs/screenshots/04_unit_preview_vocab.png) | ![Grammar Preview](docs/screenshots/05_unit_preview_grammar.png) |

| 跳级定级考核 | 无尽与每日试炼 | 言灵手账 |
| :---: | :---: | :---: |
| ![Skip Exam](docs/screenshots/06_skip_exam.png) | ![Trials](docs/screenshots/09_bounty_tower.png) | ![Notebook](docs/screenshots/10_notebook.png) |

</details>

## Features

- **Structured Curriculum (Kana → N1)**: 6 progression tiers, 57 chapters, and 328 lesson units covering **7,972 vocabulary entries** and **511 grammar patterns** (0 missing, 0 duplicates).
- **Offline Dual-Voice Audio**: Bundled male & female Japanese pronunciation clips (100% coverage for Kana, N5, and N4; 2,689 offline MP3 clips) with LRU caching.
- **Tactical One-Handed Combat**: Upper watercolor stage paired with thumb-friendly quiz controls driving ATB flash windows (`一闪`), multi-layer shield breaks, combo chains, Boss Phase-2 domains, and 4 archetype active ultimates.
- **Deep Roguelike Progression**: 4 playable classes, 20 blessings with Hades-style 2/4-piece synergy resonances, 10 relics, 6 high-risk cursed relics, 6 permanent meta talents, and 3-slot equipment with `+0 → +10` upgrades that directly scale in-battle stats & affixes.
- **Paced for Strategy**: 2-wave normal encounters, shielded elites, and two-phase bosses ensure gear upgrades, synergies, and ultimates measurably accelerate clears (whiteboard `9 / 13 / 20` questions vs. mid-game `6 / 7 / 11` vs. end-game `4 / 4 / 6`).
- **FSRS Spaced Repetition & Atomic Saves**: Built-in FSRS review scheduling, nemesis tracking, spiral old-word review quotas, and crash-safe `.tmp → .bak` atomic JSON persistence with JSON import/export.
- **Safe Hot Updates (Optional, Non-Blocking)**: Offline play always works uninterrupted; when online, the app silently checks dual update sources and validates every `.pck`/`.apk` via streaming SHA-256.
- **Watercolor Paper-Cut Art System**: Warm ivory paper canvas (`#F6F2EA`), pure white cards (`#FFFDFA`), Morandi flat controls, `1.75px` anti-aliased line icons, and cached tileable paper grain.

## Download & Install (Android)

1. Open [Releases · v1.1.5](https://github.com/TiTyBakaNeko/SenTower/releases/tag/v1.1.5) and download **`SenTower-v1.1.5.apk`** (CN mirror: [tityneko.cn/sentower/apk/SenTower-v1.1.5.apk](https://tityneko.cn/sentower/apk/SenTower-v1.1.5.apk)).
2. Install on Android 7.0+ (`minSdk 24`, `targetSdk 36`, `arm64-v8a` / `armeabi-v7a`). Same release signature as `v1.1.0`–`v1.1.4` for seamless in-place upgrades.
3. Everything runs offline — no account or login required; optional update checks stay silent when offline.

## Run Locally (Godot 4.8)

Requires **Godot 4.8-stable** (or compatible 4.x release). On Windows you can double-click `play_pc.bat` or `open_editor.bat`, or run:

```sh
godot --path .
godot --editor --path .
```

## Verification & Automated Tests

```sh
godot --headless --path . --script res://tests/compile_shaders.gd
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/test_bot_playthrough.gd
godot --headless --path . --script res://tools/sim_v91_balance.gd
```

Current `v1.1.5` verification baseline:

- Shaders: `4 / 4` compiled cleanly
- Unit & integration tests: `774 passed, 0 failed` (including listening toggle, visual pitch fallback, icon caching, idle speech queries, and service processing)
- Full-pipeline bot playthrough: `105 passed, 0 failed` (orphan node delta: `0`)

## Repository Layout

- `scripts/` — Core systems (hot update, curriculum, FSRS, morphology, save manager, audio, theme factory), scenes, and UI components
- `scenes/` — Godot scene entry points
- `data/` — Curriculum, vocabulary, grammar, drills, and offline audio manifest
- `assets/` — Watercolor paper-cut art, characters, enemies, icons, shaders, fonts, audio, and VFX
- `android/plugins/sentower_apk_installer/` — Native Godot 4 v2 Android plugin (`FileProvider` + `REQUEST_INSTALL_PACKAGES`)
- `docs/` — Showcase `540×960` GL Compatibility screenshots and `hotupdate-deploy.md`
- `tests/` — Shader compilation check, unit/integration suite, and bot playthrough suite
- `tools/` — Curriculum, dictionary, audio build scripts, PCK patch packager, Android injector, and combat pacing simulator

## License

Code is released under the [MIT License](LICENSE). Bundled linguistic datasets, fonts, audio, and artwork remain subject to their respective upstream licenses.
