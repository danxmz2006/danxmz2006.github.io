#import "../index.typ": template, tufted

#show: template.with(
  title: "Computer Architecture",
  description: "2026 Fall",
  date: datetime(year: 2026, month:9, day: 24),
  lang: "en",
)

== Performance

(Speed) performance is the reciprocal of the execution time. "$X$ is $n$ times faster than $Y$" means $"perf"_X / "perf"_Y = n.$ 

Throughput is the amount of work done in unit time. Decreasing response time (a.k.a. execution time) *always* improves throughput.

*Clock rate* is the inverse of clock cycle time (MHz, GHz).

Performance is often measured by *latency* or *throughput*. Because of overlaps, in assembly lines throughput $>$ 1/latency.

*Clock cycles per instruction (CPI)* is the average number of clock cycles each instruction takes to execute. Let $"IC"_i$ be the percentage of class $i$ instructions, then 
$ "Overall effective CPI" = sum_i "CPI"_i times "IC"_i. $

#figure(image("imgs/CPUtime.png"), caption: [The "iron law" of performance])

We can rewrite CPU clock cycles in another way.

#image("imgs/CPUtime2.png")

Consider different applications. We can summarize performance by (weighted) arithmetic mean.

When we consider speedup, use geometric mean instead.

We often use IPC instead of CPI. When taking average of IPCs, we must use harmonic mean.

*Amdahl's law.* Suppose there is a speedup $n$ on $p$ fraction of the overall time. The overall speedup is 
$ 1 / (1 - p + p\/n). $

== RISC-V ISA 

Difference between CISC and RISC: CISC has dense instruction size, is programmer friendly and hardware unfriendly. RISC has fixed instruction lengths, load-store instruction sets, limited addressing modes and limited operations.

User level ISA defines normal instructions needed for computation. A mandatory base integer ISA (I) includes ALU, Branches/jumps and Loads/stores. 

Standard extensions:
+ M: Integer Multiplication and Division
+ A: Atomic Instructions
+ F: Single-Precision Floating-Point
+ D: Double-Precision Floating-Point
+ C: Compressed Instructions (16 bit)
+ G = IMAFD

An instruction includes `Opcode + Operand specifiers`.

RISC-V has 6 instruction formats which are all 32 bits wide. They are named R,I,S,SB,U and UJ. There are 32 registers (excluding PC), each holds a 64-bit integer. The register file has 2 read ports and 1 write port.

#image("imgs/riscvformat.png")

`add x5, x6, x7`: arithmetic instruction format (R format). `func7(7) + rs2(5) + rs1(5) + func3(3) + rd(5) + opcode(7)` Here `x5,x6,x7` correspond to `rd,rs1,rs2`.

`ld/sd x5, 24(x6)`: load/store doubleword. The memory address is 64-bit, and is formed by adding `x6` (base address register) to the offset value (12-bit, $plus.minus 2^11$ bytes). The load instruction is in the I format. `immediate(12) + rs1(5) + func3(3) + rd(5) + opcode(7)` The store instruction is in the S format. `imm[11:5](7) + rs2(5) + rs1(5) + func3(3) + imm[4:0](5) + opcode(7)`

`lb/sb` are provided to move bytes. Use signed extension when loading. When storing, ignore the upper bytes.

`addi sp, sp, 4`: immediate instruction. I format.

`lui x5, 34354`: load upper immediate. The least significant bits are filled with 0. U format. `imm[31:12](20) + rd(5) + opcode(7)`

Conditional branch: SB format. `imm[12,10:5](7) + rs2(5) + rs1(5) + func3(3) + imm[4:1,11](5) + opcode(7)`

```asm
beq rs1, rs2, L1 #goto L1 if rs1 == rs2
bne rs1, rs2, L1 #goto L1 if rs1 != rs2
```

Branch destination is specified using *PC relative address*. So the branch distance is $[-2^10,2^10-1]$ words from the instruction after the branch instruction.

`jal x1, ProcedureAddr`: procedure call (saves PC+4 in `x1`). UJ format. `imm[20,10:1,11,19:12](20) + rd(5) + opcode(7)`. When return, use `jalr x0, 0(x1)`. A long jump can be performed with `lui + jalr`.

Stack is used when a callee needs more register.

Instructions for synchronization. Consider a simple lock: check the value of the lock, value 0 indicates that the lock is free while value 1 indicates that the lock is unavailable. It can be implemented with the following compare-and-swap atomic operation:

```
Word CAS(Word *addr, Word old_val, Word new_val) {
  Word value = *addr
  if (value == old_val)
    *addr = new_val
  return value
}
```

CAS is too heavy, so RISC-V uses two R-type commands.
```asm
lr.d x5, (x6) # x5 = Mem[x6], load-reserved dword
sc.d x7, x5, (x6) # Mem[x6] = x5; x7 = 0/1, store-conditional dword
# If the contents of the memory location specified by the load-reserved 
# are changed before the store-conditional to the same address occurs,
# then the store-conditional fails and does not write the value to the memory.
```

The addressing modes include register addressing, base addressing, immediate addressing and PC-relative addressing.

An RISC-V cheatsheat can be found #link("./RISCV_CARD.pdf")[here].

== RISC-V ALU & Basic Architecture

=== ALU 

An ALU usually takes two inputs, a mode of operation and outputs a result. It also sets some flags.

A *full adder* maps $(a,b,c_"in")$ to $(s,c_"out")$. An adder based on 32 full adders is called a 32-bit ripple carry adder/subtractor. (There are more efficient implementations.) Overflow can be detected by xor-ing the carry into MSB and the carry out of MSB. 

Shift operations: `sll,srl,sra` etc.. `sra` uses msb-extends.

Typical implementations of multiplication hardwares include RCA (shift & add) and CSA. In RISC-V, multiply instructions include `mul` and `mulh`, which compute the lower part and the higher part of the product respectively.

Division is implemented naively. 

Big and small numbers are represented using extra float point registers `f0 - f31`. The IEEE 754 FP standard encoding takes the form of $(-1)^s times (1+F) times 2^(E-"bias")$.

`flw f1, 54(x5): # f1 = Mem[x5+54]`
`fsw f1, 58(x5): # Mem[x5+58] = f1`

`fadd.s` and `fadd.d`: for single/double precision operations.
`flt.s` and `flt.d`: comparison.

=== Architecture

*Register Transfer Level (RTL)* is a description of data flow between registers. It gives a meaning to the instructions. A lower-level description is *gate-level simulation*.

Datapath components are either *combinational elements* (similar to gates) or *storage elements*. Multiplexor is a simple multifunctional logic unit. A writable storage element requires clocking for synchronization. Control signal is used to select the operations / control the flow of data.

A typical execution in a clock cycle is as follows. (i) State element 1 updates. (ii) Data passes through the combinational elements. (iii) Data reaches state element 2 before next update. The clock cycle must be long enough.
- $T_"clk_q"$: Clock to the output delay through a register
- $T_"max_comb"$: The longest delay through combinational logic
- $T_s$: Setup time that inputs to a register must be stable before clock edge
- $T_h$: Hold time (that inputs to a register) must hold after the arrival of a clock edge, usually satisfied since $T_"clk_q" > T_h$

$ T_t >= T_"clk_q" + T_"max_comb" + T_s $

=== Single Cycle Datapath

Fetch: read instruction, update PC

#image("imgs/fetch.png")

Decode: send opcode and function field to the control unit, reading two values from the register file

#image("imgs/decode.png")

Execute R: perform the op and funct operation on rs1 and rs2, store the result to register file

#image("imgs/execR.png")

Execute L/S: compute address, then load/store value

#image("imgs/execLS.png")

Execute Branch operations: compare the operands read during decoding phase and compute the branch target address by adding the update PC to the 12-bit signed-extended offset field in the instruction

#image("imgs/execB.png")

The next figure combines R-type and memory access instructions by using multiplexors.

#image("imgs/RMem.png")

The *control* selects the operation to perform and controls the flow of data. The `op` field is in bits 6-0. The addresses of registers to be read are specified in rs1 field (bits 19-15) and rs2 field (bits 24-20). Addr. of register to be written is in rd (bits 11-7).
Another operand can also be a 12-bit offset for branch or L/S instructions.

#image("imgs/control.png")

The clock cycle must be timed to accommodate the slowest instruction (`load`). Some functional units (e.g. adders) must be duplicated.

=== Multi-cycle Datapath

