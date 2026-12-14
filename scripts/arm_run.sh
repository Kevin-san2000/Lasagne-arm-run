#!/usr/bin/env bash
# Job 2 (Arm64 runner, or the arm64 ubuntu:20.04 container). Runs from the repository root; expects ./build.
# 1. system info   2. checksum + ldd   3. output check (ours, not part of the artifact)   4. timed run -> output.csv
set -u
ROOT=$PWD
R=$ROOT/results
mkdir -p "$R"
exec > >(tee -a "$R/arm_run.log") 2>&1

DIV=${ITER_DIV:-1}
case "$DIV" in ''|*[!0-9]*|0) echo "ITER_DIV must be a positive integer, got '$DIV'"; exit 2;; esac
echo "== start $(date -u)  ITER_DIV=$DIV  container=${IN_CONTAINER:-no}"

{ date -u; echo "container: ${IN_CONTAINER:-no}"; uname -a; cat /etc/os-release; echo "nproc: $(nproc)"; lscpu
  free -h; df -h .; python3 --version; ldd --version | head -1; } > "$R/system_info_arm.txt" 2>&1
cat "$R/system_info_arm.txt"

cd "$ROOT/build"
sha256sum -c PACKED_SHA256SUMS > "$R/checksum_check.txt" 2>&1 || { echo "CHECKSUM MISMATCH"; cat "$R/checksum_check.txt"; exit 1; }
echo "checksums OK"
chmod +x benchmark.py run-trimmed.sh benchmarks/*/build/pthread-arm*
for f in benchmarks/*/build/pthread-arm*; do echo "== $f"; ldd "$f"; done > "$R/ldd.txt" 2>&1
cat "$R/ldd.txt"

# ---- Output check: run every program once, compare stdout with native Arm (run 1) ----
# On real Arm the weak memory model is active, so a missing fence could actually change the result here
# (unlike under QEMU on x86). One run per program only: rare races would not be found.
O=$R/output_check; mkdir -p "$O"
CONFIGS=(
  "HT|benchmarks/histogram/build/pthread|benchmarks/histogram/inputs/large.bmp"
  "KM|benchmarks/kmeans/build/pthread|"
  "LR|benchmarks/linear_regression/build/pthread|benchmarks/linear_regression/inputs/key_file_500MB.txt"
  "MM|benchmarks/matrix_multiply/build/pthread|200 benchmarks/matrix_multiply/inputs/matrix_a benchmarks/matrix_multiply/inputs/matrix_b"
  "SM|benchmarks/string_match/build/pthread|benchmarks/string_match/inputs/key_file_500MB.txt"
)
# SM prints its own run time and threads print in any order: compare sorted, without that line.
norm() { if [ "$1" = SM ]; then grep -v '^String Match: Completed' "$2" | sort; else cat "$2"; fi; }
printf "config\tvariant\trc\tseconds\tstdout_bytes\tnormalized_md5\tsame_as_native_arm\n" > "$O/summary.tsv"
for c in "${CONFIGS[@]}"; do
  IFS='|' read -r name base args <<< "$c"; mkdir -p "$O/$name"
  for v in arm.out arm.out_run2 arm-unopt.rt arm-opt.rt arm-popt.rt arm-ppopt.rt; do
    s=$EPOCHREALTIME
    timeout 1800 "$base-${v%_run2}" $args > "$O/$name/$v.stdout" 2> "$O/$name/$v.stderr"; echo $? > "$O/$name/$v.rc"
    awk -v a="$s" -v b="$EPOCHREALTIME" 'BEGIN{printf "%.2f\n", b-a}' > "$O/$name/$v.seconds"
  done
  ref=$(norm $name "$O/$name/arm.out.stdout" | md5sum | cut -c1-32)
  for v in arm.out arm.out_run2 arm-unopt.rt arm-opt.rt arm-popt.rt arm-ppopt.rt; do
    f=$O/$name/$v; m=$(norm $name "$f.stdout" | md5sum | cut -c1-32)
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" $name $v "$(cat $f.rc)" "$(cat $f.seconds)" "$(stat -c %s $f.stdout)" $m \
      "$([ $m = $ref ] && echo yes || echo NO)" >> "$O/summary.tsv"
  done
done
column -t "$O/summary.tsv" 2>/dev/null || cat "$O/summary.tsv"
echo "== output check done $(date -u)"

# ---- Timed run (artifact step (2), trimmed to the 5 plotted lines) ----
# Each benchmark.py line prints its CSV row when it finishes, so output.csv keeps the finished rows
# even if the job hits its time limit.
echo "== timed run start $(date -u)"
s=$(date +%s)
ITER_DIV=$DIV bash run-trimmed.sh > "$R/output.csv" 2> "$R/timed_run_stderr.log"
RC=$?
echo "TIMED_RUN_EXIT=$RC  seconds=$(( $(date +%s) - s ))"
cat "$R/output.csv"
echo "== end $(date -u)"
exit $RC
