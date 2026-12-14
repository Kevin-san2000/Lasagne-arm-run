# How to put this on GitHub and run it

(For you. This file may be uploaded too; it does no harm.)

## 1. Create the repo
github.com → **New repository** → name `lasagne-arm-run` → **Public** (free Arm runners only work for public repos) → don't add a README → Create.

## 2a. Upload with git (recommended: keeps the hidden `.github` folder)
In Git Bash:
```bash
cd /d/UNI/Seminar/Lasagne-arm-run
git init -b main
git add .
git commit -m "Lasagne artifact: x86 stage 1 + Arm64 run on GitHub runners"
git remote add origin https://github.com/<your-username>/lasagne-arm-run.git
git push -u origin main
```

## 2b. Or upload in the browser
"uploading an existing file" → drag in `README.md`, `.gitattributes`, the `scripts` folder → Commit.
Windows Explorer often doesn't drag hidden dot-folders, so create the workflow by hand: **Add file → Create new file**, name it
`.github/workflows/lasagne-arm.yml`, paste the content of that file → Commit.

## 3. Run
Repo → **Actions** tab (if asked, enable workflows) → **Lasagne on Arm (Figs. 12 and 15)** → **Run workflow**:
1. First a **quick test**: `iter_div` = `10`. Job 1 takes about 30 min, job 2 a few minutes to about 1 h.
2. If it works: run again with `iter_div` = `1` (the real run; up to the 6 h limit).
3. If job 2 fails because the programs don't start (errors in `ldd.txt` or `output_check/summary.tsv`, rc 126/127): run again with `use_container` ticked.

## 4. Download
Open the finished run → at the bottom, under **Artifacts**: download `arm-results` and `stage1-logs` (`arm-input` is only the 2.5 GB intermediate, no need to download it).
Put them into `reports/10.1145-3519939.3523719/evidence/` (e.g. `results/github_arm/`), together with a screenshot of the run page.
Failed runs are evidence too: keep their logs.