An instruction is broken into shorter cycles. A functional unit can be used more than once per instruction (in a different cycle). To determine the current cycle and control signals, use a finite state machine.

There are 5 steps per each instruction: Ifetch (Instruction Fetch and Update PC), Dec (Instruction Decode, Register Read, Sign Extend Offset
), Exec (Execute R-type; Calculate Memory Address; Branch Comparison; Branch and Jump Completion
), Mem (Memory Read; Memory Write Completion; R-type Completion (RegFile write)), WB (Memory Read Completion (RegFile write)).

Values are saved into an internal register at the end of a cycle.

#image("imgs/multireg.png")

A FSM contains a set of states, a next state function and an output function.

#image("imgs/fsm.png")

=== Pipelining

Pipelining requires enabling some datapath components at the same time, thus some of them are duplicated (like in single cycle datapath). Additional intermediate registers are used to record the PC and instruction. Control signals and other data are propagated through the pipeline via pipeline registers.

One register file is enough to support both the ID and WB, which go to separate ports. Writes occur in the *first* half of the cycle while reads occur in the second half.

It is helpful to simplify the diagram considering the registers as one big pipeline register between each stage.

#image("imgs/pipe.png")

Control signals are generated in the same way as the single-cycle processor. Some of the control signals won't be neeed for some next-level stages and clock cycles.

#image("imgs/pipectrl.png")

Pipelining does not improve latency. The speedup is less than 5 mostly due to imbalanced stages.

=== Hazards

Three types of pipeline hazards:
+ structural hazards: attempt to use the same resource by two different instructions at the same time;
+ data hazards: attempt to use data before it's ready;
+ control hazards: attempt to make a decision about program control flow before the condition has been evaluated and the new PC target address calculated.

Hazards can always be avoided by waiting.

*Structural hazards.*

e.g. A single memory would be a structural hazard. Solved with separate IM and DM.

e.g. Write register + read register. Use half of the cycle.

*Data hazards.* There are 3 generic data hazards: write after read (can't happen in 5 stage pipeline since WB is after ID), write after write (still can't happen, writes are always in WB), and read after write (caused by true independence).

RAW hazard 1. Register use.

#image("imgs/raw1.png")

Stalling can always solve the problem but it impacts CPI.

Results can be forwarded as soon as they are available. But during load-use hazard we still needs to stall one cycle.

#image("imgs/forward.png")

#image("imgs/luhazard.png")

Forwarding is implemented using pipeline registers. If two forwardings create a conflict between the result of the WB stage instruction and the MEM stage instruction, the latter should be forwarded.

```
if (EX/MEM.RegWrite
and (EX/MEM.RegisterRd != 0)
and (EX/MEM.RegisterRd = ID/EX.RegisterRs))
		ForwardA = 10
if (EX/MEM.RegWrite
and (EX/MEM.RegisterRd != 0)
and (EX/MEM.RegisterRd = ID/EX.RegisterRs))
		ForwardA = 10
  
if (MEM/WB.RegWrite
and (MEM/WB.RegisterRd != 0)
and (EX/MEM.RegisterRd != ID/EX.RegisterRs)
and (MEM/WB.RegisterRd = ID/EX.RegisterRs))
		ForwardA = 01
if (MEM/WB.RegWrite
and (MEM/WB.RegisterRd != 0)
and (EX/MEM.RegisterRd != ID/EX.RegisterRs)
and (MEM/WB.RegisterRd = ID/EX.RegisterRs))
		ForwardA = 01
```

RAW Hazard 2. Load-Use. This time a stall is mandatory. A hazard detection unit inserts a stall between the load and its use.

```
if (ID/EX.MemRead
and ((ID/EX.RegisterRt = IF/ID.RegisterRs)
or (ID/EX.RegisterRt = IF/ID.RegisterRt)))
stall the pipeline
```

The stall hardware prevents the instructions in the IF and ID stages from progress down the pipeline by preventing the PC register and the IF/ID register from changing. A _bubble_ is inserted between the `lw` instruction (in the EX stage) and the load-use instruction (in the ID stage). The control bits in the EX, MEM, and WB control fields of the ID/EX pipeline register to 0. 

For memory-to-memory copies (`ld` + `sd`), a stall can be avoided by adding forwarding hardware from MEM/WB register to the data memory input.

*Control hazards.* Caused by branch instructions.

This can be fixed by stalling (add 3 stalls before correct execution).

It is possible to move branch decisions earlier in pipe, to the ID stage. In this case forwarding from EX/MEM to ID comparison is required. If the *previous* instruction produces one of the branch source operands, a stall is needed.

== Branch Prediction

We dub whether a branch is taken or not _direction_ and the target address if it is taken _target_.

For conditional branches, predicting direction is difficult while computing target is easy; for indirect jumps and function returns the direction is always taken while predicting target is difficult.

*Static* direction prediction predicts the branch direction at compile time. Early predictors used always-not-taken strategies, and had about 30-40% accuracy. Always-taken has 60-70% accuracy.

BTFNT (backward taken, forward not taken) has advantage in loops. It has about 65% accuracy. Compiler directed prediction (running using test data) has about 75% accuracy.

*Dynamic* direction prediction. Branch history table (BHT) keeps a record of the previous branch behavior, allowing it to improve its predictions over time. It has 80% accuracy.

To handle short and frequently executed loops better, we can use 2-bit BHT instead (this makes the predicted direction more stable). Achieves around 90% accuracy.

It is possible to further improve branch prediction using branch correlation (to 96%) and hybrid predictors (to 97%).

A branch target buffer (BTB) caches the branch target address in the IF stage. 

Function returns are frequent and the address is difficult to predict with BTB. The return address stack solves this issue by saving the return address in a stack at call time.

== Multi-Issue Processor

The optimal number of stages is around 15.

A *dynamic multiple issue machine (superscalar)* consists of a number of pipelines that are working in parallel. Multi-port, multi-ALUs and multi-mux are needed.

If the instructions are dependent, super-scalar degenerates to pipelining. So the precessor must look ahead for independent instructions. The policy of issue and completion can be either in-order or out-of-order.

In-order: dependent on how the code is written.

Out-of-order: must remove true dependencies.

#image("imgs/superscalar.png")

*VLIW (very long instruction word)* is a static multiple-issue architecture (the decision is made by the complier). The sequential ISA is replaced with a new ISA where instruction-level parallelism is encoded. Sub-instructions within a long instruction are independent. There is a slot in a VLIW instruction for each specific functional unit.

#image("imgs/vliw.png")

The main difficulties are in the software side. Compiling techniques include loop unrolling and predicated execution (i.e. conditional move).

=== Conventional Optimization Techniques

Focus on reducing IC.

Register renaming & scheduling: eliminate false dependencies and dead codes.

Loop unrolling.

Function inlining.

Tree height reduction. Shorten critical path using associative law.

=== Optimization Techniques for ILP

To reduce CPI.

A basic block is a sequence of instructions with no branches into or out of the block. For general computation it is not big enough.

Trace scheduling is a type of global scheduling. It takes the execution trace (a sequence of basic blocks) of the common case and schedules code as if it had no branches. It checks misprediction at some point and goto the fix-up code if necessary.

Software pipelining is another optimization technique. Iterations are overlapped by starting the next iteration before the current iteration in the loop ends.

== Dynamic Scheduling 

Dynamic scheduling means *out-of-order execution*. It can potentially reduce stalls, but may introduce more hazards.

For WAW and WAR, the dependency is on name/location, not on data. So it can be solved by renaming registers (recorded in map-table). Specifically, we can map each data flow to a unique register. The output of each instruction is recorded in a new register, and each reference to its orginal output is then redirected to this new register. One can see that renaming can proceed in a streaming fashion. O3 works by fetching, renaming then scheduling.

_Scoreboard._ 5 pipeline stages: Dispatch, Issue, Rdop, Execute, WB. It doesn't use forwarding and simply stalls at WAW and WAR. 

#image("imgs/scorepipe.png")

The scoreboard (SB) is a control unit. It records the instruction status, FU status and reg status.

#image("imgs/scoreboard.png")

During each cycle, the SB checks the hazard (data & structural), and decides whether each instruction should proceed.

_Tomasulo Scheduling._ Remove false dependencies by register renaming; add forwarding. 3 stages: Issue, Exec. Comp., Write Result.

In the Tomasulo algorithm the new registers are named with the corresponding instructions. The *FP registers (FLR)* is a table with entries containing either a running instruction or the actual data. Each FU has a buffer (*Reservation station*), containing instructions with unresolved symbols. L&S instructions have something similar called *L&S buffers*. 

