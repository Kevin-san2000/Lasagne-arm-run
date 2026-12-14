# Lasagne artifact on a GitHub Arm64 runner

Reproduction attempt for the artifact of *Lasagne: A Static Binary Translator for Weak Memory Model Architectures* (PLDI 2022, DOI [10.1145/3519939.3523719](https://doi.org/10.1145/3519939.3523719)), Zenodo record [6408463](https://zenodo.org/records/6408463).

The artifact needs an **x86** machine for step (1) (translate the benchmarks) and an **Armv8** machine for step (2) (run them). This repository runs both on GitHub-hosted runners. It contains only scripts. The artifact itself is downloaded from Zenodo during the run (MD5 checked) and is not redistributed here.

## What the workflow does (`.github/workflows/lasagne-arm.yml`)

| Job | Runner | Steps |
|---|---|---|
| `x86-stage1` | `ubuntu-24.04` (x86-64) | Downloads the Zenodo zip, checks MD5s, `docker load`s the `lasagne` image, runs step (1) as in the artifact README, saves checksums of all built files, and packs the files the Arm run needs (~2.5 GB) |
| `arm-run` | `ubuntu-24.04-arm` (Arm64) | Saves system info (`lscpu`); runs an **output check** that runs each program once and compares it with native Arm; then the **timed run** → `output.csv` |

The timed run (`scripts/run-trimmed.sh`) contains the **5 lines of `run-all.sh` whose results the plot script uses** (Figs. 12 and 15: HT, KM, LR, MM, SM). Order, arguments and iteration counts are unchanged. The other 3 lines are not run because the plots ignore them.

Step (3) (plots) is not part of the workflow. Put `output.csv` into the `build/` directory of step (1) and run the artifact's `lasagne-plots` image.

## Running it

Go to Actions → **Lasagne on Arm (Figs. 12 and 15)** → **Run workflow**.
- `iter_div`: `1` = original iteration counts. Use `10` for a quick test run first.
- `use_container`: fallback if the Arm programs do not run on the Ubuntu 24.04 host. They then run inside an arm64 `ubuntu:20.04` container.

Results: the artifacts `arm-results` (`output.csv`, `output_check/summary.tsv`, `system_info_arm.txt`, logs) and `stage1-logs`.

## Limitations

- Shared cloud machine: 4 vCPUs (paper: 16 × Cortex-A72), with other tenants and frequency scaling. Absolute times will differ. The artifact README says "the pattern should be similar", so the comparison with the paper is about the pattern.
- A job may run for at most 6 h. `output.csv` keeps every row that finished before a timeout.
- The output check runs each program once. Rare data races would not show up.
