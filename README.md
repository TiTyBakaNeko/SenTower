# SenTower (千言塔)

<p align="center">
  <img alt="Godot 4.8" src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" />
  <img alt="Release" src="https://img.shields.io/badge/Release-v1.1.2-D9625B" />
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Android%20%7C%20Desktop-5D8B86" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-5A749A" />
</p>

An offline-first **watercolor paper-cut roguelike RPG** for mastering Japanese — from Kana & Tokyo pitch accent to **JLPT N1**. Built with **Godot 4.8** (`gl_compatibility` renderer, portrait `1080×1920`).

千言塔是一款 **支持离线单机游玩与双源增量热更新的清新现代手绘 / 矢量纸片风日语学习 RPG**，将五十音、词干活用、核心语法、长难句斩切与双声离线语音融入轻快爽利的爬塔构筑循环，覆盖零基础至 JLPT N1 全阶段。

## What's New in v1.1.2

- **Zero-Shader Paper Grain Overlay**: Replaced fullscreen procedural `paper_grain.gdshader` (including stacked modal overlays) with a cached `128×128` seamless tileable `ImageTexture`, removing per-pixel fragment math on mobile tile-based GPUs.
- **Native Paper Cards & Reduced Overdraw**: Removed per-card `ShaderMaterial` from `ThemeFactory.attach_chamfer_bg` (now native `Panel` + cached `StyleBoxFlat`), and capped soft shadows (`18 → 4` on cards, `12 → 3` on options) to cut overdraw by over 60% while keeping the crisp V9 paper-cut look.
- **Main-Thread Hot-Loop & Redraw Hygiene**: Switched `TitleScene._process` off layout offsets (`position.y` + threshold), cached `DungeonBattleScene` label states to eliminate per-frame theme writes, throttled redraws (`FX` 20 Hz, `ATB` 30 Hz, `RunMap` 15 Hz skipped under modals, `KanaPitch` 20 Hz), paused Hub idle/particles behind overlays, and cached sakura petal textures.
- **Pre-Synthesized Audio Pool**: Replaced real-time `AudioStreamGenerator` PCM synthesis in `SynthAudio.gd` with a pre-synthesized 16-bit mono `AudioStreamWAV` cache and 6-voice player pool (desktop combo SFX average `0.237 ms → 0.0079 ms`, zero dropped hits).
- **GL Compatibility Pipeline & VRAM Compression**: Switched desktop & mobile renderers to `gl_compatibility` with Linear texture filtering, mobile `Engine.max_fps = 60`, `ResourceLoader`-first texture loading, and ETC2/ASTC VRAM compression on 6 large V9 backgrounds — shrinking the signed APK to **158.24 MB** (`-3.92 MB` vs. `v1.1.1`).
- **Paginated Notebook**: Added lightweight pagination (`PAGE_SIZE = 20`) to `NotebookModal` (wordbook, nemesis, vocab, grammar), cutting open time (`131.4 ms → 59.5 ms`) and node count (`748 → 324` for 60 entries).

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

1. Open [Releases · v1.1.2](https://github.com/TiTyBakaNeko/SenTower/releases/tag/v1.1.2) and download **`SenTower-v1.1.2.apk`** (CN mirror: [tityneko.cn/sentower/apk/SenTower-v1.1.2.apk](https://tityneko.cn/sentower/apk/SenTower-v1.1.2.apk)).
2. Install on Android 7.0+ (`minSdk 24`, `targetSdk 36`, `arm64-v8a` / `armeabi-v7a`). Same release signature as `v1.1.0` / `v1.1.1` for seamless in-place upgrades.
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

Current `v1.1.2` verification baseline:

- Shaders: `4 / 4` compiled cleanly
- Unit & integration tests: `698 passed, 0 failed` (including 15 performance anti-regression assertions)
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