Whenever an execution (loading included) is finished, the data is transferred to *Common Data Bus (CDB)* and is forwarded to each RS/LSB. The data finally arrives at FLS at the write back stage.

#image("imgs/tomasulo.png")

_Re-Order Buffer._  Tomasulo does not handle exception and branch misprediction. Also, the RS cannot be freed until the instruction is finished, while its information is only needed before the instruction begins to execute.

FP registers are split into register alias table (RAT), re-order buffer (ROB) and architected register file (ARF). ARF is similar to the conventional register file, and appears to be updated in-order. Each RAT entry either points to a ROB entry or an ARF entry. ROB is the result of register renaming. Each ROB entry marks the original ARF before register renaming and the instruction who will update this ROB. ROB has a tail and a head.

Tomasulo with ROB has 4 stages: Issue, Execution, Write result and Commit. In the commit stage, if the ready bit is set in the ROB entry, the result is written to the ARF, and the RAT is redirected to the ARF.

#image("imgs/rob.png")

In Tomasulo with ROB, issue and commit are in-order while computation is out-of-order. Therefore, on branch misprediction or exception we can simply flush the instructions beyond this point, and no state is altered. Store instruction writes to memory after the instruction is committed so there is no need of a store buffer. 

== Cache

(Hardware) memory hierarchy technologies for *random access* include DRAM (high density, low power, cheap, slow) and SRAM (low density, high power, expensive, fast). Both DRAM and SRAM are volatile.

A conventional SRAM cell contains 6 transisters. #tufted.margin-note(image("imgs/sram2.png")) Wordline is used for cell selection; bitline is used for cell read or write.

Each DRAM cell consists of a transistor and a capacitor.

#image("imgs/dramcell.png")

A RAM is usually organized as a grid, consisting of word (row) lines and bit (data) lines. Each intersection is a DRAM/SRAM cell. Row decoder and column selector are used to locate the lines. Sometimes a buffer is used to store a row and reduce access time.

Two types of locality: temporal locality and spatial locality.

Larger memory hardwares are in general slower. So all memory is divided into several hierarchies.
+ Register file. Managed by compiler.
+ Instruction and data cache.
+ Second level cache (SRAM).
+ Main memory (DRAM). 
+ Secondary memory.

The first 3 levels are on chip. Cache and main memory are managed by hardware. The secondary memory is managed by OS, user and etc..

During each access the cache either hits or misses. Parameters include hit/miss rate, hit time and miss penalty.

=== Cache designs

_Direct mapped cache._ The address is divided into `tag + index + block offset + byte offset` (from high to low). Block offset is omitted when we use singleword blocks. When block size increases, the miss rate first goes down (more references to the same block) then goes up (less blocks in a cache).

_Set-Associative Cache._ Has multiple ways in a single set. The miss rate decreases as the number of ways goes up, but the return diminishes.

When a capacity miss happens, a cacheline is evicted from cache. There are several cache replacement policies.

_Least recently used._ Evict block with longest reuse distance. Difficult when more than 2 ways.

=== Cache optimization

Average memory access time summarizes the three knobs:
$ "AMAT" = "hit time" + "miss rate" times "miss penalty". $

*Reducing the miss rate.* Hardware prefetching watches the access stream and fetches blocks before they are demanded. The simplest form is sequential prefetching with a _stream buffer_, a FIFO of the next $N$ lines, each with a tag. Real processors combine several prefetchers (stride and PC-localized predictors, adjacent-line prefetch, L2 stream buffers), usually close to the core where access patterns are visible; prefetching at the LLC is harder because the cache is banked and hashed.

Compiler techniques reshape data access:
- _Merging arrays_: turn two arrays `val[]` and `key[]` into one array of compound elements, so one cache line serves both fields (spatial locality).
- _Loop interchange_: swap the loop order so the array is traversed in storage order rather than by column (spatial locality).
- _Loop fusion_: combine two loops over the same data, so the second pass hits in cache (temporal locality).

*Reducing the hit time.* A _virtually indexed cache_ uses the page offset of the virtual address to index the cache, overlapping address translation with the cache lookup; the tag must still be physical. Context switches would otherwise require flushing, which PID tags avoid; aliasing (two virtual addresses mapping to one physical address) is handled by anti-aliasing hardware or page coloring. A _trace cache_ stores already-decoded micro-operations along a dynamic instruction trace, so fetch follows taken branches without re-fetching and re-decoding; Pentium 4 used one.

== DRAM

Last-level cache misses are served by main memory, so DRAM latency and bandwidth set the miss penalty. Main memory is *DRAM*: one transistor and one capacitor per cell (1T1C). The capacitor holds the bit, the wordline turns the transistor on, and the bitline reads or writes the charge. DRAM is dense and cheap but much slower than SRAM. The capacitor is physically a _trench cell_ to keep the cell small. An SRAM cell of six transistors holds its value as long as it is powered, so it is faster but far less dense; a DRAM read costs tens of ns (50–100 ns on a row-buffer miss), roughly a hundred L1 hits. Latency is what one miss pays; bandwidth is what a stream of misses can consume.

Two consequences of analog storage:
- *Destructive read.* Accessing the cell shares charge with the bitline and leaves the cell near $V_"dd" / 2$. A sense amplifier detects the small difference and immediately writes the value back.
- *Leakage.* The capacitor discharges even when idle, so DRAM is _dynamic_: all rows must be refreshed periodically (the usual retention window is 64 ms). Refresh consumes bandwidth.

Refresh is scheduled by the controller, which commands the chip to read and rewrite every row once per retention window, issuing one refresh every $t_"REFI" = 64 "ms" \/ N_"rows"$ (about 7.8 µs with 8192 rows). An all-bank refresh takes $t_"RFC"$ (hundreds of ns) and blocks the whole chip; LPDDR4 and DDR5 can refresh one bank while the others keep serving. Refresh therefore costs a few percent of bandwidth, and more at high temperature because charge leaks faster. Repeatedly activating one row can also flip its neighbors (_row hammer_), which recent standards mitigate with targeted row refresh and refresh management.

=== MAT, bank, chip, rank, channel

A _MAT_ is a two-dimensional cell array with a row decoder, a column decoder and sense amplifiers. A row access copies an entire row into the sense amplifiers, which act as the _row buffer_; a column access then selects data from that buffer. This is why a DRAM address is a (row, column) pair. A column access that finds its row already open is a _row-buffer hit_; otherwise it is a _row-buffer miss_ and must pay a precharge plus an activate. A row is also called a _page_, which names the open-page and closed-page policies below.

#image("imgs/mat.png")

A _bank_ combines several MATs with global sense amps and shared peripheral logic; it is the basic unit that can be busy independently. A _chip_ contains several banks plus the I/O interface. A _rank_ is a group of chips that together provide the full bus width and are selected together by the chip-select signal. A _channel_ is a set of DIMMs (ranks) on one memory bus attached to a memory controller.

#image("imgs/bank.png")

#image("imgs/dramchip.png")

The hierarchy is a compromise. One huge array would share peripherals and be area-efficient, but long bitlines are slow and skew grows across the array; splitting into smaller MATs keeps sensing margins and access times manageable at the cost of more peripheral circuits. For example, a 512 Mb chip can be four 128 Mb banks, each bank a grid of MATs of a few hundred wordlines by a few hundred bitlines.

=== Timing and generations

Three commands define an access:
+ *Activate* (RAS): open a row and move it into the row buffer.
+ *Read/Write* (CAS): select a column in the open row.
+ *Precharge* (PRE): close the row and prepare the bank for another row.

Important delays:
- $t_"RCD"$: activate to column command (row to sense amp).
- $t_"RAS"$: minimum time a row stays active, so data can be restored.
- $t_"CAS"$: column command to data on the bus.
- $t_"CCD"$: minimum column-to-column spacing.
- $t_"BURST"$: duration of the data burst.
- $t_"RP"$: precharge time.
- $t_"RC" = t_"RAS" + t_"RP"$: full row cycle within one bank.

Module specifications quote the triple `CL-tRCD-tRP` in clock cycles, for example 22-22-22 on DDR4-3200. The clock is then 1600 MHz (0.625 ns per cycle), so 22 cycles is 13.75 ns: a row hit returns the first word after CL (13.75 ns), while a row miss adds $t_"RP" + t_"RCD"$ and costs about 41 ns. Bandwidth is data rate times bus width, so one 64-bit channel at 3200 MT/s peaks at 25.6 GB/s, and a 64 B line is a burst of eight transfers, or four cycles.

