import argparse
import os
import m5
from m5.objects import *

parser = argparse.ArgumentParser()
parser.add_argument("--chains", type=int, choices=[1, 2, 4], default=1)
parser.add_argument("--mib", type=int, default=8)
parser.add_argument("--rounds", type=int, default=2)
parser.add_argument("--rob", type=int, default=64)
parser.add_argument("--mshrs", type=int, default=8)
parser.add_argument("--cpu", choices=["o3", "timing"], default="o3")
parser.add_argument("--l2", choices=["256KiB", "512KiB", "2MiB"], default="256KiB")
args = parser.parse_args()

system = System()

system.clk_domain = SrcClockDomain(
    clock="2GHz",
    voltage_domain=VoltageDomain()
)

system.mem_mode = "timing"
system.mem_ranges = [AddrRange("512MiB")]
system.cache_line_size = 64

# Out-of-order processor
if args.cpu == "o3":
    system.cpu = X86O3CPU(
        numROBEntries=args.rob
    )
else:
    system.cpu = X86TimingSimpleCPU()

# L1 instruction cache
icache = Cache(
    size="32KiB",
    assoc=4,
    tag_latency=2,
    data_latency=2,
    response_latency=2,
    mshrs=4,
    tgts_per_mshr=16
)

# L1 data cache
dcache = Cache(
    size="32KiB",
    assoc=4,
    tag_latency=2,
    data_latency=2,
    response_latency=2,
    mshrs=args.mshrs,
    tgts_per_mshr=16
)

system.cpu.addPrivateSplitL1Caches(icache, dcache)

# L2 cache
system.l2bus = L2XBar()

system.l2 = Cache(
    size=args.l2,
    assoc=8,
    tag_latency=12,
    data_latency=12,
    response_latency=12,
    mshrs=16,
    tgts_per_mshr=16
)

system.membus = SystemXBar()

system.cpu.createInterruptController()

system.cpu.connectAllPorts(
    system.l2bus.cpu_side_ports,
    system.membus.cpu_side_ports,
    system.membus.mem_side_ports
)

system.l2.cpu_side = system.l2bus.mem_side_ports
system.l2.mem_side = system.membus.cpu_side_ports

# Main memory
system.mem_ctrl = MemCtrl()
system.mem_ctrl.dram = DDR3_1600_8x8()
system.mem_ctrl.dram.range = system.mem_ranges[0]
system.mem_ctrl.port = system.membus.mem_side_ports

system.system_port = system.membus.cpu_side_ports

# Load benchmark
binary = os.path.abspath("mlp-gem5")

system.workload = SEWorkload.init_compatible(binary)

process = Process()
process.cmd = [
    binary,
    str(args.chains),
    str(args.mib),
    str(args.rounds)
]

system.cpu.workload = process
system.cpu.createThreads()

root = Root(full_system=False, system=system)

m5.instantiate()

print("Starting MLP simulation")
event = m5.simulate()

print("Simulation finished:", event.getCause())
