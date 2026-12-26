import csv
import os


def read_stats(filename):
    stats = {}

    with open(filename) as file:
        for line in file:
            if "End Simulation Statistics" in line:
                return stats

            fields = line.split()

            if len(fields) >= 2:
                stats[fields[0]] = fields[1]

    raise ValueError("Incomplete statistics file")


os.makedirs("analysis", exist_ok=True)

with open("experiments.csv") as file:
    experiments = list(csv.reader(file))

with open("analysis/results.csv", "w") as file:
    writer = csv.writer(file)

    writer.writerow([
        "name", "cpu", "chains", "mib", "rounds", "rob", "mshrs", "l2",
        "loads", "cycles", "cycles_per_load", "ipc",
        "l1d_misses", "l2_misses", "outstanding_misses",
        "mshr_blocked_cycles"
    ])

    for row in experiments[1:]:
        name, cpu, chains, mib, rounds, rob, mshrs, l2 = row

        folder = "results/" + name + "/"
        stats = read_stats(folder + "stats.txt")

        loads = int(mib) * 16384 * int(rounds)
        cycles = int(stats["system.cpu.numCycles"])
        ticks = int(stats["simTicks"])
        ipc = float(stats["system.cpu.ipc"])

        l1_misses = int(stats["system.cpu.dcache.overallMisses::total"])
        l2_misses = int(stats["system.l2.overallMisses::total"])

        latency = float(stats["system.cpu.dcache.demandMshrMissLatency::total"])
        outstanding = latency / ticks

        blocked = int(stats["system.cpu.dcache.blockedCycles::no_mshrs"])

        writer.writerow([
            name, cpu, chains, mib, rounds, rob, mshrs, l2,
            loads, cycles, round(cycles / loads, 4), ipc,
            l1_misses, l2_misses, round(outstanding, 4), blocked
        ])

        print(name, "cycles/load:", round(cycles / loads, 2))

print("Results saved")