#image("imgs/readcyc.png")

Interface generations:
- _Asynchronous DRAM_ uses RAS/CAS strobes and no clock, so timing is open-loop.
- _Fast page mode (FPM)_ keeps the row open and issues several CAS accesses to it.
- _EDO_ puts a buffer between the sense amps and the data line, overlapping column-address capture with data output.
- _Burst EDO_ increments the column address internally, so a burst needs only one address.
- _SDRAM_ adds a clock; commands are sampled on the rising edge.
- _DDR_ transfers on both edges, doubling bandwidth. It also decouples the slow cell core from the fast I/O: a $2n$-bit internal prefetch is serialized onto the bus (DDR1 $2n$, DDR2 $4n$, DDR3 $8n$). This is why data rates can grow while the array core stays at a few hundred MHz.

=== Scaling capacity

To add capacity, stack dies or PCBs, or put more DIMMs on a channel. Stacking is the denser route: bond several dies on top of each other and connect them with through-silicon vias (TSVs). HBM pushes this to the limit—four to eight DRAM dies stacked beside the processor on an interposer, with a 1024-bit interface per stack. Its pins run slower than DDR, but the wide bus delivers much more bandwidth per watt in a small package, at the cost of capacity per package and price.

The second route, more DIMMs per channel, runs into the shared bus: address and command lines fan out to every chip on every DIMM, adding capacitance and distance-dependent delay, so the signal is attenuated and skewed. Solutions put a buffer on the DIMM:
- _RDIMM_ buffers the address/command signals and redistributes them.
- _FB-DIMM_ buffers all signals, including data, through an advanced memory buffer (AMB), at the cost of heat and money.
- _LR-DIMM_ buffers all signals without the extra control logic of an AMB.

=== Memory controller

The memory controller (MC) sits between the last-level cache and DRAM. It used to be off-chip in the north bridge, which added wire delay and tied its speed to the front-side bus; modern CPUs integrate it, so it runs at core speed but fixes the memory type (a DDR4 CPU only takes DDR4).

Its roles: accept and buffer requests from cores and I/O, arbitrate, translate physical addresses into {rank, bank, row, column}, queue commands (often per bank), schedule them, drive the signaling interface, and obey all timing constraints.

Two row-buffer policies dominate:
- _Open-page_: leave the row open after an access, hoping for more hits in the same row. A row-buffer miss then costs a precharge plus an activate, which is expensive.
- _Closed-page_: precharge immediately; better for sparse or random streams with little row locality.

_Bank-level parallelism_: while one bank precharges or activates, another can transfer data. All banks still share the chip's data pins, so only one transfer happens at a time. Address mapping decides how well this works: physical address bits are partitioned into rank/bank/row/column fields (e.g. RaBaRoCo). Which bits go where trades row locality against bank parallelism; binary invertible matrices give one-to-one mappings, and entropy-based mappings send low-entropy bits to the row and high-entropy bits to the bank.

A 32-bit example uses 3 bits of rank, 2 of bank, 14 of row and 10 of column, leaving 3 low bits as the byte offset inside a word that DRAM never sees. Taking bank bits from low addresses spreads consecutive lines over banks (parallelism, less row locality); taking them from high addresses does the opposite. Channel interleaving adds another level that stripes lines across controllers.

#figure(image("imgs/addrmap.png"), caption: [Decoding a physical address into rank, bank, row and column fields])

Scheduling principles:
+ Prioritize row-buffer hits, to maximize bandwidth.
+ Prioritize latency-sensitive applications, to maximize system throughput.
+ Ensure that no application is starved, for fairness.

The classical policy is *FR-FCFS* (first-ready, first-come-first-served): among requests whose bank is ready, serve row-buffer hits first and then the oldest request. It maximizes bandwidth but can starve a stream that keeps missing its row, hence the fairness rule.

Multiple channels add bandwidth: lock-step channels act as one wider interface (for example $2 times 64 = 128$ bits), while independent channels have separate controllers and can serve different requests. Across sockets, independent channels give NUMA: local memory is fast, remote memory goes over UPI and is slower.

=== Access flow

A last-level miss turns into a DRAM transaction in four steps:
+ The controller decodes the physical address into {channel, rank, bank, row, column} and appends the request to that bank's queue.
+ If the wanted row is not open, it precharges the bank (when another row is open) and activates the wanted row ($t_"RP" + t_"RCD"$), copying it into the sense amplifiers.
+ It issues the column command; after $t_"CAS"$ data appears on the bus and the burst delivers the cache line.
+ Depending on the page policy, the row stays open or is precharged for the next access.

Steps within one bank serialize, but the controller overlaps them across banks and channels. Bank-level parallelism is what turns a pile of high-latency requests into high bandwidth.

=== High-speed signaling

As data rates rise, the bus itself becomes the problem:
- *Power*: DRAM power scales with voltage and frequency. Each DDR generation lowers the core voltage, and the DIMM keying changes (184, 240, 240 and 288 pins) so a module cannot be inserted into the wrong generation.
- *Clock skew*: a central clock arrives at chips at different times. DDR1–3 use source-synchronous strobes (DQS) sent with the data, so the receiver captures data relative to its own strobe.
- *Reflection*: a signal reflects at the end of the bus and interferes with later data; termination resistors absorb it.
- *Noise*: reflections and crosstalk close the eye. DDR2 used a symmetrical T-branch so all chips see a similar delay; DDR3 moved to a fly-by topology with short stubs, which gives a predictable delay that the controller can compensate.

High-speed links are calibrated at boot rather than trusted blindly: the controller trains write leveling and read timing per bit, and on-die termination (ODT) absorbs reflections at the receiver. DDR5 moves the voltage regulator onto the DIMM (a PMIC) and adds on-die ECC, since smaller cells and faster signaling make both power delivery and errors harder.

== Multiprocessor

=== Flynn's taxonomy and memory organization

Traditional software assumes serial execution: one CPU runs a program broken into a series of instructions, one instruction at a time. Parallel computing uses multiple compute resources at once: the program is split into subprograms that run concurrently, each subprogram is again a series of instructions, and instructions from different parts execute simultaneously on different resources.

Flynn's taxonomy (1966) classifies machines by the number of instruction streams and data streams:
+ *SISD*: one instruction stream on one data stream, the conventional uniprocessor (UNIVAC 1, IBM 360, CDC 7600).
+ *SIMD*: one instruction operates on many data items; best for regular problems such as array processing, and the model behind GPUs (SIMT is its thread-level variant).
+ *MISD*: several instruction streams on one data stream; almost no real machine of this class has ever existed.
+ *MIMD*: independent instruction streams on independent data, the model of multicore CPUs, Cray X-MP and modern supercomputers. It is the most common form today and the subject of this lecture.

General programs are irregular, so their parallelism cannot be packed into one instruction stream, and replicating cores is how a chip keeps using transistors once ILP and clock scaling stop paying off.

The memory of a multiprocessor can be organized in several ways:
- *UMA* (uniform memory access): all chips go through one interconnect to one memory, so every core sees the same latency;
- *NUMA* (non-uniform memory access): memory is distributed between the chips, so a core's local memory is fast while a remote access crosses the interconnect and is slower;
- a *distributed memory* system, where every node owns its memory and nodes communicate only over the network (a cluster).

#image("imgs/mp-uma-numa.png")

=== Memory consistency

Two different ordering problems arise when processors share memory:
- *memory consistency* is about the *global* order of all memory operations from different processors, possibly to different locations;
- *cache coherence* is about the *local* order of operations from different processors to the *same* location (cache block).

#image("imgs/mp-consistency-coherence.png")

Consider `P1: A = 1; Flag = 1;` and `P2: while (Flag == 0) {}; print A;`. If the store to `Flag` becomes visible before the store to `A` — as happens when stores wait in a write buffer — P2 can print `A = 0`. Likewise `P1: A = 1; print B;` and `P2: B = 1; print A;` can both print 0.

A third effect is *diffusion*: even without reordering, a store travels over the interconnect and reaches caches at different times, so with a chain of dependent flags (`A = 1; if (A == 1) B = 1; ...`) a distant processor may see `B = 1` but still read `A = 0`.

A *memory consistency model* specifies the legal ordering of memory events when several processors access shared memory. The hardware is free to reorder only where the model allows.

=== Sequential consistency

