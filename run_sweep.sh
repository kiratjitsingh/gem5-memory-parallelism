#!/usr/bin/env bash

set -e
set -o pipefail

GEM5="$HOME/gem5/build/ALL/gem5.opt"

# Use a fresh copy of the repository to avoid overwriting results.
mkdir results

# Independent pointer chains
timeout 300 "$GEM5" --outdir=results/smoke config.py --chains 1 --mib 1 --rounds 1 2>&1 | tee results/smoke.log
timeout 300 "$GEM5" --outdir=results/quick-2 config.py --chains 2 --mib 1 --rounds 1 2>&1 | tee results/quick-2.log
timeout 300 "$GEM5" --outdir=results/quick-4 config.py --chains 4 --mib 1 --rounds 1 2>&1 | tee results/quick-4.log

# MSHR capacity
timeout 300 "$GEM5" --outdir=results/mshr-2 config.py --chains 4 --mib 1 --rounds 1 --mshrs 2 2>&1 | tee results/mshr-2.log
timeout 300 "$GEM5" --outdir=results/mshr-4 config.py --chains 4 --mib 1 --rounds 1 --mshrs 4 2>&1 | tee results/mshr-4.log

# ROB capacity
timeout 300 "$GEM5" --outdir=results/rob-16 config.py --chains 4 --mib 1 --rounds 1 --rob 16 2>&1 | tee results/rob-16.log
timeout 300 "$GEM5" --outdir=results/rob-32 config.py --chains 4 --mib 1 --rounds 1 --rob 32 2>&1 | tee results/rob-32.log
timeout 300 "$GEM5" --outdir=results/rob-128 config.py --chains 4 --mib 1 --rounds 1 --rob 128 2>&1 | tee results/rob-128.log

# Interaction between pointer chains and MSHRs
timeout 300 "$GEM5" --outdir=results/chains-1-mshr-2 config.py --chains 1 --mib 1 --rounds 1 --mshrs 2 2>&1 | tee results/chains-1-mshr-2.log
timeout 300 "$GEM5" --outdir=results/chains-2-mshr-2 config.py --chains 2 --mib 1 --rounds 1 --mshrs 2 2>&1 | tee results/chains-2-mshr-2.log

# TimingSimpleCPU comparison
timeout 300 "$GEM5" --outdir=results/timing-1 config.py --cpu timing --chains 1 --mib 1 --rounds 1 2>&1 | tee results/timing-1.log
timeout 300 "$GEM5" --outdir=results/timing-2 config.py --cpu timing --chains 2 --mib 1 --rounds 1 2>&1 | tee results/timing-2.log
timeout 300 "$GEM5" --outdir=results/timing-4 config.py --cpu timing --chains 4 --mib 1 --rounds 1 2>&1 | tee results/timing-4.log

# L2 cache capacity
timeout 300 "$GEM5" --outdir=results/l2-512KiB-chain-1 config.py --chains 1 --mib 1 --rounds 1 --l2 512KiB 2>&1 | tee results/l2-512KiB-chain-1.log
timeout 300 "$GEM5" --outdir=results/l2-512KiB-chain-4 config.py --chains 4 --mib 1 --rounds 1 --l2 512KiB 2>&1 | tee results/l2-512KiB-chain-4.log
timeout 300 "$GEM5" --outdir=results/l2-2MiB-chain-1 config.py --chains 1 --mib 1 --rounds 1 --l2 2MiB 2>&1 | tee results/l2-2MiB-chain-1.log
timeout 300 "$GEM5" --outdir=results/l2-2MiB-chain-4 config.py --chains 4 --mib 1 --rounds 1 --l2 2MiB 2>&1 | tee results/l2-2MiB-chain-4.log

# Larger working set
timeout 300 "$GEM5" --outdir=results/l2-2MiB-mib4-chain-1 config.py --chains 1 --mib 4 --rounds 1 --l2 2MiB 2>&1 | tee results/l2-2MiB-mib4-chain-1.log
timeout 300 "$GEM5" --outdir=results/l2-2MiB-mib4-chain-4 config.py --chains 4 --mib 4 --rounds 1 --l2 2MiB 2>&1 | tee results/l2-2MiB-mib4-chain-4.log

# Verify completion
for log in results/*.log; do
    grep -q '^PASS ' "$log"
    grep -q 'Simulation finished: exiting with last active thread context' "$log"
done

echo "All experiments completed"
