# SenTower (千言塔)

<p align="center">
  <img alt="Godot 4.8" src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" />
  <img alt="Release" src="https://img.shields.io/badge/Release-v1.3.0-D9625B" />
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Android%20%7C%20Desktop-5D8B86" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-5A749A" />
</p>

An offline-first **watercolor paper-cut roguelike RPG** for mastering Japanese — from Kana & Tokyo pitch accent to **JLPT N1**. Built with **Godot 4.8** (`gl_compatibility` renderer, portrait `1080×1920`).

千言塔是一款 **支持离线单机游玩与双源增量热更新的清新现代手绘 / 矢量纸片风日语学习 RPG**，将五十音、词干活用、核心语法、长难句斩切与双声离线语音融入轻快爽利的爬塔构筑循环，覆盖零基础至 JLPT N1 全阶段。

## What's New in v1.3.0

Adds **Graded Reading, Offline Listening Sessions & Touch Output Drills** (Phase 130) alongside audio fallback/replay hardening:

- **Graded Reading (`分级阅读`)**: 57 short graded passages (`data/reader.json`, 604 annotated tokens, unlocked by chapter progression) with furigana toggle, tap-to-lookup glossary & one-tap wordbook saving, sentence read-aloud (system JP TTS when available, graceful text fallback otherwise), and 2-question comprehension checks with stable shuffled option order and accessible `✓ / ✗` feedback.
- **Offline Three-Source Listening (`磨耳朵`)**: Continuous playback (`original → shadow pause → Chinese gloss → replay`) across **unit**, **wordbook**, and **due review** playlists, with speed (`0.8× / 1.0× / 1.2×`), loop count, sleep timer, and strict runtime muting via the **Voice (`语音`)** / **Listening (`听力题`)** switches. Indexes 9 existing recorded clips (`audio_manifest.json` keys: `2,811 → 2,820`, keeping `2,689` unique offline MP3s).
- **Touch Spelling & Sentence Assembly (`拼写造句`)**: 4 offline practice modes — **Words (`词语`)**, **Conjugation (`活用`)**, **Short Sentences (`短句`)**, and **Long Sentences (`长句`)** — powered by a built-in Kana / Romaji soft keyboard (`KanaComposer`) with dakuten/handakuten/small-kana toggles, CJK kinsoku line wrapping, and individual chip removal.
- **Audio Resolution & Replay Consistency**: Routed `VoicePlayer.play_jp()` and `replay_last()` through `resolve_clip_key()` and preserved `use_system_voice` across replays, ensuring kanji `reader:` tokens (`reader:時`, `reader:荷`) never masquerade as single-kana MP3s while preserving all 13 single-hiragana particle clips.
- **Vocabulary Gloss Fixes**: Cleaned `規定` (`v-n1-0967`) and `代名詞` (`v-n2-0265`) glosses in data files.

This optional Android update (`versionCode 23`) installs over `v1.1.0`–`v1.2.0` with the same release signature and keeps your save. You can also update directly from the title screen.

## v1.2.0

Direction A + B major update completing the **Learn → Practice → Review (`学 → 练 → 复`)** loop:

- **Direction A · Pre-Battle Micro-Lessons & Mistake Reviews**:
  - **Unit Micro-Lessons (`先学再战`)**: Breaks each unit into bite-sized 5–8 card flows with Kana mnemonic hints, comparison listening (`清音 / 浊音 / 拗音`), dual-voice pronunciation, tap-to-reveal meanings, 3-tier self-rating into FSRS, grammar connection highlights, and penalty-free warm-up checks.
  - **Dawn Preview Bonus (`预习破晓`)**: Completing a unit micro-lesson grants a bounded one-run buff (`+8%` damage on the first 3 hits of that unit run; non-stacking, excluded from daily trials).
  - **In-Battle Mistake Cards (`错题微讲`)**: Compact, expandable post-mistake breakdown contrasting your choice vs. the correct answer with explanation, audio playback (respecting independent `语音` / `听力题` switches), and one-tap starring.