*Sequential consistency (SC)*: the result of any execution is the same as if the memory operations of all processors were executed in one sequential order, and the operations of each processor appear in that order in program order. Equivalently, each processor issues operations in program order and there is one total order over all of them.

SC is easy to reason about but restrictive, since it forbids overlapping or buffering memory operations, and therefore slow. It is still strong enough to build mutual exclusion from ordinary loads and stores: Dekker's and Peterson's algorithms use two flags and a `turn` variable so that only one processor can enter the critical section.

=== TSO and relaxed models

*Total store order (TSO)* is the most widely used model (x86). Its hardware implementation is a FIFO write buffer per core: stores queue up and drain to memory in order, so store→store, load→load and load→store remain in program order, but a load can bypass the core's own pending store. Only *store→load* is reordered, which is exactly why the flag example fails.

Under TSO the experiment `X = 1; r1 = Y` on P1 and `Y = 1; r2 = X` on P2 can return `r1 = r2 = 0`; under SC at least one processor must see the other's store.

More relaxed models:
+ *PSO (partial store order)*: like TSO but stores to different addresses may reorder; more flexibility, harder reasoning.
+ *RMO (relaxed memory order)*: load→store, store→store, load→load and store→load may all reorder, and explicit fences are required where order matters.
+ *Weak consistency*: memory is consistent only at synchronization operations; between barriers operations reorder freely.

The ordering rules can be summarized as a matrix of the earlier operation (Op1) against the later one (Op2). `X` means the pair must stay in order, `B` means Op2 may bypass a buffered Op1.

#table(columns: 5, align: center,
  [*Op1* \ *Op2*], [*Load*], [*Store*], [*RMW*], [*Fence*],
  [*Load*], [X], [X], [X], [X],
  [*Store*], [B], [X], [X], [X],
  [*RMW*], [X], [X], [X], [X],
  [*Fence*], [X], [X], [X], [X])

The table shows TSO; for SC the `B` becomes `X`.

=== Cache coherence and snooping

Private caches create the coherence problem: a write updates one local copy while other copies, and possibly memory, stay stale. A *bus snooper* watches every transaction on the bus and updates the state of its own copy, so all caches agree on the block.

*Write-through cache.* Every write goes to memory and invalidates the other cached copies, so a block is either V (valid, equal to memory) or I (invalid). On a store the writer's copy becomes V and the other snoopers invalidate their copies; a later read misses and reloads from memory.

*Write-back cache: MESI.* A store does not go to memory, so the protocol needs more states:
- *M* (modified): dirty, and this is the only cached copy;
- *E* (exclusive): clean, and this is the only cached copy;
- *S* (shared): clean, possibly shared with other caches;
- *I* (invalid).

A snooper issues `BusRd` on a read miss, `BusRdX` to obtain a line for writing, and `BusWB` to write a dirty line back on replacement. It answers another request with `Flush` (data on the bus, taken by both memory and the requester) or `Flush*` (data only to the requester).

#figure(image("imgs/mp-mesi.png"), caption: [MESI transitions for one cache: blue transactions are the local processor's, red ones are snooped from other processors.])

Typical transitions:
- read miss with no other copy: `PrRd` / `BusRd`, I→E;
- read hit in E stays E, and a write hit in E goes silently to M;
- write on a block in S or a write miss: `BusRdX`, invalidating the other copies, then M;
- snooped `BusRd` on E: supply the data and go to S;
- snooped `BusRd` on M: flush the dirty data and go to S;
- snooped `BusRdX`: invalidate (flush first if M), going to I;
- replacement of an M line: `BusWB`, then I.

Variants of the write-back protocol:
+ *MSI* (RISC-V): no E, so every read miss leaves the block S and the first write to a private copy still needs `BusRdX`.
+ *MEI* (PowerPC 755): no S; a second reader invalidates the first, keeping one cached copy.
+ *MOESI* (AMD Opteron, UltraSPARC): adds *O* (owned, dirty and shared). On `BusRd` the M owner becomes O and supplies the data without updating memory.
+ *MESIF* (Intel Nehalem): adds *F* (forwarding); one sharer is designated to answer requests for the block, removing duplicate transfers.

With multi-level caches, snooping every level is too expensive. Intel uses L2 as a *snoop filter* with an inclusive policy: an L2 eviction forces the L1 line out, and L1 is write-through so that L2 always holds the current data.

#image("imgs/mp-snoopfilter.png")

=== Directory-based coherence

Snooping does not scale, because every cache must watch every request. A *directory* records who has what for each block: one modified bit plus a presence bit per node. A centralized directory is simple but adds a contention point and costs $O(P)$ bits per block.

In a large machine the interconnect is no longer a bus and memory is physically distributed, so the directory is distributed as well: every address has a *home* node, which keeps that block's directory entry next to its memory.

#image("imgs/mp-directory.png")

Read miss, block clean and shared: the requester visits the home; the home returns the data and adds the requester to the presence bits.

Read miss, block dirty: the home returns the owner's ID; the request is forwarded to the owner, which sends the data to both the requester and the home; the block then becomes clean and shared.

Write miss: the home returns the sharers' IDs, updates the directory, and sends invalidations; the sharers acknowledge, the home invalidates its own copy and acknowledges, and only then does the write proceed at the requester. The home serializes requests to its blocks, which yields a total order per location.

=== Case study: Intel server chips

Haswell-EP (Xeon E5 v3) divides the LLC into slices around a bidirectional ring. Each core has L1 I/D and L2 and reaches an L3 slice through a *CBox*, the LLC coherence engine that handles snoops and directory state for the slice.

#image("imgs/mp-mesh.jpg")

Skylake-SP (Xeon Scalable) replaces the ring with a *mesh*: cores, LLC slices and I/O tiles sit on a two-dimensional grid. The CBox is renamed *CHA* (caching and home agent); each CHA owns a slice, acts as the home for the addresses mapped to it, and takes part in coherence — in effect a hardware distributed directory.

=== Design considerations

Three decisions define a coherence design:
+ *cache type*: write-through or write-back, multi-level support and inclusion policy;
+ *mechanism*: bus snooping or directory;
+ *protocol*: invalidation or update on a write, and the state set (MSI, MESI, MOESI, MESIF).

== Non-Volatile Memory

SRAM and DRAM are *volatile*: once the power is removed, the stored charge disappears. A *non-volatile memory* (NVM) instead holds its state with no power, so it can serve as storage or as a persistent tier of the memory hierarchy.

The first floating-gate memory, the basis of flash, was demonstrated by Dawon Kahng in 1967; flash followed from Fujio Masuoka in 1980. The conventional hierarchy separates MOS memory into RAM (SRAM, DRAM) and ROM (mask ROM, PROM, EPROM, EEPROM and NAND/NOR flash). Newer technologies replace charge storage with a material state: *PCM* uses the phase of a chalcogenide, *MRAM* the magnetization of a magnetic tunnel junction, and *FeRAM* the polarization of a ferroelectric. Because these can be both persistent and fast, they are candidates for *storage-class memory* (SCM), a level between DRAM and storage. The requirements are scalability, reliability, long endurance, several programmable resistance states and low device-to-device variation.

=== Resistance as a bit

In a resistive NVM, a cell is a programmable resistor and the bit is its resistance. Low resistance is logic 0 and high resistance is logic 1. *Programming* drives the material from low to high resistance, and *erasing* drives it back.

Resistance is a relative quantity, so a read needs a *reference*. A small voltage is applied and the current is sensed: a high current means low resistance (0), a low current means high resistance (1). The bias must be small enough not to disturb the stored state.

=== Flash

#figure(image("imgs/nvm-flash-cell.png", width: 100%), caption: [A floating-gate flash cell. Programming raises the control gate to about 20 V and drives electrons into the floating gate by Fowler–Nordheim tunneling.])

A flash cell is a MOSFET with a *floating gate* (FG) between the control gate and the channel, surrounded by insulator. The stored bit is the amount of charge trapped in the FG.

- *Program.* The control gate is raised to about 20 V while the substrate is grounded. The field across the thin insulator is strong enough for *Fowler–Nordheim (FN) tunneling*, and electrons pass into the FG. The negative charge raises the cell's threshold voltage, so the cell is harder to turn on: high resistance, logic 1.
- *Erase.* The bias is reversed: control gate at 0 V, substrate at about 20 V. Electrons tunnel out of the FG, the threshold falls, and the cell conducts: low resistance, logic 0.
- *Read.* With the control gate at 0 V and a small drain bias (about 1 V), a programmed cell stays off while an erased cell conducts. Trapping the electrons behind the insulator is what makes the state non-volatile.

