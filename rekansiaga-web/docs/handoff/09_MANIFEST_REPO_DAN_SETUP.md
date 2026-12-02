# Manifest repository, state Git, dan setup

## Snapshot source

Snapshot diambil 20 Nov 2026 Asia/Jakarta. `D:\Rekan Siaga` bukan Git repo; tidak ada workspace-wide commit. Web dan Flutter masing-masing adalah Git repo pada `main`, commit `dd8e2ef`; remotenya sama, `https://github.com/FamosKS/RekanSiaga.git`. Repository HEAD belum tentu identik jika branch/remote divergence belum dihitung; divergence **NOT TESTED** karena tidak melakukan network fetch. Jangan push/commit/reset/stash/checkout.

| Repo | Root | Branch / HEAD | Git status sebelum handoff lengkap | Catatan |
|---|---|---|---:|---|
| Web | `D:\Rekan Siaga\rekansiaga-web` | `main` / `dd8e2ef` | **94 porcelain summary entries**; **498 full-path lines** in status snapshot captured after initial handoff files 00–06, before later appendices | Banyak tracked edits, untracked source, docs, SQL, tests, generated assets; satu `.pyc` tracked file marked deleted. |
| Flutter | `D:\Rekan Siaga\rekansiaga-mobile-shared` | `main` / `dd8e2ef` | **117 porcelain summary entries**; **126 full-path lines** in same snapshot time window | Banyak source/assets/tests/docs and `pubspec.yaml`/lockfile changes. Do not assume these are only P1.1. |
| RekanVision PoC | `D:\Rekan Siaga\rekanvision-poc` | no `.git` directory | N/A | `.venv` ignored; Python/OpenCV environment is present. |
| Root | `D:\Rekan Siaga` | no `.git` | N/A | Contains shared instructions and companion folders. |

Full path lists at capture: [`repo-status-web-before-handoff.txt`](repo-status-web-before-handoff.txt) and [`repo-status-flutter-before-handoff.txt`](repo-status-flutter-before-handoff.txt). They were captured after files 00–06 had been generated, and before later handoff files. This is not a clean baseline. Re-run `git status --short --untracked-files=all` in both repos before editing/committing. The lists are preserved to show pending paths; no item should be discarded. They do not expose credential values.

Other visible workspace directories: `Alur RekanSiaga` (four source DOCX), `brand-exploration` (design research files), `Logo-RekanSiaga` (master logo), `operator-evidence` (database dumps/operator evidence; treat sensitive; don't include or upload), `pg-restore-test` (test artifacts), `tmp` (temporary artifacts). These are not identified as Git repositories in this scan.

## Pedoman and hashes

The four v2 DOCX are at `D:\Rekan Siaga\Alur RekanSiaga\` and were fully extracted/read (paragraphs and tables) to temporary text only for audit, then that temporary extraction should be removed. SHA-256:

| File | SHA-256 |
|---|---|
| `01_BRD_RekanSiaga_v2.docx` | `CC6DAD1935666F00F58B86076EC17DAD0BA4286E4DBD20F9C4FCA0D5CF32090E` |
| `02_TRD_RekanSiaga_v2.docx` | `B3D7B7D85F4C66BB4891D225D301C07CB4978AC95179394C5ABB0B1E00D5A247` |
| `03_TDD_RekanSiaga_v2.docx` | `6FA5F141E11A963C850B5FA38BCD41EBB9398EA601BBBF4D1C5B3506439B6A87` |
| `04_ROADMAP_RekanSiaga_v2.docx` | `8F21DF82736D6B9999B383E0AFF13DB5549F27594B5DDA70CB4CD7133C7D35F6` |

Path formerly supplied as `D:\Alur RekanSiaga\` does not exist in this environment. BRD v1, initial collaboration architecture, and the referenced Full R&D Audit were not found in the scanned workspace. Their absence is **MISSING INPUT**, not a reason to infer their contents.

## Local setup

| Component | Setup/command | Configuration names only |
|---|---|---|
| Web | `cd "D:\Rekan Siaga\rekansiaga-web"`; use installed Node/npm; `npm.cmd run dev`; `npm.cmd run lint`; `npm.cmd run build`; `npm.cmd run test:bmkg` | `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY`, feature/approval flags, `VITE_TURNSTILE_SITE_KEY`; names in `.env.example`. |
| Flutter | `cd "D:\Rekan Siaga\rekansiaga-mobile-shared"`; verify local `.env` exists but do not display it; `flutter analyze --no-pub`, `flutter test --no-pub ...`, `flutter devices`, `flutter run -d <id>` | `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` in `config/flutter.env.example`; supported Vite aliases per `lib/main.dart`. |
| Edge Functions | Supabase config under Web repo; use functions only through already deployed Development project | Gateway/BMKG/Sentinel variables are server-only; see function `.env.example` for names. Never place service-role in clients. |
| OpenCV | `cd "D:\Rekan Siaga\rekanvision-poc"`; `\.venv\Scripts\python.exe -m unittest discover -v` | `calibration.json` is a local copy of template and must be ignored; no credentials needed. |

Never paste `.env`, token or secret values into chat or commit them. Confirm `.gitignore` excludes local environment and private captures. No Docker Desktop or paid service is required for the current academic demo.

## Handoff files and status

This directory is in the Web repository at `rekansiaga-web/docs/handoff/`. The workspace root itself is not tracked; if handoff docs need to move independently, copy this directory intact. After all files are written, `git status` will also show the handoff artifacts as new files; this is expected and no commit is made by this work.