- **Direction B · FSRS Smart Review, Flashcards & Nemesis Liquidation**:
  - **Hub Today's Review & Daily Goals**: Live due counter for vocab and grammar (`今日待复习`), configurable daily new/review targets, and streak tracking (schema-safe migration preserving legacy saves).
  - **Speed Flashcards (`极速闪卡`)**: Anki-style 2-minute card sessions with 4-grade FSRS ratings (`重来 / 困难 / 良好 / 简单`), audio controls, and idempotent daily rewards.
  - **Nemesis Liquidation Boss (`宿敌清算战`)**: Bundles due and high-mistake vocab/grammar into a direct Boss rush that cleanly purges pending nemesis counts on victory without erasing historical FSRS lapses (daily-capped rewards; fallback practice runs grant zero resources).
  - **Learning Heatmap (`学习热力图`)**: 28-day / 90-day activity heatmap and active-day/streak stats inside the Notebook (`言灵手账`).
- **Polish**: Fixed `SyntaxStage` grammar fill-in-the-blank subtitle mismatch to display context-appropriate fill-in guidance instead of slash-surgery hints.

## v1.1.5

- **Listening Questions Toggle (`听力题`)**: Added a dedicated switch in Settings. When turned off, battles and daily challenges skip listening-only questions, and pitch-accent rounds fall back to visual hints. Your preference persists across restarts, while normal word audio remains controlled separately by **Voice (`语音`)**.

## v1.1.4

- Repeated line icons now share cached textures.
- Voice playback stops polling the speech engine while idle.
- Music, save and update services suspend frame processing when they have no pending work.

## v1.1.3

- **Touch Scroll Fix & Kinetic Fling**: Added lightweight `TouchScrollHelper` (`ThemeFactory.setup_touch_scroll`) across all `ScrollContainer`s with `scroll_deadzone = 18`, `follow_focus = false`, recursive `MOUSE_FILTER` sanitization, tap suppression after `> 18 px` drag, smooth exponential kinetic fling (`exp(-6.5 * delta)`), and idle sleep (`set_process(false)`).
- **Crisp Static Font Rasterization**: Switched all 5 CJK/JP font `.import` files to `subpixel_positioning=0` / `hinting=1`.
- **Offscreen Pass Removal & Asset Downsampling**: Replaced `CLIP_CHILDREN_AND_DRAW` on `BountyTowerScene` banner cards with zero-pass `_RoundedCornerMask` and downsampled backgrounds/cutouts.
- **Default-OFF FPS Diagnostic Toggle**: Optional `show_fps` switch in Settings (`<N> FPS · GL3`).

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
- **Graded Reading, Listening & Output Practice**: 57 short graded passages (`604` annotated tokens), offline 3-source listening (`磨耳朵`), and touch Kana/Romaji spelling & sentence assembly drills.
- **Offline Dual-Voice Audio**: Bundled male & female Japanese pronunciation clips (100% coverage for Kana, N5, and N4; 2,689 unique offline MP3 clips / 2,820 manifest keys) with LRU caching.
- **Tactical One-Handed Combat**: Upper watercolor stage paired with thumb-friendly quiz controls driving ATB flash windows (`一闪`), multi-layer shield breaks, combo chains, Boss Phase-2 domains, and 4 archetype active ultimates.
- **Deep Roguelike Progression**: 4 playable classes, 20 blessings with Hades-style 2/4-piece synergy resonances, 10 relics, 6 high-risk cursed relics, 6 permanent meta talents, and 3-slot equipment with `+0 → +10` upgrades that directly scale in-battle stats & affixes.
- **Paced for Strategy**: 2-wave normal encounters, shielded elites, and two-phase bosses ensure gear upgrades, synergies, and ultimates measurably accelerate clears (whiteboard `9 / 13 / 20` questions vs. mid-game `6 / 7 / 11` vs. end-game `4 / 4 / 6`).
- **FSRS Spaced Repetition & Atomic Saves**: Built-in FSRS review scheduling, flashcards, nemesis liquidation, learning heatmaps, spiral old-word review quotas, and crash-safe `.tmp → .bak` atomic JSON persistence.
- **Safe Hot Updates (Optional, Non-Blocking)**: Offline play always works uninterrupted; when online, the app silently checks dual update sources and validates every `.pck`/`.apk` via streaming SHA-256.
- **Watercolor Paper-Cut Art System**: Warm ivory paper canvas (`#F6F2EA`), pure white cards (`#FFFDFA`), Morandi flat controls, `1.75px` anti-aliased line icons, and cached tileable paper grain.