In an array, cells share wordlines (control gates) and bitlines (drains). Reading one cell requires the unselected cells in the same string to conduct, so their wordlines are raised to a *pass voltage* $V_"pass"$ (about 4.5 V) that creates a channel regardless of their stored charge.

Flash arrays come in two layouts, distinguished by how bitlines are shared:
- *NOR* connects each cell between a bitline and ground, giving random access and fast reads (0.1–1 µs). It is used for code.
- *NAND* connects cells in series strings, which gives a smaller cell (more than twice the density of NOR) but slower reads (1–10 µs) and writes (100–1000 µs), and about 10× worse endurance than NOR. It is used for data.

The lecture labels the programmed state as 1. Many NAND datasheets use the opposite convention (erased is 1), so check the polarity before comparing with a device.

=== Phase-change memory

#figure(image("imgs/nvm-pcm-cell.png", width: 100%), caption: [A PCM cell and its programming pulses. SET crystallizes the GST with a long, moderate pulse; RESET melts it and quenches it into the amorphous phase.])

A PCM cell is a plug of *GST* ($"Ge"_2 "Sb"_2 "Te"_5$, a chalcogenide) between a top electrode and a heater. The bit is the phase of the material: amorphous GST has high resistance (0), polycrystalline GST has low resistance (1).

Writing is *Joule heating*: current through the heater heats the active region, and the cooling history selects the phase.
- *SET* (to 1): a medium current above the crystallization current but below melting, held for a long pulse (100 ns–10 µs), crystallizes the GST.
- *RESET* (to 0): a high current above the melting current, followed by a fast quench (under 50 ns), freezes the GST in the amorphous phase.
- *Read*: a small bias measures the resistance without heating the cell enough to change its phase.

=== Array operation

The cell sits at the crossing of a wordline and a bitline, and four terminal voltages are enough to operate it: ground, a negative substrate bias, a positive gate voltage (to form a channel) and a positive drain voltage (to drive current). In a NAND string the cells are in series between a bitline and a common source line, with select transistors (SSL at the top, GSL at the bottom) isolating the string. With 128 wordlines per string, for example:

- *Read*: bitline 1 V, selected wordline 0 V, all other wordlines 4.5 V ($V_"pass"$), SSL/GSL/CSL 4.5 V. Only the selected cell can block the string, so the bitline current reveals its state.
- *Program*: selected wordline about 20 V ($V_"pgm"$), other wordlines about 10 V ($V_"pass"$), SSL/GSL at $V_"cc"$. A 0 V bitline gives the selected cell a strong field and electrons enter its FG; a $V_"cc"$ bitline raises the channel potential and inhibits programming.
- *Erase*: wordlines at 0 V, bitlines and select lines floating, 22 V on the substrate; electrons leave the FG of the whole block at once.

Erase is therefore block-granular in flash, while reads and programs are page-granular. Operating one cell also perturbs its neighbours: the $V_"pass"$ on unselected wordlines can inject charge (*read disturb*), and the high wordline and bitline voltages couple to adjacent cells (*program interference*, WL-to-WL). Page scrambling, which maps adjacent logical pages onto non-adjacent cells, spreads this damage.

=== Multi-level cells

Density can also grow by putting more than one bit in a cell. The threshold distribution of a flash cell is split into $2^n$ windows: SLC has two (1 bit), MLC four (2 bits), TLC eight (3 bits). A cell then stores an LSB, a CSB and an MSB, and the three bits are read as separate pages. The same idea applies to PCM, using several resistance levels.

#figure(image("imgs/nvm-mlc.png", width: 100%), caption: [SLC, MLC and TLC threshold distributions. More levels mean narrower windows, more careful programming and more read sensing margin.])

Programming a multi-level cell needs a controlled amount of charge, so flash uses *incremental step pulse programming (ISPP)*: apply a program pulse, verify the threshold, and repeat with a slightly higher $V_"cg"$ until the target window is reached. The number of pulses, and therefore the latency, depends on how far the cell has to move and on its position in the distribution. In TLC the three page types thus have very different write latencies.

#table(columns: 3, align: center,
  [*Page*], [*Average (ms)*], [*Max (ms)*],
  [LSB], [0.54], [0.67],
  [CSB], [2.12], [3.03],
  [MSB], [4.81], [7.12],
  [*15K RPM HDD*], [2.0], [4.2])

The MSB pages of TLC NAND can be slower than a high-performance rotary disk. This *intrinsic latency variation* means that a drive cannot quote a single write latency.

PCM multi-level cells use the same program-and-verify idea over resistance levels. Their difficulty is *resistance drift*: after a cell is crystallized, relaxation of the mechanical stress left by the volume change lets it slowly amorphize, so its resistance creeps upward with time and the levels move. A periodic refresh/rewrite, similar to DRAM refresh, restores the levels.

=== Reliability

NVM is not perfectly non-volatile. Errors come from the material and from the array.
- *Retention error* (material level): the stored state slowly relaxes toward a more stable, more disordered state. In flash, electrons leak from the FG through traps in the insulator by *trap-assisted tunneling (TAT)*. In PCM, the amorphous RESET state is not thermodynamically stable and crystallizes over time, especially at high temperature; the crystalline SET state is thermally stable, which is why retention is usually measured on RESET.
- *Disturbance error* (array level): as described above, reading and programming one cell changes its neighbours. The errors are architectural rather than fundamental: they appear because cells share wordlines and bitlines, not because the material itself is unstable.

=== Capacity and address translation

Once NVM makes main memory terabyte-scale, the page table becomes a problem. With 4 KiB pages, a 17 GiB database buffer needs 4.25 million pages; 1000 processes at 4 B per PTE need 16 GiB of page tables, and a 1024-entry TLB covers only 0.024% of the pages. Hugepages enlarge the page to 2 MiB or 1 GiB, which removes one or two levels of the radix tree: a 2 MiB page uses 21 offset bits (bypassing the PMD) and a 1 GiB page uses 30 bits (bypassing the PUD and PMD). The same 17 GiB then needs about 8700 hugepages, the TLB covers 11.76%, and the page tables shrink to 33 MiB.

=== Technology comparison

#figure(
  table(columns: 7, align: center,
    [*Technology*], [*Maturity*], [*Read*], [*Write*], [*Retention*], [*Endurance*], [*3D*],
    [Memristor], [prototype], [$< 10$ ns], [20–30 ns], [$> 10$ years], [$10^12$], [yes],
    [STT-MRAM], [prototype], [10–30 ns], [13–95 ns], [weeks], [$10^15$], [no],
    [PCM], [product], [20–70 ns], [50–500 ns], [$< 10$ years], [$10^7$–$10^8$], [no],
    [DRAM], [product], [10–50 ns], [10–50 ns], [$< 1$ s], [$> 10^17$], [no],
    [Flash], [product], [25 µs], [200 µs], [about 10 years], [$10^3$–$10^6$], [yes],
    [HDD], [product], [5–8 ms], [5–8 ms], [about 10 years], [--], [n/a],
  ),
  caption: [Order-of-magnitude comparison. Numbers from the lecture's table (Bahn, 2020).],
)

The table shows the trade-off: flash has huge capacity and persistence but microsecond latency and limited endurance; PCM has read latency comparable to DRAM while remaining non-volatile; STT-MRAM and memristor are faster still but not yet mature products. This is the gap SCM is meant to fill.

== Solid-State Drives

=== Erase-before-write

NAND flash programs in *pages* but erases in *blocks*. The pages of a block share one substrate, so the erase unit is hundreds of pages while the program unit is one page (typically 4 KiB). A programmed page cannot be written again until its whole block is erased, a property called *erase-before-write*.

An SSD therefore cannot overwrite data in place the way a disk overwrites a sector. The controller runs a *flash translation layer* (FTL) that hides the restriction: the host addresses *logical page numbers* (LPNs), and for each write the FTL picks a free, already erased physical page, writes the new data there, and repoints the LPN to it. The old physical page is *invalidated* but keeps its stale data until its block is reclaimed. The update is *out-of-place*: the host sees an in-place write, while the data moves.

#figure(image("imgs/ftl-write.png", width: 100%), caption: [The three steps of a page-level write: invalidate the old page, allocate a free page elsewhere, and collect garbage when free blocks run low. Each step needs its own metadata.])

=== The mapping table

