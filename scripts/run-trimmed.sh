#!/usr/bin/env bash
# The 5 lines of the artifact's run-all.sh whose results the plot script (perf-stats.py, Figs. 12 and 15) uses.
# Same order, same arguments, same iteration counts. Not run: the other 3 pthread lines (histogram small.bmp,
# linear_regression 50MB, string_match 50MB); the seq lines are commented out in run-all.sh anyway.
# ITER_DIV (default 1 = unchanged) divides the iteration counts for a quick test run; at least 2 (stdev needs 2).
# Run inside build/:  bash run-trimmed.sh > output.csv
arch=arm
DIV=${ITER_DIV:-1}
it() { local n=$(( ($1 + DIV - 1) / DIV )); [ "$n" -lt 2 ] && n=2; echo "$n"; }

echo "benchmark,iterations,mean-native,stddev-native,mean-unopt,stddev-unopt,mean-opt,stddev-opt,mean-popt,stddev-popt,mean-ppopt,stddev-ppopt"

./benchmark.py "benchmarks/histogram/build/pthread-${arch}.out"         "$(it 25)"    "benchmarks/histogram/inputs/large.bmp"
./benchmark.py "benchmarks/kmeans/build/pthread-${arch}.out"            "$(it 100)"
./benchmark.py "benchmarks/linear_regression/build/pthread-${arch}.out" "$(it 50)"    "benchmarks/linear_regression/inputs/key_file_500MB.txt"
./benchmark.py "benchmarks/matrix_multiply/build/pthread-${arch}.out"   "$(it 150)"   "200" "benchmarks/matrix_multiply/inputs/matrix_a" "benchmarks/matrix_multiply/inputs/matrix_b"
./benchmark.py "benchmarks/string_match/build/pthread-${arch}.out"      "$(it 100)"   "benchmarks/string_match/inputs/key_file_500MB.txt"
