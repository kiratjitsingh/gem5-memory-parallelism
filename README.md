# Memory-Level Parallelism and Microarchitectural Performance Analysis

A computer architecture study using gem5 and a C pointer-chasing
benchmark to evaluate memory-level parallelism, cache capacity,
MSHR availability and reorder buffer size.

## Configuration

- gem5 version 25.1.0.1
- x86 O3CPU and TimingSimpleCPU
- 2 GHz clock
- 32 KiB L1 instruction and data caches
- Configurable L2 cache capacity
- 64-byte cache lines
- DDR3-1600 memory
- 19 experimental configurations

## Method

The benchmark creates one, two or four independent pointer chains
over a randomized memory layout. The total number of pointer loads
and working-set size remain fixed within each comparison.

gem5 statistics are reset before pointer chasing and collected
afterwards. Each chain is checked to verify that it returns to its
starting node.

## Results

The following table uses the O3CPU model with a 1 MiB working set,
64 ROB entries and a 256 KiB L2 cache.

| Configuration | Cycles per load |
|---|---:|
| 1 chain, 8 MSHRs | 171.91 |
| 2 chains, 8 MSHRs | 89.27 |
| 4 chains, 8 MSHRs | 48.15 |
| 4 chains, 2 MSHRs | 87.28 |
| 4 chains, 4 MSHRs | 48.15 |

- Increasing independent chains from one to four produces a 3.57x speedup.
- Increasing L1D MSHRs from two to four produces a 1.81x speedup.
- Estimated outstanding demand misses increase from 1.98 to 3.86.
- Increasing ROB capacity from 32 to 128 entries improves performance
  by less than 0.4% under the tested four-chain workload.
- TimingSimpleCPU shows little benefit from additional independent chains.

Full configurations are listed in experiments.csv, with measurements
in analysis/results.csv.

All 19 experiments were repeated from a fresh project copy.
The reproduced measurements are available in analysis/reproduced.csv.
Small numerical differences did not change the overall conclusions.

Average outstanding demand misses are estimated by dividing total
demand MSHR miss latency by the measured simulation time in ticks.

## Running the experiments

Requirements: Linux, GCC, Make, Python 3, SCons and an x86-capable
gem5 build. The commands below assume gem5 is installed in ~/gem5.

    make test
    (cd ~/gem5/util/m5 && scons build/x86/out/m5)
    make mlp-gem5 GEM5="$HOME/gem5"
    ./run_sweep.sh
    python3 analyze.py

Run the sweep from a fresh copy of the repository to avoid
overwriting previous results.

## Limitations

Results are based on synthetic pointer-chasing workloads, not
measurements of physical processors or general application speedups.
Memory initialization occurs before statistics collection, but caches
are not explicitly flushed. Outstanding miss counts are estimates,
not direct per-cycle occupancy measurements.