The FTL is firmware on the SSD controller, which is a small multiprocessor with caches and a DRAM sitting between the host interface and the NAND packages. Its jobs are address translation, garbage collection, wear leveling, parallelism/load balancing and bad-block management.

#figure(image("imgs/ssd-arch.png", width: 100%), caption: [The FTL runs on the multi-core controller. The mapping table is cached in SRAM and kept in DRAM, so a power failure loses it.])

The core data structure is the *mapping table*: indexed by LPN, it stores the physical page number as `Block# + Page#`. Because the table is far too large for SRAM and dies with DRAM, it is not stored but *rebuilt*: each physical page's *spare area* (OOB, 32–64 B out of a 2–4 KiB page) records the page's LPN, ECC and an *invalid flag*, so the controller can recover the mapping by scanning pages, or the first two or three pages of each block. Per-block state is kept in a *block info table*: the *erased flag*, the *sequence\#* allocation pointer and the *valid page count*.

=== Page-level mapping

In page-level mapping every write allocates a new page and no valid page is ever copied except by GC. A write touches three pieces of metadata:

+ *Invalidate* the physical page that the LPN currently maps to (clear its valid bit).
+ *Allocate* the next page of the current open block, tracked by its sequence\#, and repoint the mapping. When the block fills up, the FTL opens another erased block.
+ *Collect* garbage: once the number of erased blocks drops below a threshold, pick victim blocks, copy their valid pages, and erase them.

This loop is simple, but a practical FTL also keeps a *reverse map* (PPN to LPN) with a per-block valid bitmap so GC can find stale pages without scanning the flash, per-block P/E counters for wear leveling, and a crash-consistent copy of the metadata — journaling, or a periodic dump of the DRAM table. Every dump writes extra data, which costs bandwidth and endurance.

The mapping table is the main cost. For a 128 GB drive with 4 KiB pages there are 32 M pages; at 4 B per entry (an ideal that real entries exceed) the table is 128 MB, and a 512 GB drive needs 0.5–2 GB of DRAM for the table alone. Rebuilding it at 20 µs per page read takes about 10 minutes on the 128 GB drive.

=== Block-level and hybrid mapping

The obvious fix is to translate whole blocks: map a logical block to a physical block and keep the page offset fixed. The table shrinks to one entry per block (64 K blocks, 256 KB, for the same drive). The price moves to writes: because the offset is fixed, updating page 2 forces the FTL to copy every valid page to a fresh block.

The *replacement block* scheme softens this: an updated data block gets a chain of replacement blocks, new data goes to the newest one, and a *merge* folds the chain back into a single block. It avoids copying on every update, but wastes replacement blocks, makes reads traverse the chain, and still handles repeated updates to the same page poorly.

*Hybrid mapping* uses both kinds of blocks. Most blocks are *data blocks*, managed at block granularity; a small number are *log blocks*, page-mapped, that absorb small writes and updates to data blocks. When a log block fills, a *merge* folds it back. The schemes differ in *log block associativity*, i.e. how a few log blocks are shared by many data blocks:

+ *BAST (1:1)*: one log block per data block. Simple, but writes to many different data blocks evict barely used log blocks — *log thrashing* — and GC then merges almost-empty log blocks.
+ *FAST (N:N)*: a log block can serve any data block. Utilization is high, but the delayed merge must copy valid pages out of many data blocks at once, so GC is expensive.
+ *Superblock (N:K)*: N adjacent logical blocks share K log blocks, with mapping done at the superblock level; any page of the superblock may live in any of its data or log blocks. This trades FAST's utilization against bounded GC cost.

=== Garbage collection

GC is a block-level copy-on-write. Pick a *victim*, take an erased block, copy the victim's valid pages into it (one read and one write per page, each updating the map), erase the victim, and update the block info. The usual victim is the block with the fewest valid pages, since those are the pages that must be copied.

The cost is not only copying. Host requests are blocked while pages are copied and while the block is erased (about 5 ms), so a random-write workload can trigger GC for nearly every request. On a SATA SSD, 100% random writes raise latency 11× and cut bandwidth 3× — the *write cliff* — and unlike a managed-runtime GC it does not recover, because the drive keeps needing free blocks.

The overheads follow from erase-before-write and from the mismatch between the page-sized write and block-sized erase, so they can be reduced but not removed. There are four levers: *fewer valid pages* (TRIM, FTL-level invalidation), *scheduling* (run GC in idle time as *background GC*), *faster or parallel GC* (copy over several channels, stage copies in SLC blocks), and *suspension* (pause GC when a host request arrives). Background GC is the hardest to deploy: request arrivals are unpredictable, an early GC copies pages that may soon be overwritten (wasting endurance), and it burns power while the host is idle — which is why few drives actually do it.

=== Write amplification and wear leveling

GC's extra writes are measured by *write amplification*:
$ A = ("pages per block") / ("free pages gained by GC") . $
A block of four pages that yields three free pages after copying one valid page costs $A = 4\/3$. The quantity depends on utilization $rho$ (fraction of the device holding valid pages): the fuller the drive, the more each GC copies. Random victim selection gives
$ A_"random" = 1 / (1 - rho), $
while the greedy choice (least valid pages) gives
$ A_"greedy" = 1 / (1 + rho W((-e^(-1\/rho)) / rho)), $
where $W$ is the Lambert $W$ function. At 93% utilization the random policy writes 14.3× the host's data and greedy 7.3× — greedy is optimal for write amplification.

Greedy is however the worst for *wear leveling*: it keeps erasing the same few blocks and exhausts their P/E budget. Wear leveling is scored from 0 to 1 by how evenly erase counts are spread over the blocks (1 is perfect); random selection maximizes it. The *randomized greedy algorithm* (RGA) picks the least-valid block among $d$ randomly chosen ones: with $d = 2$ it already gets nearly greedy's write amplification and about 0.8 of random's wear leveling.

=== TRIM

The SSD does not know that a file was deleted — the host simply stops reading those LBAs — so GC keeps copying dead pages. TRIM makes deletion explicit: the host names LBA ranges and the FTL invalidates the corresponding pages. The name depends on the interface: *Deallocate* in an NVMe dataset-management command, *TRIM* in ATA, *Unmap* in SCSI.

Implementations sit between two extremes. *I-TRIM* only updates the mapping and answers quickly, deferring the erases; its latency is 400 µs–10 ms depending on the range, because the mapping table must be loaded and stored. *E-TRIM* erases the target blocks in real time and can take over 500 ms for a 2 GB request.

Measurements show TRIM works for *sequential* ranges, where whole blocks become invalid, but barely helps for *random* ones: the named LBAs are scattered across blocks that still hold valid pages, so few blocks become free and the erases only add stalls. The fix is to buffer TRIM commands and erase a block once no valid page remains, which complicates the mapping and the metadata, so vendors rarely honor it for random patterns.

=== Over-provisioning

Every drive reserves spare capacity. The decimal-to-binary gap already hides 7.4% (1 GiB is 1.0737 GB), and vendors add 0–28% more. The *over-provisioning* ratio is (total capacity − user capacity) / user capacity. Hidden blocks are what keep GC cheap: they lower write amplification, raise write bandwidth, and — because GC runs less — extend the drive's endurance.

The whole design follows from one asymmetry: the host writes in place, but flash programs in pages and erases in blocks. Mapping, GC, TRIM and over-provisioning are the machinery that reconciles the two.

== SSD Architecture and Host Interface

The FTL sees the SSD as a set of flash resources that can work at the same time. A _channel_ is a memory bus driven by a flash controller; several flash packages, or *ways*, hang off one channel; a package contains several *dies*; a die is divided into *planes*. The host interface and the embedded processor sit at the top, and the processor runs the FTL, buffer management and I/O scheduling.

#figure(image("imgs/ssd-parallelism.png", width: 58%), caption: [Channels are independent buses; the packages on one channel are ways.])

Parallelism exists at four levels, from coarsest to finest:
+ *Channel striping*: different requests are sent to different channels, each with its own bus.
+ *Way pipelining*: requests on one channel go to different packages. They share the bus, so transfers cannot overlap, but the slow internal array operations of different packages can.
+ *Die interleaving*: a request to one package is spread over its dies, which have separate registers and array cores.
+ *Plane sharing* (multi-plane operation): one command operates on two planes at once, sharing wordlines.

Vendors name these differently (bank interleaving, package interleaving, multi-plane mode), so what matters is the level of the resource being used in parallel. The layout provides the parallelism; the software has to allocate pages and order requests to use it.

