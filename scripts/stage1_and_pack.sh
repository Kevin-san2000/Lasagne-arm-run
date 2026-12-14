#!/usr/bin/env bash
# Job 1 (x86 runner). Runs from the repository root. Writes everything to ./out.
# Artifact step (1), as in lasagne/README.md:  docker run -it --rm -v "$PWD/build:/app/build" lasagne
# Differences: no -it (no terminal on the runner); timed with /usr/bin/time -v (or bash time).
set -euo pipefail
set -x

ROOT=$PWD
OUT=$ROOT/out
W=$ROOT/work
mkdir -p "$OUT" "$W"
cd "$W"

URL='https://zenodo.org/records/6408463/files/artifact-paper82-lasagne.zip?download=1'
ZIP_MD5=3796c835d14127b94632ed47bc908f51   # Zenodo record 6408463 (tested version)
IMG_MD5=2e6e89f9dc7e2924df846e3857bd8277   # lasagne/lasagne-docker.tar.gz inside the zip

date -u
{ date -u; uname -a; nproc; lscpu; free -h; df -h /; docker --version; } > "$OUT/system_info_x86.txt" 2>&1

# Download (1.95 GB) and check
curl -L --fail --retry 5 --retry-delay 30 -o artifact.zip "$URL"
echo "$ZIP_MD5  artifact.zip" | md5sum -c - | tee "$OUT/md5_check.txt"
unzip -l artifact.zip > "$OUT/zip_listing.txt"
unzip -j artifact.zip 'artifact-paper82-lasagne/lasagne/lasagne-docker.tar.gz' 'artifact-paper82-lasagne/lasagne/README.md'
rm artifact.zip
echo "$IMG_MD5  lasagne-docker.tar.gz" | md5sum -c - | tee -a "$OUT/md5_check.txt"

docker load < lasagne-docker.tar.gz
rm lasagne-docker.tar.gz
docker image inspect lasagne:latest --format '{{.Id}} {{.Created}}' | tee "$OUT/image_id.txt"
df -h /

# Step (1)
mkdir build
set +e
if [ -x /usr/bin/time ]; then /usr/bin/time -v docker run --rm -v "$PWD/build:/app/build" lasagne
else time docker run --rm -v "$PWD/build:/app/build" lasagne; fi
RC=$?
set -e
echo "STAGE1_EXIT=$RC" | tee "$OUT/stage1_exit.txt"
[ "$RC" -eq 0 ] || exit "$RC"
sudo chown -R "$(id -u):$(id -g)" build
docker image rm lasagne:latest > /dev/null || true

cd build
du -sh . benchmarks/* > "$OUT/build_sizes.txt"
# Checksums of everything stage 1 produced (compare with the VM build: is the build deterministic?)
find . -type f \( -name '*.ll' -o -name '*.rt' -o -name '*.out' \) -print0 | sort -z | xargs -0 md5sum > "$OUT/build_md5sums.txt"

# Only what the 5 plotted configurations need (perf-stats.py namesmap)
cp "$ROOT/scripts/run-trimmed.sh" .
FILES=(benchmark.py run-all.sh run-trimmed.sh
  benchmarks/histogram/inputs/large.bmp
  benchmarks/linear_regression/inputs/key_file_500MB.txt
  benchmarks/string_match/inputs/key_file_500MB.txt
  benchmarks/matrix_multiply/inputs/matrix_a
  benchmarks/matrix_multiply/inputs/matrix_b)
for b in histogram kmeans linear_regression matrix_multiply string_match; do
  for v in arm.out arm-unopt.rt arm-opt.rt arm-popt.rt arm-ppopt.rt; do
    FILES+=("benchmarks/$b/build/pthread-$v")
  done
done
sha256sum "${FILES[@]}" > PACKED_SHA256SUMS
tar -cf "$OUT/arm-input.tar" PACKED_SHA256SUMS "${FILES[@]}"
cp PACKED_SHA256SUMS "$OUT/packed_sha256sums.txt"
ls -l "$OUT"
date -u
echo STAGE1_AND_PACK_DONE