## Download & Install (Android)

1. Open [Releases · v1.3.0](https://github.com/TiTyBakaNeko/SenTower/releases/tag/v1.3.0) and download **`SenTower-v1.3.0.apk`** (CN mirror: [tityneko.cn/sentower/apk/SenTower-v1.3.0.apk](https://tityneko.cn/sentower/apk/SenTower-v1.3.0.apk)).
2. Install on Android 7.0+ (`minSdk 24`, `targetSdk 36`, `arm64-v8a` / `armeabi-v7a`). Same release signature as `v1.1.0`–`v1.2.0` for seamless in-place upgrades.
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
godot --headless --path . --script res://tests/test_phase_b.gd
godot --headless --path . --script res://tests/test_lesson.gd
godot --headless --path . --script res://tests/test_reading.gd
godot --headless --path . --script res://tests/test_output.gd
```

Current `v1.3.0` (`versionCode 23`) isolated verification baseline:

- Shaders: `4 / 4` compiled cleanly
- Unit & integration tests (`tests/run_tests.gd`): `774 passed, 0 failed`
- Full-pipeline bot playthrough (`tests/test_bot_playthrough.gd`): `105 passed, 0 failed` (orphan node delta: `0`)
- Phase B/C FSRS, flashcard, heatmap & nemesis tests (`tests/test_phase_b.gd`, isolated `SenTowerPhaseBQA`): `96 passed, 0 failed`
- Micro-lesson, dawn bonus & mistake card tests (`tests/test_lesson.gd`, isolated `SenTowerLessonQA2934`): `3,194 checks, 0 failures`
- Graded reading & offline listening tests (`tests/test_reading.gd`, isolated `SenTower130CQA`): `5,890 checks, 0 failed` (headless) / `2,920 checks, 0 failed` (`gl_compatibility` `540×960`)
- Touch spelling & sentence assembly tests (`tests/test_output.gd`, isolated `SenTower130DQA`): `2,165 checks, 0 failed` (headless) / `2,194 checks, 0 failed` (`gl_compatibility` `540×960`)

## Repository Layout

- `scripts/` — Core systems (hot update, curriculum, FSRS, morphology, kana composer, output drills, save manager, audio, theme factory), scenes, and UI components
- `scenes/` — Godot scene entry points
- `data/` — Curriculum, vocabulary, grammar, graded reader, drills, pitch maps, and offline audio manifest
- `assets/` — Watercolor paper-cut art, characters, enemies, icons, shaders, fonts, audio, and VFX
- `android/plugins/sentower_apk_installer/` — Native Godot 4 v2 Android plugin (`FileProvider` + `REQUEST_INSTALL_PACKAGES`)
- `docs/` — Showcase `540×960` GL Compatibility screenshots and `hotupdate-deploy.md`
- `tests/` — Shader compilation check, unit/integration suite, Phase B/C suite, micro-lesson suite, reading/listening suite, output drill suite, and bot playthrough suite
- `tools/` — Curriculum, dictionary, audio build scripts, PCK patch packager, Android injector, and combat pacing simulator

## License

Code is released under the [MIT License](LICENSE). Bundled linguistic datasets, fonts, audio, and artwork remain subject to their respective upstream licenses.