=== Page allocation

The FTL chooses a physical page when the host writes one, and the allocation order decides which levels consecutive writes use. The notation names the levels in the order the allocator walks them: *CWDP* is channel-first (channel striping), then way (way pipelining), then die (die interleaving), then plane; *WCPD* is way-first, *DPCW* die-first and *PDCW* plane-first. Each first letter allows six permutations of the other three, for 24 orders in all.

#table(
  columns: 3,
  align: (left, left, left),
  [*Order*], [*First resource*], [*Parallelism*],
  [CWDP], [channel], [channel striping],
  [WCPD], [way], [way pipelining],
  [DPCW], [die], [die interleaving],
  [PDCW], [plane], [plane sharing],
)

The choice is a trade-off. With a 200 µs legacy page and a 240 µs two-page plane-sharing command, channel-first returns the first page sooner, while plane-first pays 240 µs for two pages and so gets a better rate. Which wins depends on the access pattern and on whether the host has enough outstanding requests to keep several resources busy.

=== Evaluation

A simulator with 8 channels × 8 packages (64 packages, dual-die), page-level mapping and greedy GC compares allocation orders on file-server, web, SQL and transaction traces:
- way-first and flash-level-first orders give higher IOPS, while channel-first gives shorter latencies;
- no order wins everywhere, since the best order depends on the request stream;
- average channel utilization is only 43.1%, and about 80% of total execution time is idle or waiting on bus contention, bus activation, flash-cell activation and flash-level conflicts.

The hardware supplies the parallelism, but a request stream that does not line up with it leaves most of the SSD idle. The scheduler, not only the allocator, must see the physical layout.

=== Host interfaces

SATA and SAS expose a single queue with tens of entries (NCQ has 32). *NVMe* instead provides many queues with many entries—up to 64K queues and 64K entries each—placed in host DRAM, typically one submission/completion queue pair per core, process or thread. Each pair is a circular *Submission Queue* and *Completion Queue* with head and tail pointers. The host enqueues by advancing the SQ tail; the device dequeues by advancing the SQ head and posts completions to the CQ, whose tail it advances. The device needs to keep only the head/tail values, not a copy of the queue.

NVMe also uses doorbell registers (DB-write) so that submitting a command needs no register read (one read costs about 2000 CPU cycles), message-signaled interrupts to steer completions to a chosen core, and per-queue doorbells to remove synchronization locks.

Interfaces differ in where the protocol lives. In an *H-type* interface (SATA, UFS, eMMC) a dedicated host controller has its own buffer, so the data is copied through host DRAM, the controller buffer and device DRAM. In an *S-type* interface (NVMe) the driver submits commands to a device controller that DMAs directly to and from host DRAM through physical region pages (PRPs). In an *Open-Channel SSD* the device exposes raw NAND and no FTL, so the host implements the FTL (LightNVM/pblk) and controls physical placement itself.

=== Case study: PAQ

The conventional host interface layer schedules requests on logical addresses. The FTL translates them to physical addresses and knows about channel, die and plane conflicts, but the scheduler above it does not. *Physically Addressed Queuing (PAQ)* moves queue and buffer management (QBM) out of the host interface layer and below the FTL, so that the scheduler can see physical addresses. It then
- *clumps* requests that do not conflict, and
- *plane-packs* requests mapping to the same package into multi-plane commands at runtime.

PAQ raises read bandwidth by about 45% on a mostly-random web trace and by up to 1.41× overall when both techniques are used. Gains are workload-dependent, and the combined scheme never slows a workload down.

== Redundant Arrays of Inexpensive Disks

Single devices fail and stay small. RAID combines several disks into one transparent disk: externally it reads and writes blocks as usual, internally a controller (CPU, RAM, non-volatile cache) maps blocks, checks parity and recovers from failures. Because disks fail mechanically and flash can fail silently, redundancy covers both.

In *RAID 0* (striping), consecutive blocks are laid out across $N$ disks: the disk is $"logical block" mod N$ and the offset is $"logical block" div N$. A large request is spread over all disks, so both sequential and random throughput scale with $N$, capacity is $N$ disks, and there is no redundancy. The *chunk size* (typically 64 KB) trades parallelism against locality: small chunks spread one request over more disks, while large chunks keep more of it on a single disk.

*RAID 1* mirrors every block on two disks. Capacity is $N\/2$, and one disk can fail. Reads may use either copy, so random reads reach $N R$, while writes must update both copies and reach only $(N\/2) R$. A mirrored write is not atomic across disks: a crash can leave one copy new and the other old. Controllers therefore keep a battery-backed write-ahead log of pending writes and replay it after a crash. *RAID 0+1* stripes an array and then mirrors it; *RAID 1+0* mirrors first and then stripes the mirrors. Both combine striping and mirroring, but $0+1$ loses the array if both stripes lose a disk, while $1+0$ survives one failure per mirror pair.

*RAID 4* adds one parity disk holding the XOR of the data blocks in each stripe. Capacity is $N-1$, and one disk failure is tolerated. A write must update parity. The efficient *subtractive* update reads the old parity and old data and computes $P_"new" = C_"old" xor C_"new" xor P_"old"$; every write still touches the parity disk, which serializes random writes and limits them to $R\/2$.

*RAID 5* rotates the parity blocks over all $N$ disks, spreading the parity writes. Random reads use all disks ($N R$), and a random write consists of two reads and two writes, giving $(N\/4) R$. Capacity and reliability are the same as RAID 4. *RAID 6* stores two parity blocks per stripe, usually with a Reed–Solomon code; it survives any two disk failures and loses capacity $N-2$, at a higher write cost.

#figure(image("imgs/raid5.png", width: 88%), caption: [RAID 5 rotates parity across all disks; the lower table shows the XOR that defines each parity block.])

#figure(
  table(columns: 5, align: center,
    [*RAID*], [*0*], [*1*], [*4*], [*5*],
    [Capacity], [$N$], [$N\/2$], [$N-1$], [$N-1$],
    [Tolerated failures], [0], [1], [1], [1],
    [Sequential read], [$N S$], [$(N\/2) S$], [$(N-1) S$], [$(N-1) S$],
    [Sequential write], [$N S$], [$(N\/2) S$], [$(N-1) S$], [$(N-1) S$],
    [Random read], [$N R$], [$N R$], [$(N-1) R$], [$N R$],
    [Random write], [$N R$], [$(N\/2) R$], [$R\/2$], [$(N\/4) R$],
    [Read latency], [$D$], [$D$], [$D$], [$D$],
    [Write latency], [$D$], [$D$], [$2 D$], [$2 D$],
  ),
  caption: [Throughput and latency of RAID levels. $S$ and $R$ are one disk's sequential and random rates, and $D$ is its access latency.],
)

RAID 0 gives the most capacity and performance, RAID 1 or 6 the most recovery, and RAID 5 the usual balance. A *hot spare* is an idle disk that is rebuilt automatically after a failure. RAID can be implemented in hardware (faster and more reliable, but hard to migrate to another controller) or in software (cheaper and portable, but slower and weaker, because of the consistent-update problem).

=== Case study: ScalaAFA

An all-flash array (AFA) stripes over SSDs and must keep up with the flash: SATA SSDs at 500 MB/s have given way to PCIe 5 SSDs at 13 GB/s. The common two-phase design first replicates writes (RAID 10) to acknowledge the host quickly, then converts them into parity stripes (RAID 5/6) in the background. Measurements with mdraid show the costs: one thread reaches only 36.9% of array bandwidth, the storage software stack and lock-based synchronization dominate, and during conversion parity generation causes large background I/O and write bandwidth drops by up to 88.5% (host–SSD communication overhead of 13.7×). Persisting the mapping table and flushing replicas add further write amplification.

*ScalaAFA* attacks each cost. It moves the array engine to user space (SPDK) with lock-free message passing, assigns disjoint SSD address ranges to threads so no locks are needed, places replicas so that a stripe's parity can be computed in place by the SSD's built-in XOR engine, stores mapping-table slices in the SSD OOB area for crash consistency, and keeps transient replicas in the SLC buffer instead of flushing them to shorter-lived MLC blocks. It reports 2.5× bandwidth, 52.7% lower average latency, near-ideal performance with only one or two threads (a thread:SSD ratio of 1:3) for 4+1 and 6+1 arrays, a 2.8× shorter macrobenchmark, 41.4% more RocksDB throughput and 38.6% less data on MLC blocks.