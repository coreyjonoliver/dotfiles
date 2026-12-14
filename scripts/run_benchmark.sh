#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "${SCRIPT_DIR}")"

echo "==> Benchmarking zsh interactive startup..."

# Run hyperfine and capture JSON output. hyperfine 2 stopped using a shell by
# default; ask for one so results stay comparable with older runs.
HYPERFINE_OUTPUT=$(mktemp)
hyperfine \
    --shell=default \
    --warmup 3 \
    --runs 10 \
    --export-json "${HYPERFINE_OUTPUT}" \
    'zsh -i -c exit'

# Extract a statistic in seconds. hyperfine 2 moved these under "summary".
read_stat() {
    python3 -c "
import json, sys
result = json.load(open(sys.argv[1]))['results'][0]
stats = result['summary']['time_wall_clock'] if 'summary' in result else result
print(stats[sys.argv[2]])
" "${HYPERFINE_OUTPUT}" "$1"
}

MEAN=$(read_stat mean)
STDDEV=$(read_stat stddev)

# Format for benchmark-action (customSmallerIsBetter)
cat > "${ROOT_DIR}/benchmark-results.json" << EOF
[
  {
    "name": "zsh interactive startup",
    "unit": "seconds",
    "value": ${MEAN},
    "range": "${STDDEV}",
    "extra": "hyperfine --warmup 3 --runs 10"
  }
]
EOF

echo "==> Benchmark results:"
echo "    Mean: ${MEAN}s"
echo "    Stddev: ${STDDEV}s"
echo "==> Results written to benchmark-results.json"

rm -f "${HYPERFINE_OUTPUT}"
