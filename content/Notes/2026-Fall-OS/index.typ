#import "../index.typ": template, tufted

#show: template.with(
  title: "操作系统",
  description: "2026 Fall",
  date: datetime(year: 2026, month: 9, day: 6),
  lang: "zh",
)

#set math.equation(numbering: none)

== Von Neumann Architecture

Buzz words: _Von Neumann architecture, memory-storage hierarchy, I/O device, bus._

Important concepts of von Neumann architecture include *instructions* and *program counter*. 

#figure(image("imgs/von-neumann.png"), caption: [Von Neumann Architecture])

Non von Neumann architectures: Harvard architecture (separate instruction memory and data memory), etc.

A major bottleneck is moving data between devices. Thus *memory-storage hierarchy* is developed.

#figure(image("imgs/memory-hierarchy.png"), caption: [Memory-storage Hierarchy])

Programmers deal with I/O devices with *device drivers*.

In Linux/Unix, the user space includes application and libraries; the kernel space includes portable OS layer and machine-dependent layer.

== Hardware Features for the OS

Buzz words: _Protection, protected/privileged instruction, event, fault, system call, interrupt._

=== Protections 

*Protected/privileged instructions*: some instructions of every CPU is restricted to use only by the OS. E.g., directly access I/O devices, manipulate memory management state, manipulate protected control registers, execute machine halt instruction.

The architecture must support *kernel mode* and *user mode*. OS executes in kernel mode. 

To switch from user mode to kernel mode, use a special system call (exception).

Memory management hardware (MMU) provices memory protection mechanisms. Manipulating MMU uses protected operations.

=== Events

An event is an "unnatural" change in control flow. Events stop current execution, change mode and/or context. The kernel defines a handler for each type of event.

Events are categorized into *interrupts* (caused by an external event) and *exceptions* (caused by executing instructions). Events are either unexpected or deliberate.

#align(center, table(columns: (auto, auto, auto), 
[], [Unexpected], [Deliberate], 
[Exceptions (sync)], [fault], [system call],
[Interrupts (async)], [interrupt], [software interrupt]))

Faults: detected and reported by *hardware*. Upon exceptional conditions, hardware faults and saves state. Some faults are handled by fixing the condition (e.g. page faults). Some faults are handled by notifying the process. Faults in the kernel cause the OS to crash.

System calls: used for a user program to do something privileged. ISA provides a system call instruction that causes an exception. The caller state is saved.

== Processes

Buzz words: _Process, execution state, address space, context switch, process control block (PCB)._

The process in the OS is an abstraction for execution (sometimes called job/task/sequential process).

A process has an *execution state* that indicates what is it currently doing: running/ready/waiting.

Each process has its own *address space*. The kernel is usually in the high memory.

#image("imgs/addrspace.png")

=== Process Data Structures

The kernel represents a process by a *process control block (PCB)*. It contains all the info about a process.

The OS maintains a queue for each state, each containing PCBs.

A *context switch* happens with two stages: the OS stops running a process and save its current hardware states into PCB; the OS is ready to start running a process and loads the hardware registers from the value stored in PCB.

=== Working on Processes

The `exec()` call stops the current process and load `prog` into the process' address space. It initializes hardware context and args for the new program, and places the PCB onto the ready queue. It does not create a new process.

`fork()` creates a child process.

`exit()` is used to end a process. (The OS does the cleanup process.)

`wait()` suspends the current process until a child process ends. `waitpid()` specifies the child process PID.

== Threads

Buzz words: _Threads, multithreading, sharing, scheduling._

The *thread* defines a sequential execution stream within a process (PC, SP, registers). The process defines the address space and general process attributes. Threads become the unit of scheduling.

The thread model includes shared information and private states. In special, each thread has its own execution stack (must not overlap).

Web servers create a new thread for each request.

OS-managed threads are called *kernel-level threads* or *lightweight processes*. *User-level threads* are managed entirely by the run-time system and are small and fast.

A thread is represented by a PC, registers, stack, and small *thread control block (TCB)*. Manipulating threads is done via procedure call.

User-level threads are invisible to the OS, so it might make poor decisions when scheduling. Solving this requires communication between the kernel and the user-level thread manager.

=== Implementing Threads

We focus on user-level threads.

We use *non-preemptive scheduling* when threads voluntarily give up the CPU with `thread_yield`.

== Memory Management

Buzz words: _Address space, physical/virtual address, relocation, internal fragmentation, external fragmentation, compaction, swapping._

Memory manager is the part of the operating system that manages the memory hierarchy. The goal of memory management is to provide a convenient abstraction for programming and to allocate scarce memory resources among competing processes to maximize performance with minimal overhead.

The OS provides virtual memory for managing memory.

=== Memory Abstraction

An (virtual) *address space* is the set of addresses that a process can use to address memory. Each process has its own address space (with some exceptions such as shared memory).

*Relocation* maps logical address to physical address. Static relocation converts to physical address for all memory accesses during loading. Dynamic relocation converts to physical addresses when an instruction is executed. 

Dynamic relocation is supported by the hardware named MMU (memory management unit). It has two special registers `base` and `limit`. If physical address is greater than `base + limit`, then protection fault is triggered.

When memory is full then swapping (between disk) is performed.

Memory management can be implemented with bitmaps or linked lists.

There are several memory allocation algorithms. (X-fit)

Memory compaction: merge with neighbors when is finished.

Buddy System: all free segments are in size of power in 2, find the smallest hole larger than the requested size.

Memory overlaying: different functions can reuse the same memory space if they are not dependent on each other. Virtual memory can be served as a replacement of the splitting procedure.

== Virtual Memory

Buzz words: _Paging, page table, segmentation, multi-level page tables, translation lookaside buffer (TLB)._

(Virtual) Pages are fixed-size units in the virtual address space. Page frames are the corresponding units in the physical memory. Paging solves the external fragmentation problem by using fixed sized units in both physical and virtual memory.

Virtual address has two parts: virtual page number (VPN) and offset. *Page tables* maps VPN to page frame number (PFN). A PA includes PFN and offset.

Page table includes a set of page table entries (PTEs). A PTE contains page frame and other information.

#image("imgs/pte.png")

To reduce page table size, use multiple levels. 32-bit address is divided into 10 + 10 + 12 bits. Each page table (master or secondary) takes up exactly one page.

*Segmentation* partitions memory into logically related data units. Each segment has an independent base-limit pair, the pairs are stored in the segment table.

Translation can be made more efficient using *translation lookaside buffer (TLB)*. The hardware checks TLB before going to the real page table. If a match is found in the TLB, the PTE is retrieved directly. If there is a miss, a page is evicted out of TLB and is replaced with the new entry.

#image("imgs/tlb.png")

== Page Replacement

Buzz words: _Page replacement, Demand paging, Temporal/spatial locality, Least recently used (LRU), Working Set, Copy on write, Shared memory, Mapped files._ 

The process that pages are moved between memory and disk (swapping) is called *demand paging*. The main memory is like a page cache of all the data allocated by processes in the system.

In the common case, the PTE is found in the TLB, the physical frame is combined with the offset into a physical address, which the MMU reads from. The process is done by the hardware.

If TLB does not have the mapping, either MMU loads PTE from the page table in memory (OS not involved), or a trap is triggered (software managed TLB).

When TLB has PTE, the uncommon case is that TLB faults again on PTE because of PTE protection bits. It is either an invalid reference (OS sends fault to process) or a page fault. If no free page frame exists, one page frame is chosen to evict (write back to disk if the victim page is dirty). The user process is suspended to map address into disk block and fetch disk block into page frame. When disk read is finished, VM mapping is added for page frame. The process is restarted if necessary. Dirty pages write to the _swap space_ on external memory.

Reduce fault rate requires exploiting the locality of programs.

Eviction picks the least useful page; only dirty pages are written back (each frame has a dirty bit), to the swap space.

A page fault may also occur on a page that is being paged out, in which case the page is "in the air".

=== Replacement Algorithms

*Optimal (Belady)* evicts the page used farthest in the future, and serves only as a benchmark (random is the lower bound).

*NRU* uses the `R` and `M` bits to sort pages into four classes (clearing `R` periodically) and evicts from the lowest class.

*FIFO* evicts the oldest page and suffers from *Belady's anomaly*: for A B C D A B E A B C D E, 9 faults with 3 frames but 10 with 4 (optimal 7, LRU 10 and 8); the anomaly is in fact unbounded.

*SCR* gives the oldest page with `R = 1` a second chance, and *clock* keeps the frames on a circular list with a hand instead of moving list entries.

*LRU* evicts the page unused for the longest time in the past, which needs a counter or stack per page and hardware support, so *NFU* counts references per clock tick and *aging* shifts the counters right before adding `R`.

=== Thrashing and Working Set

When faults rise, processes queue on the disk and throughput plunges (*thrashing*): starting new jobs only reduces the frames per process.

Fixed-space (*local*) allocation caps each process's pages, while variable-space (*global*) allocation adjusts them dynamically, with PFF as an indicator.

The working set $"WS"(t)$ is the set of pages referenced in the last $k$ references, i.e. in the interval $(t_k, t)$; Denning's rule is to not run a process unless its working set is in memory.

It is approximated with a window $tau$ of virtual time and the `R` bit, and *WSClock* combines it with the clock: claim clean pages older than $tau$, schedule writes for dirty ones, and keep looking if a write was scheduled.

=== Design and Implementation Issues

*Load control* swaps processes out when the working sets are too big.

Instructions and data may live in separate *I-space* and *D-space*.

*Shared memory* maps the same frame in several page tables, all of which must be updated on invalidation (mapping at the same virtual address keeps shared pointers valid).

*Copy on write* shares the parent's pages read-only in the child and copies on a write protection fault, which makes `fork()` cheap.

*Mapped files* (`mmap()`) use the file as backing store and write back only dirty pages; VM without a file is *anonymous VM*, backed by a zero page.

A *paging daemon* with a two-hand clock (the front hand writes, the back hand evicts) keeps free frames clean, and pages used for DMA must be *pinned* in memory.

Policy and mechanism are separated into the MMU handler, the page fault handler and an external pager.

#image("imgs/pgfault.png")

== Windows Virtual Memory

Buzz words: _Protected mode, segment selector/descriptor, PDE/PTE, virtual address descriptor (VAD), self-map entry, hard/soft fault, working set, PFN database._

=== Address Modes for x86

*Real mode* (8086) uses physical addresses directly, for DOS. *Protected mode* (80286) is the protected virtual address mode: it supports virtual memory, paging and safe multi-tasking, with both 16- and 32-bit code. The *8086 virtual mode* (80386) provides hardware virtualization, running real mode inside protected mode.

=== Protected Mode

A *segment selector* indexes a *segment descriptor*, which gives the base and limit of the segment. *Segmentation* turns a logical address into a linear address, and *paging* turns the linear address into a physical one.

=== Paging on i386

Two levels: a *PDE* points to a page table, a *PTE* points to the page frame. Both carry a PFN plus flags (`P` present, `R/W`, `U/S`, `PWT`, `PCD`, `A` accessed, `D` dirty, `PS` page size, `G` global). With 4KB pages the linear address is split into 10 + 10 + 12 bits.

=== Windows MM

The MM lives in `Ntoskrnl.exe`. On x86 each process gets a 4GB 32-bit address space, split into 2GB kernel and 2GB user; on x86-64 the space is large enough not to worry. Paging is *demand paging* with 4KB pages (2MB pages are also used).

Each virtual page is in one of three states:

- *Invalid*: not mapped to a section object, so a reference causes a page fault.
- *Committed*: code or data is mapped onto the page.
- *Reserved*: invalid, but the MM never allocates those addresses for another purpose, so they work as *guard pages* that stop the stack from growing too far.

The MM keeps a *VAD (virtual address descriptor)* per process, listing the mapped address range, the backing section/file and offset, and the permissions. VADs form a *balanced tree*, and the address space is completely defined by the list of VADs.

=== Page Faults

Five types: the page is not committed; access violates the permissions; a shared copy-on-write page is about to be modified; the stack needs to grow; the page is committed but not mapped in.

A *hard fault* must read the page from disk. A *soft fault* is satisfied from memory instead: the page is already mapped in another process, only a new zero page is needed, it was trimmed from the working set but is requested again before reuse, or it was compressed to enlarge physical memory.

=== Self-Map Entries

The self-map entries map the physical pages of the page tables and page directory into kernel virtual addresses, so the MM can address a PTE directly:

```
MiGetPdeAddress(va) = ((((ULONG)va) >> 22) << 2) + PDE_BASE
MiGetPteAddress(va) = ((((ULONG)va) >> 12) << 2) + PTE_BASE
```

=== Working Set and Physical Memory

Each process's working set has a minimum and a maximum size (default 20-50 and 45-345 pages). The working-set manager runs every second and throttles its own work to keep from overloading the system.

Physical memory is tracked by the *PFN database*, one entry per frame. Every page is either referenced by a valid PTE or on one of five lists: *free*, *standby*, *modified*, *zeroed* and *bad* (frames with hardware errors).

#figure(image("imgs/pfn.png"), caption: [PFN Database])

A page evicted from all working sets goes to the modified list if dirty (the modified page writer sends it back to disk) or to standby if clean; a process exit deallocates pages to the free list, and the zero-page thread turns free pages into zeroed ones. A fault on a standby page brings it straight back into a working set, a soft fault.

#figure(image("imgs/pagelists.png"), caption: [Transitions between page lists])

== Scheduling

Buzz words: _Short-/long-term scheduler, dispatcher, preemptive scheduling, throughput, turnaround/waiting/response time, starvation, priority inversion, priority inheritance, MLFQ._

=== Overview

Multiprogramming overlaps I/O and CPU to raise CPU utilization and job throughput. The mechanisms (context switch, process queues, process states) are known; *scheduling* is the policy: which process or thread runs, and for how long. The schedulable entity is called a *job*.

- The *long-term (job) scheduler* selects processes spooled on mass storage and loads them into memory (batch systems).
- The *short-term (CPU) scheduler* selects among the ready processes and allocates the CPU to one of them.
- The *dispatcher* gives the CPU to that process: switch context, switch to user mode, jump to the right place in the program. Dispatch latency (stopping one process and starting another) is pure overhead and must be fast.

Scheduling happens when a new process starts, when the running one exits or blocks, on an I/O interrupt that makes processes ready, and on a clock interrupt (e.g. every 10 ms).

*Non-preemptive*: the running process keeps the CPU until it exits or blocks (only transitions 1 and 4). *Preemptive*: it can be interrupted and forced to release the CPU.

=== Objectives and Criteria

Objectives: performance, fairness, priority, encouraging good behavior, supporting heavy loads, adapting to different environments (interactive, real-time, multimedia).

Criteria: *efficiency* (keep resources busy), *throughput* (processes completed per unit time), *turnaround time* (submission to completion), *waiting time* (sum of the time spent in the ready queue), *response time* (submission to the first response), predictability with low variance, and meeting deadlines.

Batch systems maximize throughput, minimize turnaround and maximize CPU utilization; interactive systems minimize response time; real-time systems need predictability and deadlines. All of them care about fairness, policy enforcement and resource balance.

Program behavior matters: I/O bound or CPU bound, batch or interactive, urgency, priority, page fault rate, preemption frequency, the execution time already received, and the time still needed.

=== Batch Scheduling

*FCFS (first come first serve, FIFO)*: non-preemptive; a new process enters the tail of the queue and the scheduler takes the head. For P1(24), P2(3), P3(4) all arriving at 0, the waiting times are 0, 24 and 27, so AWT is 17. It is not optimal: short jobs wait behind long ones (a basket stuck behind a full shopping cart), which the "express lane" idea fixes.

*SJF (shortest job first)*: run the shortest job first. The lengths must be known in advance. It is optimal for the AWT if all jobs are available simultaneously. The same jobs run as P4(3), P1(6), P3(7), P2(8), with waiting times 0, 3, 9, 16 and AWT 7 (FCFS: 10.25) for the same total time of 24.

SJF is not optimal when jobs arrive later: P1(10) arrives at 0 and P2(2) at 2. SJF runs P1 first, AWT 4; leaving the CPU idle for 2 units to catch P2 gives AWT 2, but wastes 2 units of CPU.

*Preemptive SJF* is *shortest remaining time first*: P1 runs for 2, P2 for 2, then P1 for the remaining 8, so the waiting times are 2 and 0 and AWT is 1, with no CPU wasted.

A problem is *starvation*: a 1-hour job arriving at 0 never runs if a 2-minute job keeps arriving every minute.

=== Interactive Scheduling

Interactive schedulers are usually preemptive: time is sliced into a *quantum* and a scheduling decision is also made at the start of each quantum. Response time dominates, though AWT still matters.

*Round robin (RR)*: one of the oldest, simplest and most used algorithms; processes take turns from the ready queue, differing from FIFO exactly by preemption. With quantum 1, P1(3), P2(4) and P3(3) give waiting times 4, 6, 6 and AWT 5.33. Problems: it ignores priority and pays context-switch overhead.

The quantum is a tradeoff: too large gives FIFO behavior and poor response time, too small gives too many context switches and wasted CPU. Heuristic: 70-80% of jobs should block within their quantum, with a typical quantum of 10 to 100 ms. A 1 ms context switch is about 1% overhead with a 100 ms quantum but about 9% with a 10 ms quantum.

*Priority scheduling*: each job has a priority, FCFS/RR applies within a level, and the highest priority job runs (higher priorities are more mission-critical, e.g. a video player over sending mail). Priorities may be static or dynamic, based on the cost to the user, the importance of the user, aging, or the percentage of CPU used recently. With priorities 4, 1, 3, 2 the order is P2, P4, P3, P1, giving waiting times 0, 8, 11, 18 and AWT 9.25, worse than SJF. Problems: it may not give the best AWT, and it may starve a process forever; *aging* fixes the latter.

=== Priority Inversion

A low-priority job L holds a lock that a high-priority job H needs; medium-priority jobs M preempt L, so H waits for M as well, and the inversion is unbounded unless all resources are shared under a suitable protocol.

*Priority inheritance*: a job holding a resource inherits the priority of any higher-priority job waiting for it, so it runs at high priority and releases the lock quickly (Sha, Rajkumar, Lehoczky, IEEE Transactions on Computers 39:9, 1990; implemented in VxWorks).

This rescued the *Mars Pathfinder* (1997). The software design assumed a timing constraint, $T_1 < T_2$; when it was violated the watchdog fired and the probe rebooted. The low-priority weather thread W locked the pipe to read data; the high-priority "Distribute Data" thread blocked while writing; an interrupt made medium-priority tasks runnable and they preempted W, so W held the lock far too long. The probe rebooted several times (July 5, 10, 11 and 14); enabling priority inheritance in VxWorks fixed it.

=== MLFQ

Algorithms can be combined: several queues, a different algorithm per queue, and processes moved between queues. *Multiple-level feedback queues (MLFQ)* use queues for different job types (interactive, CPU-bound, batch, system) with different priorities; jobs in the same queue are scheduled RR and move between queues according to execution history (feedback).

A job starts in the highest-priority queue. If its time slice expires, its priority drops one level; if it blocks before the slice expires (e.g. on I/O), its priority rises one level, up to the top. So CPU-bound jobs drop like a rock while I/O-bound jobs stay high.

The canonical Unix scheduler is MLFQ: 3-4 classes spanning about 170 priority levels (timesharing: the first 60; system: the next 40; real-time: the next 60; interrupt: the last 10 in Solaris). It schedules by priority across queues and RR within a queue, and priorities change dynamically: they rise if a process blocks before the end of its quantum and fall if it uses the whole quantum. The idea is to reward interactive processes (shell, editor: short CPU bursts that often do not finish the quantum) over CPU hogs so that response time is minimized; delaying CPU-bound jobs is acceptable.

#align(center, table(columns: (auto, auto, auto),
  [*Algorithm*], [*Preemptive*], [*Tradeoff*],
  [FCFS], [no], [simple; large AWT behind long jobs],
  [SJF / SRTF], [SRTF only], [optimal AWT if lengths known; starvation],
  [Round robin], [yes], [response time vs. quantum overhead],
  [Priority], [either], [priority; starvation, fixed by aging],
  [MLFQ], [yes], [feedback combining the above]))

== Multiprocessor Scheduling

Buzz words: _Loosely/tightly coupled multiprocessor, static/dynamic assignment, master/slave, peer, load sharing, gang scheduling, dedicated processor assignment._

=== Classifications

A *loosely coupled* multiprocessor gives each processor its own memory and I/O channels, like a cluster. A *functionally specialized* system has dedicated processors (e.g. an I/O processor) controlled by a master. A *tightly coupled* multiprocessor shares main memory and is controlled by one OS; this is the model considered here.

=== Assigning Processes to Processors

The simplest policy treats the processors as a pooled resource and assigns processes on demand. The assignment may be *static* (a process is bound to a processor, with a dedicated short-term queue) or *dynamic* (threads move between the per-processor queues, as in Linux).

Static assignment has less overhead and permits group or *gang* scheduling, but one processor may idle while another has a backlog; a common queue fixes this. Dynamic assignment balances load but pays for migration (cache pollution, TLB shootdowns).

Two ways to organize the kernel itself:

#table(columns: (auto, auto),
  [*Master/slave*], [*Peer*],
  [kernel functions pinned to one processor; the master schedules and slaves send it requests], [kernel executes on any processor; each processor self-schedules from the pool],
  [simple, but the master is a single point of failure and a bottleneck], [no bottleneck, but the OS must prevent two processors from taking the same process and synchronize competing claims])

Usually processes are not dedicated to processors: one global queue, or several queues by priority, feeds the common pool, so the system is a *multiserver queuing architecture*.

=== Thread Scheduling

Threads execute separately from the rest of the process, so an application becomes a set of cooperating threads in one address space; on a multiprocessor this exposes true parallelism and can give dramatic speedups. Four general approaches exist:

#table(columns: (auto, auto, auto),
  [*Approach*], [*Mechanism*], [*Tradeoff*],
  [Load sharing], [global ready queue; an idle processor takes a thread], [queue contention, poor cache affinity, related threads may not run together],
  [Gang scheduling], [a set of related threads runs on a set of processors simultaneously], [less synchronization blocking and switching; needs coordination],
  [Dedicated], [each thread of an application is bound to a processor], [no time-multiplexing, but no switching cost],
  [Dynamic], [the application changes its thread count; the OS adjusts], [good utilization, depends on application cooperation])

*Load sharing* is the simplest: no centralized scheduler is needed, but the global queue needs mutual exclusion and becomes a bottleneck when many processors look for work. A preempted thread is also unlikely to resume on the same processor, which hurts the cache, and all threads of one program are unlikely to run at once, so synchronization may block them.

*Gang scheduling* addresses the last problem: a single decision schedules a set of related threads on a set of processors at the same time. *Dedicated processor assignment* goes further and gives each thread its own processor for the application's lifetime; some processors may sit idle, but in a highly parallel system effectiveness matters more than utilization, and avoiding process switching speeds up the program. *Dynamic scheduling* lets the application change the number of threads so that the OS can adjust the load.

=== Case Study: openEuler and Multicore

openEuler keeps CFS (the Completely Fair Scheduler inherited from Linux, 2007) as its standard time-sharing policy. Each task accumulates a weighted *virtual runtime* (`vruntime`); the scheduler picks the task with the smallest `vruntime` from a red-black tree, so CPU time is shared in proportion to weight and ordinary processes get fairness.

Multicore scheduling faces cache coherence, cache affinity, inter-core data sharing and load balance. A single global queue causes lock contention and cache misses, so openEuler uses per-CPU queues (multi-queue scheduling) and *migration threads* named `migration/CPUID`. Each migration thread has a stop-machine work queue: to move a process from CPU1 to CPU0, CPU0 enqueues a work function on CPU1's queue and wakes its migration thread, which cannot be preempted and performs the move immediately, balancing the load.

== Real-Time Scheduling

Buzz words: _Hard/soft real-time task, periodic/aperiodic task, deadline scheduling, laxity, rate monotonic scheduling (RMS), earliest deadline first (EDF), least laxity first (LLF)._

=== Real-Time Tasks

*Real-time computing* means that correctness depends not only on the logical result but also on the time at which it is produced. Tasks control or react to events in the outside world and must keep up with them.

A *hard real-time task* must meet its deadline; otherwise it causes unacceptable damage or a fatal error. A *soft real-time task* has a deadline that is desirable but not mandatory: it still makes sense to run the task after the deadline has passed.

*Periodic* tasks require "once per period $T$" or "exactly $T$ units apart"; *aperiodic* tasks have constraints on their deadline or start time but no period. Real-time systems control laboratory experiments, industrial processes, air traffic, telecommunications, military command and control, and robots.

=== Real-Time OS

A real-time OS needs fast process/thread switching, a small size, quick response to external interrupts, and multitasking with IPC tools such as semaphores, signals and events. It also provides special alarms and timeouts, sequential files that accumulate data quickly, preemptive priority scheduling, minimal intervals with interrupts disabled, and a way to delay a task for a fixed amount of time.

Pure round-robin preemptive scheduling and priority-driven *non-preemptive* scheduling are both unacceptable. The usable design combines priorities with clock-based interrupts and *immediate preemption*: a higher-priority task preempts the running one as soon as it becomes ready.

=== Classes of Algorithms

#table(columns: (auto, auto),
  [*Class*], [*How it works*],
  [Static table-driven], [offline feasibility analysis produces a dispatch table; a task's start time is looked up at run time],
  [Static priority-driven preemptive], [offline analysis only; a fixed-priority preemptive scheduler dispatches at run time],
  [Dynamic planning-based], [feasibility is checked at run time; a task is admitted only if its deadline can still be met],
  [Dynamic best effort], [no admission control; the system tries to meet deadlines and aborts tasks that miss them])

=== Deadline Scheduling and Laxity

Real-time applications care less about sheer speed than about completing or starting a task at the most valuable time, neither too early nor too late, despite dynamic resource demands, overloads and faults. "Priority" is a crude tool for this.

Deadline scheduling uses the ready time, starting deadline, completion deadline, processing time, resource requirements, priority and subtask scheduler, for both periodic and aperiodic tasks.

The *laxity* of a task is $L_i = d_i - (t + r_i)$, where $d_i$ is its deadline, $t$ the current time and $r_i$ the remaining computation time. It is how much later than now the task can start and still finish by $d_i$; $L_i = 0$ means it must run now. *Least laxity first (LLF)* runs the task with the smallest laxity.

=== Rate Monotonic Scheduling

Assumptions: all tasks are periodic (no aperiodic or sporadic ones), a job's deadline is the end of its period, there are no resource constraints, and tasks are preemptable.

*RMS* assigns fixed priorities by period: the shortest period gets the highest priority, and at any time the highest-priority ready task runs. It is an optimal preemptive algorithm among *fixed-priority* algorithms (all jobs of a task share one priority).

The offline schedulability test is the utilization bound

$ U = sum_(i=1)^n c_i / p_i <= n (root(n, 2) - 1) $

where $c_i$ is the computation time and $p_i$ the period. The bound $n (root(n, 2) - 1)$ falls from $0.828$ for $n = 2$ to $ln 2 approx 0.69$ as $n -> infinity$. It is sufficient but not necessary.

For $T_1 = (2, 4)$ and $T_2 = (1, 8)$, $U = 2/4 + 1/8 = 0.625 <= 0.828$, so the set is schedulable. For $T_1 = (2, 4)$ and $T_2 = (4, 8)$, $U = 1.0 > 0.828$, yet RMS still meets every deadline; the example shows why an exact analysis (response-time analysis) is needed in addition to the bound.

=== Earliest Deadline First

*EDF* assigns priorities dynamically: the task with the smallest deadline (or, for LLF, the smallest laxity) gets the highest priority, and the highest-priority ready task runs. EDF and LLF are optimal preemptive algorithms among *dynamic-priority* algorithms, since different jobs of one task may get different priorities.

The offline test is $U = sum_i c_i / p_i <= 1$, which is both necessary and sufficient. For $T_1 = (1, 3, 3)$ and $T_2 = (4, 6, 6)$, $U = 1/3 + 4/6 = 1$, so the set is schedulable. Unlike the RMS bound, this test is exact: EDF can schedule a task set if and only if it passes.

#table(columns: (auto, auto, auto),
  [], [*RMS*], [*EDF / LLF*],
  [Priority], [fixed, by period], [dynamic, by deadline/laxity],
  [Schedulability], [$U <= n (root(n, 2) - 1)$ sufficient], [$U <= 1$ necessary and sufficient],
  [Optimality], [optimal fixed-priority], [optimal dynamic-priority],
  [Practice], [analyzable, widely used], [higher schedulability, harder to implement])

=== Aperiodic Scheduling

Aperiodic tasks have deadlines but no period, so the schedule is built from the ready times and deadlines rather than from periods. The lecture works through a non-preemptive schedule of five aperiodic tasks and shows how the ordering must be chosen so that every completion deadline is met.

== Synchronization

Buzz words: _Synchronization, race condition, data race, mutual exclusion, critical section, atomic operation, lock, spinlock, semaphore, monitor, condition variable, deadlock, starvation, message passing, barrier, IPC, signal, memory barrier, interlock._

=== Why Synchronization?

Threads of one process share an address space. Global and static objects and objects allocated on the heap are shared; each thread's stack, registers and program counter are private. When two threads access the same shared data concurrently and at least one writes, the result depends on the exact interleaving of their instructions; this is a *race condition*, and the special case of conflicting accesses to one memory location is a *data race*.

For example, `x++` and `x--` on a global `x = 0` each consist of a load, a modification and a store. If both threads load before either stores, the final value can be `-1` or `1` instead of `0`. Likewise, two threads withdrawing RMB 1000 from a shared account can both read the old balance and both write back the same new balance, losing one withdrawal. The race occurs even on a uniprocessor, because a context switch can happen between the load and the store; multiple processors only make it more likely.

#figure(image("imgs/sync-race.png"), caption: [Two withdrawals interleaved: both read the old balance before either writes back])

The shared objects may be buffers, queues, lists or hash tables, and the compound operations on them must be made *atomic* — executed as a whole, with no observable intermediate state. Synchronization is the set of mechanisms that provide this atomicity and coordinate the order in which threads access shared resources. It plays the role of traffic signals: threads make progress independently, but must obey rules at intersections.

=== Critical Sections

A *critical section* (critical region) is a piece of code that accesses a shared resource and must not be executed by more than one thread at a time. A thread enters the section, accesses the shared data, and leaves; other threads wait at the entry. The programmer marks the boundaries, and the entry/exit protocol enforces mutual exclusion.

#figure(image("imgs/sync-critical.png"), caption: [Mutual exclusion with critical regions: B waits while A is inside])

A correct critical-section solution has four requirements:

- *Mutual exclusion* (safety): if one thread is in the critical section, no other thread is.
- *Progress* (liveness): a thread outside the critical section cannot prevent another thread from entering; only threads inside or trying to enter take part in the decision.
- *Bounded waiting* (liveness): a thread waiting to enter eventually enters, so no thread starves.
- *Performance*: entering and leaving costs little compared with the work inside.

The model assumes that only word-sized loads and stores are atomic, that a context switch can occur anywhere, and that threads may run at arbitrary speeds; in particular, no assumption is made about the number of CPUs.

The simplest two-thread solution is *alternation*: a shared `turn` says whose turn it is, and a thread spins while `turn` is not its own. It gives mutual exclusion, but fails progress — a thread that stops outside the critical section leaves `turn` pointing at itself and blocks the other forever.

*Peterson's algorithm* fixes the progress problem by adding a `ready` flag per thread:

```
// thread i, with j = 1 - i
ready[i] = true;
turn = j;
while (turn == j && ready[j]) ;
// critical section
ready[i] = false;
```

If both threads try to enter, both set their flags, and the last write to `turn` loses: that thread sees `turn == j` and spins, while the other enters. If the other thread is outside and not interested, its flag is false, so the interested thread enters. Hence mutual exclusion holds and, because the loser enters as soon as the winner leaves, waiting is bounded. Peterson's algorithm assumes atomic loads/stores and sequential consistency; a compiler or CPU that reorders the flag and `turn` writes can break it unless fences are used.

The mechanisms for building critical sections are atomic read/write instructions, locks, semaphores, monitors and message passing; the rest of this section develops atomic instructions, locks, semaphores and monitors.

=== Locks

A *lock* is an object with `acquire()` and `release()` operations. A thread holds the lock between the pair; `acquire()` does not return until the previous holder releases. A lock whose waiters busy-wait is a *spinlock*; a lock whose waiters block is a *mutex*.

The naive implementation is itself a critical section:

```
while (lock->held) ;   // check
lock->held = true;     // then set
```

Two threads can both observe `held == false` and both acquire the lock. The check and the set must be a single atomic instruction. *Test-and-set* returns the old value and sets the flag:

```
bool test_and_set(bool *flag) {
  bool old = *flag;
  *flag = true;
  return old;
}

void acquire(lock) { while (test_and_set(&lock->held)) ; }
void release(lock) { lock->held = false; }
```

`swap`/`xchg` provides the same primitive. This works on multiprocessors, but a spinner burns CPU while the holder cannot run; on a uniprocessor it is especially wasteful. A waiter can call `thread_yield()` instead of spinning, but the general fix is to sleep and be woken when the lock is released.

Another way is to *disable interrupts* around the critical section: with interrupts off, no timer or I/O interrupt can cause a context switch. It works on a uniprocessor only, since it does not stop another processor, and it hides or delays important events, so it is used only for short kernel primitives and never around a long critical section.

The usual compromise is a blocking lock with a queue. `acquire()` disables interrupts just long enough to check the lock; if it is held, the thread is put on the lock's queue and blocked with interrupts enabled. `release()` disables interrupts, clears the flag and, if the queue is non-empty, removes and unblocks one waiter; then it re-enables interrupts. Waiting now costs a context switch rather than a full time slice.

=== Semaphores

A *semaphore* is an integer with a wait queue and two atomic operations. `P()` (wait, down) waits until the value is positive and then decrements it; `V()` (signal, up) increments it and wakes one waiter. The value is never negative, and `V()` has *history*: if nobody is waiting, the increment is remembered for the next caller.

A *binary semaphore* (mutex) has values 0 and 1 and provides mutual exclusion. A *counting semaphore* has values 0 to N and represents N identical resources. Mutual exclusion is then:

```
sem mutex = 1;
P(&mutex);
// critical section
V(&mutex);
```

Semaphores also express ordering, as in the bounded-buffer producer/consumer:

```
sem empty = N, full = 0, mutex = 1;

producer: P(&empty); P(&mutex); put(item); V(&mutex); V(&full);
consumer: P(&full);  P(&mutex); item = get(); V(&mutex); V(&empty);
```

The resource semaphore must be taken before the mutex. Otherwise a producer holding `mutex` can block on `full` while the consumer cannot enter to drain the buffer, and the two deadlock.

Two semaphores can also deadlock directly. With `S = Q = 1`, if one thread does `P(S); P(Q)` while another does `P(Q); P(S)`, each holds one and waits for the other forever. Because semaphores are untyped global variables, nothing prevents `V()` before the critical section, a missing `V()`, or a second `P()`; all are programmer errors.

The readers-writers problem uses a counting variable and two semaphores:

```
int readcount = 0;
sem mutex = 1, w_or_r = 1;

reader:
  P(&mutex); readcount++;
  if (readcount == 1) P(&w_or_r);   // first reader locks out writers
  V(&mutex);
  read;
  P(&mutex); readcount--;
  if (readcount == 0) V(&w_or_r);   // last reader lets writers in
  V(&mutex);

writer:
  P(&w_or_r); write; V(&w_or_r);
```

`w_or_r` excludes writers from readers and writers from one another; `mutex` protects `readcount`. If readers keep arriving while a writer waits, the writer starves; a turnstile that makes new readers wait behind a pending writer fixes this.

=== Monitors and Condition Variables

A *monitor* is a programming-language construct that bundles shared data with the procedures that operate on it. The compiler inserts lock/unlock around every procedure, so only one thread executes inside the monitor at a time and other callers wait in an entry queue. The synchronization is part of the data abstraction and cannot be forgotten by a caller.

#figure(image("imgs/sync-monitor.png"), caption: [Monitor queues: entry queue, condition queues, and the single thread executing inside])

A monitor alone cannot express "wait until the buffer has space". A *condition variable* provides that: `wait(c)` atomically releases the monitor lock, puts the thread on `c`'s queue and sleeps; on wakeup it reacquires the lock. `signal(c)` wakes one waiter and `broadcast(c)` wakes all. Condition variables have no history — a signal with no waiter is lost — and they are not booleans; the thread must recheck the real predicate.

```
monitor BoundedBuffer {
  Resource buf[N];
  int count = 0;
  Condition not_full, not_empty;

  void put(Resource r) {
    while (count == N) wait(not_full);
    buf[count++] = r;
    signal(not_empty);
  }

  Resource get() {
    while (count == 0) wait(not_empty);
    Resource r = buf[--count];
    signal(not_full);
    return r;
  }
}
```

Monitor implementations differ in what `signal()` does:

#table(columns: (auto, auto, auto),
  [], [*Hoare*], [*Mesa*],
  [Signal], [switches immediately to the waiter], [puts the waiter on the ready queue; signaler continues],
  [On return from `wait`], [the condition is guaranteed true], [it is only a hint; the condition may have changed],
  [Typical wait], [`if (pred) wait(c)`], [`while (pred) wait(c)`],
  [Tradeoff], [easier to reason about], [fewer context switches, easier to broadcast])

Java uses Mesa semantics, so `while` is mandatory there. Hoare monitors leave less to chance but force an extra context switch on every signal.

#table(columns: (auto, auto, auto, auto),
  [*Mechanism*], [*Atomicity from*], [*Waiting*], [*Main pitfall*],
  [Spinlock], [hardware test-and-set/swap], [busy-wait], [wastes CPU; long critical sections],
  [Disable interrupts], [the CPU], [none], [uniprocessor only; hides I/O],
  [Blocking lock], [atomic instruction + queue], [block], [context-switch cost],
  [Semaphore], [atomic `P`/`V`], [block], [deadlock; misuse; no ownership],
  [Monitor], [compiler/runtime], [block], [signal semantics; lost wakeup],
  [Message passing], [atomic send/receive], [block or buffer], [lost messages; ordering],
  [Barrier], [counter and lock], [block until all arrive], [a missing process stalls all])

=== Messages and Barriers

*Message passing* is a synchronization and communication model based on the atomic transfer of data across a channel. The primitives are `send(destination, &message)` and `receive(source, &message)`. Unlike locks and semaphores, it needs no shared memory: the receiver blocks until a message arrives, and the sender may block until the receiver is ready (a rendezvous) or until there is room in the channel.

The model raises issues beyond mutual exclusion: messages and acknowledgements can be lost, so a reliable protocol needs sequence numbers and retransmission; messages can arrive out of order; naming can be direct (process id) or indirect (mailbox); and the receiver may need authentication. Blocking/non-blocking and buffered/unbuffered sends give different semantics.

The producer-consumer problem can be solved with messages alone, using the messages themselves as the buffer. The consumer first sends N empty messages to the producer; the producer waits for an empty message, fills it with an item and sends it back; the consumer receives a full message, consumes the item and returns the empty message.

```
#define N 100

void producer(void) {
  message m;
  while (TRUE) {
    receive(consumer, &m);              /* wait for an empty message */
    build_message(&m, produce_item());
    send(consumer, &m);                 /* hand a full message to consumer */
  }
}

void consumer(void) {
  message m;
  for (int i = 0; i < N; i++) send(producer, &m);  /* N empty messages */
  while (TRUE) {
    receive(producer, &m);              /* get a full message */
    consume_item(extract_item(&m));
    send(producer, &m);                 /* return the empty message */
  }
}
```

A *barrier* is a synchronization point at which every process must arrive before any can proceed. Processes approach the barrier; all but the last block; when the last one arrives, all are released. Barriers are natural for iterative parallel algorithms: in a parallel matrix multiplication, each phase of `multiply` and `add` must finish before the next phase reads the updated blocks, so a barrier separates the phases. The lecture's recursive example partitions A, B and C into quadrants, forks eight sub-multiplications (four writing C, four writing a temporary T), joins, then forks the four additions of T into C and joins again; each join acts as a barrier.

#figure(image("imgs/barrier.png"), caption: [Use of a barrier: all processes wait until the last one arrives])

A barrier is implemented with a shared counter, a mutex and a condition variable (or with a sense-reversing flag). Each arriving thread increments the counter; if it is not the last, it waits; the last thread resets the counter and wakes all waiters. `pthread_barrier_wait` is the POSIX interface.

=== Concurrency Mechanisms in Unix and Linux

UNIX provides a variety of interprocess communication (IPC) and synchronization mechanisms:

- *Pipes*: a circular buffer implementing the producer-consumer model as a FIFO, written by one process and read by another. A pipe is either named (`mkfifo my_pipe`, removed with `rm my_pipe`) or unnamed (created by `pipe()` and inherited across `fork`).
- *Messages*: a message is a block of bytes with an accompanying type. The `msgsnd` and `msgrcv` system calls send and receive messages; each process has a message queue that works like a mailbox, so messages can be selected by type.
- *Shared memory*: a common block of virtual memory mapped into several processes, with read-only or read-write permission decided per process. The shared-memory facility itself provides no mutual exclusion; the processes must impose it with locks or semaphores.
- *Semaphores*: System V Release 4 generalizes the `semWait` and `semSignal` primitives; a queue of processes blocked on the semaphore is associated with it.
- *Signals*: a software mechanism that informs a process of an asynchronous event, similar to a hardware interrupt but without priorities. A signal is delivered by updating a field in the process table; the process handles it with a handler or a default action (ignore, terminate, stop, continue). Examples are `SIGINT` (Ctrl-C), `SIGKILL`, `SIGSEGV`, `SIGALRM` and `SIGCHLD`.

The Linux kernel provides all of the above plus its own mechanisms:

- *Atomic operations*: integer and bitmap operations that execute without interruption or interference, such as `atomic_t` with `atomic_inc`, `atomic_dec_and_test`, and `set_bit`/`test_and_set_bit`. They are the building blocks of locks and reference counts.
- *Spinlocks*: a lock is an integer; 0 means free. A thread sets it to 1 and enters; another thread keeps checking until it becomes 0. The API is `spin_lock`/`spin_unlock`, with `_irqsave` variants that also disable local interrupts. A spinlock holder must not sleep, and the lock is not recursive.
- *Semaphores*: binary, counting and reader-writer semaphores. `struct semaphore` uses `down()`/`up()` (and `down_interruptible()`); `struct rw_semaphore` uses `down_read`/`up_read` and `down_write`/`up_write`, admitting many readers or one writer.
- *Memory barriers*: enforce the order in which loads and stores reach memory and prevent the compiler or CPU from reordering accesses across the barrier. `barrier()` is a compiler barrier; `mb()`, `rmb()` and `wmb()` are full, read and write barriers, with `smp_` variants for multiprocessors.

=== Classic Synchronization Problems

==== Bounded Buffer

A bounded buffer is a set of N slots shared by producer and consumer threads. The producer inserts items and the consumer removes them; the two run at different rates, and the buffer decouples them so that neither waits for an explicit handoff.

The safety condition is that the number of items in the buffer stays between 0 and N. If `n_p` items have been produced and `n_c` consumed, then $0 <= n_p - n_c <= N$; the counting semaphores are `empty = N - (n_p - n_c)` and `full = n_p - n_c`, and a binary `mutex` protects the buffer list.

The producer does `P(empty)`, `P(mutex)`, insert, `V(mutex)`, `V(full)`; the consumer does `P(full)`, `P(mutex)`, remove, `V(mutex)`, `V(empty)`. The `P(empty)`/`P(full)` pair is the *interlock* that carries the count; the mutex only protects the list. The order matters: the resource semaphore must be taken before the mutex. If a producer took the mutex first and then blocked on `empty`, the consumer could not enter the critical section to remove an item, and both would deadlock.

The monitor version keeps `count` and two condition variables, `not_full` and `not_empty`: `put` waits while `count == N`, `get` waits while `count == 0`, and each signals the other after changing `count`. With Hoare semantics an `if` suffices; under Mesa semantics the wait must be in a `while` loop because the condition may change before the thread runs again. (The bounded-buffer code with semaphores and with a monitor appeared in the previous section.)

==== Dining Philosophers

Five philosophers sit around a table with five forks, one between each pair. A philosopher alternates thinking and eating; eating needs both adjacent forks, and a philosopher picks up one fork at a time. The question is how to prevent deadlock and starvation.

#figure(image("imgs/philosophers.png"), caption: [Five philosophers, five forks])

The naive solution — everyone picks up the left fork and then the right — deadlocks: all five can hold their left fork and wait forever for the right one, forming a cycle. This is the "nonsolution" in which each philosopher holds one fork.

Standard fixes:

- allow at most four philosophers at the table, so at least one can always get both forks;
- pick up both forks atomically under a global mutex (correct, but serializes eating);
- make the order asymmetric: odd-numbered philosophers take the left fork first, even-numbered take the right fork first, which breaks the circular wait;
- use a monitor that grants both forks only when both neighbors are not eating.

Tanenbaum's monitor solution keeps `state[i]` in `{THINKING, HUNGRY, EATING}` and one semaphore `s[i]` per philosopher. `take_forks(i)` marks `i` hungry and calls `test(i)`; `test(i)` lets `i` eat (and performs `up(&s[i])`) only if neither neighbor is eating. `put_forks(i)` marks `i` thinking and tests both neighbors. The philosopher then blocks on `down(&s[i])` only if the forks were not granted.

```
#define N 5
#define LEFT  (i + N - 1) % N
#define RIGHT (i + 1) % N
#define THINKING 0
#define HUNGRY   1
#define EATING   2

int state[N];
semaphore mutex = 1;   /* protects state[] */
semaphore s[N];        /* one per philosopher, initially 0 */

void philosopher(int i) {
  while (TRUE) {
    think();
    take_forks(i);
    eat();
    put_forks(i);
  }
}

void take_forks(int i) {
  down(&mutex);
  state[i] = HUNGRY;
  test(i);
  up(&mutex);
  down(&s[i]);         /* block if test() did not grant the forks */
}

void put_forks(int i) {
  down(&mutex);
  state[i] = THINKING;
  test(LEFT);
  test(RIGHT);
  up(&mutex);
}

void test(int i) {
  if (state[i] == HUNGRY && state[LEFT] != EATING && state[RIGHT] != EATING) {
    state[i] = EATING;
    up(&s[i]);
  }
}
```

A philosopher blocks only while a neighbor is eating, and that neighbor will eventually finish, so the solution is deadlock-free. It is not strictly starvation-free under an adversarial scheduler, but it is fair in practice.

==== Sleeping Barber

A barbershop has one barber, one barber chair and N waiting chairs. A customer enters; if a waiting chair is free he sits, otherwise he leaves. The barber sleeps when nobody is waiting, and a customer must wake him.

Three semaphores and one counter are enough: `customers` counts waiting customers (the barber waits on it), `barbers` counts available barbers (the customer waits on it), and `mutex` protects `waiting`. `waiting` counts customers waiting, not the one being cut.

```
#define CHAIRS 5
semaphore customers = 0, barbers = 0, mutex = 1;
int waiting = 0;

void barber(void) {
  while (TRUE) {
    down(&customers);      /* sleep if there is no customer */
    down(&mutex);
    waiting--;             /* take one waiting customer */
    up(&barbers);          /* tell the customer the barber is ready */
    up(&mutex);
    cut_hair();            /* outside the critical section */
  }
}

void customer(void) {
  down(&mutex);
  if (waiting < CHAIRS) {  /* a chair is free */
    waiting++;
    up(&customers);        /* wake the barber */
    up(&mutex);
    down(&barbers);        /* wait until the barber is ready */
    get_haircut();
  } else {
    up(&mutex);            /* shop full: leave */
  }
}
```

Operations on `waiting` are protected by `mutex`; `customers` carries the number of waiting customers and serves as the barber's sleep queue; `barbers` synchronizes the customer with the barber after a chair has been secured. Signalling a semaphore inside the critical section is safe because `up` does not block, and the haircut itself is done outside the lock.

The three classic problems are templates: the bounded buffer combines resource counting with mutual exclusion, the dining philosophers illustrate deadlock avoidance, and the sleeping barber models a server with a limited waiting room.

== Deadlocks

Buzz words: _Deadlock, starvation, resource allocation graph (RAG), wait-for graph (WFG), ostrich algorithm, deadlock prevention, deadlock avoidance, safe state, Banker's algorithm, deadlock detection, deadlock recovery, livelock, atomicity violation, order violation._

A set of processes is *deadlocked* when each process in the set is waiting for an event that only another process in the set can cause. Deadlock arises when processes compete for limited resources or when they are incorrectly synchronized. The canonical case is two threads that each acquire one of two locks and then request the other:

```
Process P: acquire(A); acquire(B); ... release(B); release(A);
Process Q: acquire(B); acquire(A); ... release(A); release(B);
```

If P takes A and Q takes B before either takes its second lock, each waits forever for a lock the other holds. The same pattern appears with semaphores: `P(S); P(Q)` in one thread against `P(Q); P(S)` in another.

Deadlock is not *starvation* (indefinite postponement). A starved process could logically proceed — the system simply keeps giving the CPU or the resource to others, as when a writer waits behind a continuous stream of readers. A deadlocked process cannot proceed at all until another member of the cycle acts. Deadlock implies starvation, but starvation does not imply deadlock.

=== Resources

A *resource* is anything a process needs: CPU time, memory, disk space, I/O devices, files, locks, database records. Resources differ along several axes, and the differences decide which deadlock techniques apply.

#table(columns: (auto, auto, auto),
  [*Axis*], [*Kinds*], [*Examples*],
  [Reuse], [serially reusable: acquire, use, release], [CPU, memory, disk, I/O devices, files],
  [], [consumable: create, acquire, use up], [messages, buffers of information, interrupts],
  [Preemption], [preemptible / non-preemptible], [CPU / tape drive, printer],
  [Sharing], [shared / dedicated], [read-only file / printer],
  [Nature], [hardware / software], [disk / database record])

A consumable resource ceases to exist after use, so it is never released; a serially reusable one returns to the pool. Non-preemptible resources are the ones that make deadlock painful, because the OS cannot simply take them back.

=== Necessary Conditions

Four conditions must hold simultaneously for a resource deadlock; together they are necessary and sufficient.

+ *Mutual exclusion*: a resource is held exclusively by one process.
+ *Hold and wait*: a process holds at least one resource while waiting for another.
+ *No preemption*: a resource is released only voluntarily by its holder, after it has finished with it.
+ *Circular wait*: a cycle of processes exists in which each holds a resource requested by the next.

Breaking any one condition rules out deadlock, which is the idea behind prevention.

Deadlock can be represented by a *resource allocation graph (RAG)*. Vertices are processes $P$ (circles) and resources $R$ (rectangles, with one dot per unit); an edge $P_i -> R_j$ is a request, and $R_j -> P_i$ means $R_j$ is allocated to $P_i$.

#figure(image("imgs/rag.png"), caption: [Resource allocation graphs: (a) R is allocated to A, (b) B requests S, (c) the cycle D -> U -> C -> T -> D])

If the RAG has no cycle, deadlock cannot exist. A cycle is necessary but not sufficient when a resource type has several units: the cycle may be broken by a unit held elsewhere and released later. When every resource has a single unit, a cycle is necessary and sufficient, and the graph collapses to a *wait-for graph (WFG)* whose vertices are only processes: $P_i -> P_j$ means $P_i$ waits for a resource held by $P_j$. A cycle in the WFG is exactly a deadlock.

=== The Ostrich Algorithm

The cheapest strategy is to ignore deadlock: pretend the problem does not exist and reboot if the system hangs. The rationale is economic. Prevention, avoidance and detection all add overhead to every resource request, while deadlock is rare in a general-purpose system. If the common path matters more than the rare failure, the overhead is not worth paying. UNIX and Windows largely take this attitude and leave the obvious lock-order inversions to programmers.

=== Deadlock Prevention

*Prevention* makes deadlock impossible by ensuring that at least one necessary condition can never hold. Each condition suggests one attack.

- *Mutual exclusion*: make resources sharable. A printer can be *spooled*: processes write to spool files and only the spooler daemon touches the printer, so the printer is no longer mutually exclusive. Read-only files can be shared directly. Most resources cannot be made sharable without changing their semantics.
- *Hold and wait*: require a process to request everything it needs before it starts, or to release everything before requesting more. *Two-phase locking* is the database version: a growing phase acquires all needed locks one at a time, giving everything up and retrying if one is unavailable; once all are held, a shrinking phase performs the work and releases them. It is deadlock-free but needs advance knowledge, lowers utilization, and can starve a process that keeps losing the retry race.
- *No preemption*: let the OS take a resource away from its holder. This is costly and often impossible — a half-written file or half-printed page cannot always be undone. *Virtualization* helps: a virtual printer (a spool) can be reassigned, and a CPU is already preemptible.
- *Circular wait*: impose a global order on resource types and require requests in increasing order. A process holding $R_i$ may request only $R_j$ with $j > i$; a cycle would need an edge from a higher-numbered resource back to a lower-numbered one, which the rule forbids. This is the most practical prevention technique. The degenerate version is to hold only one resource at a time, releasing it before requesting the next.

#table(columns: (auto, auto),
  [*Condition*], [*How to break it*],
  [Mutual exclusion], [spool everything, or share read-only resources],
  [Hold and wait], [request all resources initially, or release all before requesting more],
  [No preemption], [virtualize the resources, then take them away],
  [Circular wait], [number the resources and request them in order])

Prevention works, but it is restrictive: requesting everything up front and forbidding preemption both sacrifice concurrency and device utilization. In practice, total resource ordering is the technique that survives.

=== Deadlock Avoidance

*Avoidance* imposes weaker conditions: deadlock remains possible, but the system steers around it by controlling each allocation. The price is knowledge — every process must declare its maximum claim for each resource in advance.

A state is *safe* if there is some order in which every process can run to completion even if each suddenly requests its remaining maximum claim. From a safe state the system can guarantee that all processes finish. An *unsafe* state is not necessarily deadlocked; it merely lacks the guarantee, and some later request may lead to deadlock. Avoidance grants a request only if the resulting state is still safe; otherwise the requester waits, even when the resources are currently free.

The geometric picture is the *resource trajectory*. Each axis counts instructions executed by one process, so a point is a joint state and executing an instruction moves the point right or up. The shaded regions are joint states in which the two processes hold conflicting resources; a scheduler that admits allocations without looking ahead can drive the trajectory into one.

#figure(image("imgs/rtraj.png"), caption: [Resource trajectories of two processes competing for a printer and a plotter; the shaded regions are conflicting holdings])

The classic algorithm is the *Banker's algorithm* (Dijkstra, 1965). The bank has a fixed capital (the resources) and each customer (process) has a credit limit (maximum claim). A loan (allocation) is granted only if the bank can still satisfy every customer's remaining claim in some order; otherwise the customer waits. This is precisely the safety test.

Let there be $n$ resource types and $m$ processes. The state keeps `Max[i][j]` (declared claim), `Allocation[i][j]` (held), `Need[i][j] = Max[i][j] - Allocation[i][j]`, and the vector `Available[j]`. The safety check searches for a completion order:

```
Work = Available; Finish[i] = false for all i;
while (exists i with !Finish[i] and Need[i] <= Work) {
  Work = Work + Allocation[i];   // i finishes and returns everything
  Finish[i] = true;
}
safe iff Finish[i] is true for every i;
```

A request `Request[i]` is granted only if it is within `Need[i]` and within `Available`, and the state after the tentative allocation is still safe; otherwise the process waits and the old state is restored.

For example, with `Total = (10, 5, 5)` and `Available = (3, 3, 2)`:

#table(columns: (auto, auto, auto, auto),
  [*Process*], [*Allocation*], [*Max*], [*Need*],
  [P0], [(0, 1, 0)], [(7, 5, 3)], [(7, 4, 3)],
  [P1], [(2, 0, 0)], [(3, 2, 2)], [(1, 2, 2)],
  [P2], [(3, 0, 0)], [(9, 0, 2)], [(6, 0, 2)],
  [P3], [(2, 1, 1)], [(2, 2, 2)], [(0, 1, 1)],
  [P4], [(0, 0, 2)], [(4, 3, 3)], [(4, 3, 1)])

Suppose P1 requests `(1, 0, 2)`. The request is within its need and within `Available`, so the OS pretends to grant it: `Available` becomes `(2, 3, 0)` and P1's need becomes `(0, 2, 0)`. P1 can now finish, returning `(3, 0, 2)` and raising `Available` to `(5, 3, 2)`; then P3 finishes, then P4, then P2, then P0. The order P1, P3, P4, P2, P0 completes every process, so the request is safe and is granted. Had the check failed, P1 would have been made to wait even though the resources were free.

Banker's algorithm is conservative and depends on assumptions that general-purpose systems rarely meet: fixed process population, known maximum claims, and processes that eventually release everything. It is therefore mostly a theoretical benchmark, though the safety test reappears in real resource managers.

=== Detection and Recovery

When neither prevention nor avoidance is used, the system must *detect* deadlock and *recover* from it. Detection traverses the resource graph looking for cycles; recovery breaks the cycle.

With one unit of each resource, detection is cycle detection in the WFG. A depth-first search keeps the current path in a list $L$ and marks arcs as it follows them; if the next node already appears in $L$, the graph contains a cycle, with the repeated node closing it. If a node has no unmarked outgoing arc, the search backtracks. The algorithm is run from each node, or incrementally as requests arrive.

#figure(image("imgs/detect.png"), caption: [Detection: (a) a resource graph and (b) the cycle D -> T -> E -> V -> G -> U -> D extracted from it])

With multiple units per resource type, a cycle is necessary but not sufficient, because units held by processes outside the cycle may break it. Detection then uses a matrix reduction similar to the Banker's safety check, based on the resources each process currently requests rather than on its maximum claim.

Detection is expensive — it touches many processes and resources — so a system runs it only when the cost is justified: on every request (too costly), periodically, or after a request has waited too long. VMS ran detection when a resource request timed out.

Recovery has two families:

- *Abort processes.* Aborting all deadlocked processes is simple but discards work. Aborting one at a time and re-running detection after each abort is gentler but repeatedly pays for detection.
- *Preempt resources.* Take a resource from a victim and give it to another process. This requires choosing the victim and rolling it back to a checkpoint (or restarting it), and the victim must not be starved by always being chosen. Some resources, such as a partly printed page, cannot be recovered at all.

Victim selection typically weighs priority, CPU time consumed, time still needed, resources held, whether the process is interactive or batch, and how many times it has already been rolled back.

=== Communication Deadlocks and Livelock

Not every deadlock is a resource deadlock. Two processes can each send a request and then block waiting for the other's reply; neither answers, so both wait forever. A lost reply produces the same state. Communication deadlocks are handled with timeouts and retransmission, sequence numbers to reject duplicates, and protocols that do not wait for a reply while holding an unresolved request. A communication system can still suffer ordinary resource deadlock when the scarce resource is buffer space or a connection.

A *livelock* is different: processes are not blocked, but they keep changing state in response to one another and make no progress. A polite lock protocol that releases everything and retries after a fixed delay livelocks when two processes repeatedly collide in lockstep; randomized exponential backoff breaks the symmetry. A real example is `fork` with 100 process-table slots: ten programs each need twelve children, and after each has made nine, the ten originals plus ninety children fill the table. All ten originals then keep forking, failing and retrying forever.

=== Other Concurrency Bugs

Deadlock is only one failure mode of concurrency. A study of MySQL, Apache, Mozilla and OpenOffice found 74 non-deadlock bugs against 31 deadlock bugs, and 97% of the non-deadlock bugs were either *atomicity violations* or *order violations*.

#table(columns: (auto, auto, auto),
  [*Bug*], [*What goes wrong*], [*Typical fix*],
  [Atomicity violation], [a check and the action it guards are not atomic; another thread changes the state in between], [hold a lock across the whole check-and-act sequence],
  [Order violation], [code assumes A happens before B, but the order is not enforced], [a condition variable or flag that makes one side wait for the other])

The MySQL example checks `thd->proc_info` and then calls `fputs` on it; another thread can set `proc_info = NULL` between the check and the call, so the check-then-use is not serializable. The fix is one lock around both the test and the `fputs`.

The Mozilla example creates `mThread` in `init()` and reads `mThread->State` in the new thread; if the new thread runs before the assignment is visible, it dereferences an uninitialized pointer. The fix initializes `mThread`, sets `mtInit = 1` and signals a condition variable under a mutex; the reader waits on `while (mtInit == 0)` before touching `mThread`.

The four strategies form a ladder: ignore (cheapest, unsafe), prevent (remove a condition, restrictive), avoid (check every allocation, needs maximum claims), and detect and recover (pay only when deadlock happens). Real systems mix them — a total lock order in the kernel, timeouts at the application level, and the ostrich algorithm for the rest.

== File Systems

Buzz words: _File, directory, inode, hard link, symbolic link, contiguous/linked/indexed allocation, superblock, mounting, buffer cache, write-back._

A *file system* is the part of the OS that turns secondary storage into *files*: named, persistent byte streams. It implements the file abstraction, organizes files into *directories*, allows data to be *shared*, and *protects* it from unwanted access. Doing so means hiding the mess of real disks — bad blocks, missed seeks, varied geometry — behind a stable interface.

The OS can expose storage at three levels: the *physical disk* (surface, cylinder, sector), the *logical disk* (a linear array of blocks), and the *logical file* (bytes or records). Most software only ever sees the last one.

=== Physical Disks

A magnetic disk has one or more *platters*, each with two *surfaces*. A surface is divided into concentric *tracks*; each track is divided into *sectors* (512 B historically, 4 KiB on modern drives). The set of tracks at the same radius on all surfaces is a *cylinder*. An *arm* carries the *heads*; all heads move together, so moving between surfaces of the same cylinder is free, while moving between cylinders costs a seek.

#figure(image("imgs/disk.png"), caption: [Disk geometry: platters, surfaces, tracks, sectors, cylinders, arm and heads])

Three steps determine the cost of a request:

#table(columns: (auto, 1fr, auto),
  [*Step*], [*What it does*], [*Dominated by*],
  [Seek], [moves the arm to the right cylinder], [mechanical inertia],
  [Rotation], [waits for the sector to pass under the head], [rotation rate],
  [Transfer], [streams bits through the controller to the host], [areal density])

Seek and rotation are mechanical and improve slowly; transfer rate improves quickly with areal density. This asymmetry is why random I/O is so much more expensive than sequential I/O. A 7200 RPM disk makes one revolution in $60 / 7200 approx 8.3$ ms, so the average rotational delay is about 4.2 ms; adding an 8.5 ms average seek gives a random 4 KiB read a cost of about 13 ms, while the same disk streams sequentially at more than 150 MB/s.

Because seeks dominate, the OS keeps a queue of pending disk requests and *schedules* them: FCFS is fair but does no reordering; SSTF serves the nearest cylinder first and can starve distant requests; SCAN sweeps the arm back and forth like an elevator; C-SCAN always sweeps in one direction for more uniform waiting times. On modern drives the firmware knows the physical layout better than the OS and reorders requests itself, so OS scheduling matters mainly for servers with deep queues.

*SSDs* remove the mechanical parts: no seek, no rotation, so the gap between random and sequential access shrinks. They still expose a logical-block interface (SATA, or PCIe/NVMe for higher throughput), and file systems mostly work unchanged; internal flash translation and wear leveling hide physical placement, so disk-layout heuristics may no longer help. *Non-volatile memory* (phase-change memory, spin-transfer torque memory, resistive memory) goes further: it is byte-addressable and persistent at near-DRAM speed, unlike page-granular SSDs, and may eventually change OS interfaces rather than just the device underneath them.

=== Files

A file is a *logical unit of information created by a process*. It has contents and metadata: size, owner, protection, timestamps, and a type. The metadata is kept by the file system, not inside the data stream.

The *type* can be encoded in the name or in the contents. Windows uses the extension (`.exe`, `.jpg`); Unix records a type in the inode and recognizes common formats by *magic numbers* at the start of the file, or by a `#!` line for scripts. From the file system's point of view the important types are *regular files*, *directories*, *character special files* (serial devices such as terminals, printers and networks), and *block special files* (disks). Unix represents the last two as device nodes; Windows hides devices behind a different namespace.

A file can also have an internal *structure*: (a) an unstructured sequence of bytes, (b) a sequence of fixed-length records, or (c) a tree of records with a key field. Unix chooses (a), which is maximally flexible; record and tree structures are built by applications or libraries (databases) on top.

The basic operations are similar in every system, though the names differ:

#table(columns: (auto, auto, auto),
  [*Operation*], [*Unix/Linux*], [*Windows*],
  [create/open], [`open` with `O_CREAT`, or `creat`], [`CreateFile` with `CREATE` or `OPEN`],
  [read/write], [`read`, `write` on a file descriptor], [`ReadFile`, `WriteFile` on a handle],
  [seek], [`lseek`], [`SetFilePointer`],
  [flush], [`fsync`], [`FlushFileBuffers`],
  [close], [`close`], [`CloseHandle`],
  [delete], [`unlink`], [`DeleteFile`],
  [link], [`link`, `symlink`], [`CreateHardLink`, `CreateSymbolicLink`])

`open` returns a small integer *file descriptor*; later operations use it instead of repeating the path walk. Windows uses a *handle* and separates creation from opening.

*Access methods* describe how bytes are addressed: sequential (read in order), direct or random (seek to a block or byte), record (fixed or variable records by number), and indexed (look up a record by a key through an index). Unix and Windows expose a byte stream with a per-open file offset; random access is `lseek` plus `read`, and record or indexed access is left to libraries.

=== Directories and Path Names

Directories do two jobs: they give users a structured way to organize files, and they give the file system a *naming* layer that separates logical names from physical placement. Most systems use a *hierarchical* directory tree with a single root, plus a *current working directory* so that relative names resolve against it; absolute names start at the root.

#figure(image("imgs/directory-tree.png"), caption: [A hierarchical directory system: the root, user directories, subdirectories and files])

A directory is a *file* whose contents are a list of entries, each pairing a *name* with a *location*. In Unix the location is an *inode number*; the list is usually unordered (the `ls` program sorts it; `ls -U` shows the raw order). Because a directory is stored as an ordinary file, the file system only needs one kind of storage unit; directories have inodes too.

Path name translation turns `/one/two/three` into an inode:

+ Open the root directory. Its inode is found from a fixed location (the superblock).
+ Search the root's data blocks for `one`; the entry gives the inode number of `one`.
+ Read that inode, follow its block pointers to the directory data, and search for `two`.
+ Repeat for `three`, then open the inode found.

Each component can cost a disk read, so systems cache recent lookups (the *directory entry cache*). Prefix caching helps because `/a/b`, `/a/bb` and `/a/bbb` share `/a`. This cost is also why `open` is separate from `read`/`write`: the path is resolved once, and the returned descriptor carries the inode and offset.

=== Sharing and Protection

Sharing raises the *semantics of concurrent access*: what does a reader see while another process writes, and what happens when two processes open the same file for writing? Unix's answer is that reads and writes are not automatically serialized; processes must use locks or atomic operations if they need consistency. The file offset is per open file description, so independent opens do not share a position, while `fork` shares it.

*Protection* answers who may perform which action on which object. The two classic representations are mirror images:

#table(columns: (auto, auto, auto),
  [*Scheme*], [*Stored with*], [*Trade-off*],
  [Access control list (ACL)], [each object: subjects and their permitted actions], [easy to grant and revoke; grows with the number of sharers],
  [Capability], [each subject: objects and permitted actions], [easy to transfer, like a key; revoking requires finding every holder])

Unix compresses its ACL into the nine mode bits `rwx` for owner, group and others; groups keep the list short, and extended ACLs add per-user entries. The superuser `root` bypasses checks, which is powerful and dangerous; Windows' Administrator is equivalent, and UAC exists to avoid running every command with those rights.

=== File System Layout

A file system divides the disk into fixed-size *blocks* (typically 4 KiB), set at format time and independent of the physical sector size. Files are allocated in whole blocks, so a 4001-byte file occupies one 4 KiB block: the waste inside the last block is *internal fragmentation*. Gaps left between allocated regions are *external fragmentation*.

Four kinds of blocks appear on disk:

- the *master block* (superblock), at a fixed, replicated location, which stores the file system parameters and the location of the root inode;
- *bitmap blocks*, with separate bitmaps tracking free data blocks and free inode blocks;
- *inode blocks*, holding the inode table;
- *data blocks*, holding file and directory contents.

Only data blocks store user data; everything else is metadata. The superblock is the anchor for every path lookup, and the bitmaps are cached in memory because allocation happens constantly.

The block size is a trade-off: large blocks reduce pointer and seek overhead and improve sequential throughput, but waste more space per small file; small blocks waste less but need more metadata and more I/O per byte.

=== Block Allocation

The central question is how to find all the blocks of a file. Three schemes cover the design space:

#figure(image("imgs/allocations.png"), caption: [Finding a file's blocks: contiguous (top), linked (middle) and indexed (bottom); the yellow block is the index block])

*Contiguous allocation* stores a file in one run. The directory records the start block and the length, so block $i$ is at $"start" + i$. Sequential and random access are both fast, and the metadata is tiny. The problems are growth and fragmentation: a file cannot grow past the next file without being moved, and deleting files leaves holes that may be too small for a new file. Compaction can reclaim them but is expensive. This is the disk analogue of contiguous memory allocation.

*Linked allocation* makes each block point to the next, so the directory only stores the first block. Files can grow anywhere and fill gaps, so external fragmentation disappears. Sequential access is fine, but random access requires walking the chain, and each hop may be a disk read; a single damaged pointer also loses the rest of the file. FAT keeps the next pointers in a separate table that can be cached, which removes the per-block seek but not the traversal cost.

*Indexed allocation* puts all the pointers in an *index block*; the directory points to the index, and the index points to the data blocks. After one index read, every block location is known, so random access is fast and gaps can still be filled. The cost is an extra block for small files and multiple index blocks (or a hierarchy of them) for large files.

An *extent* generalizes the contiguous idea: a file is a list of `(start, length)` runs rather than a list of individual blocks. Extents compress metadata and keep runs contiguous; ext4, JFS, btrfs and NTFS (which calls them *runs*) use them.

=== Inodes

Unix implements indexed allocation with an *inode* (index node). Each inode contains 15 block pointers: 12 *direct* pointers, then one *single indirect*, one *double indirect* and one *triple indirect* pointer. An indirect pointer points to a block full of pointers; a double indirect pointer points to a block of pointers to pointer blocks, and so on.

#figure(image("imgs/inode.png"), caption: [The inode and its 12 direct plus single, double and triple indirect block pointers; the left side shows file descriptors and the shared open file description])

With 4 KiB blocks and 4-byte pointers, one block holds 1024 pointers:

#table(columns: (auto, auto, auto),
  [*Part*], [*Pointers*], [*Data reachable*],
  [12 direct], [12], [48 KiB],
  [single indirect], [1024], [4 MiB],
  [double indirect], [$1024^2$], [4 GiB],
  [triple indirect], [$1024^3$], [4 TiB])

The maximum file size is the sum, about 4.004 TiB. The design deliberately favors small files: most files fit in the direct pointers at no indirection cost, while large files pay extra reads only for their high blocks. A 32-bit block number limits the volume to $2^32$ blocks, or 16 TiB at 4 KiB; the number of inodes is fixed at format time and limits the file count. Modern ext4 uses extents and 48-bit block numbers, so these figures are the classic ones.

The inode also stores the metadata: mode and type, owner uid/gid, size in bytes and allocated blocks, timestamps (created, modified, accessed, inode changed), link count and the block pointers. `stat()` returns this; `ls -l` is a formatted `stat`.

Directories are *not* inodes. A directory is a file, so it has an inode describing where its data blocks are; those data blocks contain entries mapping names to inode numbers. Every file and directory has an inode, but the name lives in the parent directory, not in the inode.

The figure also shows the *open file description*: a process's file-descriptor table points to a system-wide open file description holding the current offset, access mode and inode pointer. `fork` copies the descriptor table, so parent and child share the description and thus the offset; two independent `open` calls create two descriptions with independent offsets.

=== Hard and Soft Links

A name is just a directory entry, so a file can have several. A *hard link* (`ln old new`) adds another directory entry pointing to the *same inode* and increments its link count. A *symbolic (soft) link* (`ln -s old new`, `symlink()`) creates a new inode of type "symbolic link" whose data is the target path string; path translation restarts when it reaches that inode.

#table(columns: (auto, auto, auto),
  [], [*Hard link*], [*Soft link*],
  [Same inode?], [yes], [no, the link has its own inode],
  [Cross file systems?], [no, inode numbers are local], [yes, the target is just a path],
  [Cost], [one directory entry], [an inode, a data block and a second path walk],
  [Delete the original name], [file survives through the other name], [link dangles],
  [Link to a directory?], [no], [yes])

Hard links to directories are forbidden because they would turn the directory tree into a graph. With a hard link from an ancestor into a descendant, a directory would point back to an ancestor, so `cd` could descend forever and `..` would no longer identify a unique parent; a file could also have several equally valid paths. Symbolic links to directories are allowed because they are resolved as names and can be detected and refused by tools that walk the tree. The entries `.` and `..` are ordinary hard links to the directory itself and its parent, created by the file system.

Deleting a name calls `unlink()`, which removes the directory entry and decrements the inode's link count. If the count is still positive, the file remains under its other names. When it reaches zero the data blocks and the inode are freed (their bitmap bits are cleared); the data itself is not erased. If the file is still open, the entry disappears but the blocks stay allocated until the last descriptor is closed.

=== Creating, Renaming and Deleting

Creating a file allocates and initializes an inode (owner, mode, timestamps), sets its bit in the inode bitmap, and adds a directory entry mapping the new name to that inode. Data blocks are allocated lazily as the file is written, updating the inode's pointers and the data bitmap; pre-allocating extents keeps a growing file contiguous.

Renaming is cheaper than the naive copy-and-delete: `rename()` adds a directory entry for the new name pointing to the same inode and removes the old entry. Only directory blocks change; the file's data and inode stay put. On POSIX systems the operation is atomic, so a concurrent reader sees either the old name or the new one, never neither; renaming across file systems is not possible because the inode cannot move between them.

Deleting has already been described: remove the entry, decrement the count, free on zero.

=== Partitions and Mounting

A disk can hold several file systems, each in a *partition*. The *MBR* (master boot record) in the first sector contains boot code and a partition table; each partition then begins with its own file system and superblock. GPT is the modern replacement for the partition table.

*Mounting* assembles the partitions into one global namespace. One file system is mounted at `/`; others are attached to empty directories (mount points), such as `/home`. Opening `/home/user/file` starts translation in the root file system, and when it reaches the mount point it continues in the mounted file system's root. The mount table records these attachments. The seams are mostly invisible, except that a hard link cannot cross a mount point because it cannot cross file systems.

=== Caching

Disk accesses are slow, so the OS caches file blocks in memory in the *file buffer cache*, shared by all processes. Reads that hit the cache avoid the disk entirely, and even a small cache captures a lot of locality. The cache competes with virtual memory for physical pages; both use LRU-like replacement, and Linux later unified the buffer cache with the page cache.

Writes normally go to the cache and are flushed later (*write-back caching*). The OS keeps a queue of dirty blocks and writes them out periodically (historically every 30 seconds); repeated writes to the same block coalesce into one I/O, and a temporary file deleted before the flush never reaches the disk. The price is that a crash can lose the last 30 seconds of writes. `fsync()` forces a file's data to stable storage for applications that cannot accept this. Write-through caching, which waits for the disk on every write, is safer but much slower.

*Read-ahead* exploits sequential access: when a process reads block $n$, the file system also fetches block $n + 1$, overlapping I/O with computation. The prefetched block is in the cache by the time it is needed. Read-ahead pays off only if the file's blocks are actually contiguous, which is one reason allocation policy tries to keep them so.

=== Workload

Measurements of real file systems (the FAST '07 five-year study) show a consistent shape:

#table(columns: (auto, auto),
  [*Observation*], [*Design consequence*],
  [most files are small, around 2 KB], [direct pointers and small-file fast paths matter most],
  [average file size is growing, near 200 KB], [indirect blocks must still be efficient],
  [most bytes live in a few large files], [large-file throughput dominates capacity use],
  [a file system holds around 100K files], [inode count and directory lookup cost matter],
  [disks are about half full], [allocation has slack; fragmentation is tolerable],
  [most directories have 20 or fewer entries], [linear directory search is usually fine])

These numbers explain the inode layout and why file systems tolerate simple, linear directories: the common case is many small files in small directories, while a few large files consume most of the bytes.

The whole structure is a chain of mappings: a path name selects a directory entry, the entry selects an inode, the inode selects data blocks, and the buffer cache hides the disk behind the whole chain. Links add names to inodes, mounting splices file systems into one namespace, and allocation policy balances the three competing goals of sequential speed, random access and space efficiency.

== File System Examples

Buzz words: _FFS, cylinder group, fragment, fsck, journaling, atomicity, log-structured file system, FAT, NTFS, MFT, GFS, VFS, FUSE._

The previous section described the classic Unix file system: a superblock, an inode table, free block management and data blocks. Real systems are variations on that skeleton, each shaped by its workload: FFS by the seek-bound disks of the 1980s, journaling file systems by crash consistency, FAT and NTFS by the PC's history, and GFS by data-center scale. This section surveys those variations and the glue that lets one kernel mount them all.

=== Fast File System

The original Unix file system kept every inode in one region at the start of the disk and allocated data blocks from a global free list. It was simple, but its performance degraded as the disk filled: a file's inode and its blocks drifted apart, so opening a file cost a long seek for the inode and another for the data, and free space degenerated into scattered holes. Berkeley's *Fast File System* (FFS, 1984) was the first disk-aware file system. It changed the layout, not the interface.

- *Bitmaps* replace the free list. Finding a free block or inode becomes a bit lookup, and contiguous runs can be allocated deliberately.
- *Locality groups* (cylinder groups) split the disk into groups of adjacent cylinders. Each group carries its own superblock copy, inode table, bitmaps and data blocks; a file's inode goes in the same group as its directory, and its data blocks in the same group as the inode, so a small file is usually one seek away. Directories are spread across groups so that no group runs out of inodes.
- *Rotated superblocks* place a redundant superblock copy in every group at a staggered offset, so one bad spot cannot destroy every copy.
- *Large blocks with fragments*: 4 KiB blocks raise sequential throughput, and the tail of a file is stored in 1 KiB fragments, so small files do not each waste most of a block. Fragments are promoted to full blocks as the file grows.
- *Smart allocation* keeps about 10% of the disk free, which leaves the allocator room to place new blocks near their file as the disk fills.

FFS also introduced long file names (255 characters), atomic `rename` and symbolic links. Its layout rules, namely keep metadata near data, reserve space so that this stays possible, and allocate sequentially for sequential writers, are the ancestor of every modern allocation policy. The Linux ext2 and ext3 file systems inherited them directly.

=== Linux File Systems

Linux's file systems form a lineage in which each step fixed the previous step's limitation:

#table(columns: (auto, auto, auto),
  [*File system*], [*Limits*], [*Contribution*],
  [MINIX], [14-character names, 64 MiB files], [simple, but slow and cramped],
  [ext], [255-character names, 2 GiB files], [longer names, worse performance than MINIX],
  [ext2], [FFS-style layout, long files], [the first serious Linux file system],
  [ext3], [ext2 plus a journal], [crash consistency without fsck],
  [ext4], [extents, 48-bit block numbers], [delayed allocation, larger files and volumes],
  [btrfs, xfs, zfs], [copy-on-write, checksums, pools], [modern large-volume designs])

=== The Virtual File System and FUSE

A kernel rarely runs one file system at a time. The *virtual file system* (VFS) defines the abstractions that every file system implements: the *superblock* (a mounted file system), the *inode* (a file), the *dentry* (a name-to-inode link in the directory cache) and the *file* (an open file description). Each is a C struct with a table of function pointers; the VFS calls those pointers without knowing whether the object belongs to ext4, XFS, NTFS, NFS, procfs or tmpfs. Path resolution is a walk over dentries, and the dentry cache makes repeated lookups cheap.

*FUSE* (file system in user space) carries the same idea to user processes. A kernel module forwards VFS requests over `/dev/fuse` to a daemon that implements the callbacks. It is slower than an in-kernel file system, since every request pays two context switches and a copy, but it is safe (a buggy daemon cannot corrupt the kernel) and easy to develop. sshfs, ntfs-3g and many research file systems are built this way.

=== Consistency, Redundancy and fsck

A file system stores the same fact in several places. The superblock records the total number of blocks, while inodes hold block pointers that must lie below that total; the block bitmap records which blocks are in use, while inodes and directories record which blocks are reachable; a directory entry implies a link count in its inode. Two pieces of data are *redundant* when knowing one constrains the values the other can take. When a combination of values violates the constraint, the file system is *inconsistent*: an inode pointing past the end of the volume, a block claimed by two files, a bitmap bit that disagrees with the inode table.

Redundancy is both a tool and a hazard. It buys reliability (replicated superblocks, RAID parity) and performance (bitmaps, group descriptors, mirrored reads), but it costs capacity and creates the possibility of inconsistency.

After a crash, *fsck* (file system checker) scans the whole disk, checks hundreds of invariants (do the superblock copies agree, does every directory contain `.` and `..`, does every directory entry match the inode's link count, does any block belong to two inodes, do the bitmaps agree with reachability) and repairs violations. The repairs are not unique. A link count that is too low is simply raised; a lost directory entry is reconnected from `lost+found`; a block marked free but still referenced has its bitmap bit set; a pointer shared by two inodes is resolved by copying the block; a pointer past the end of the volume is truncated. Each repair produces *a* consistent state, not necessarily the *correct* one: data may be discarded, and fsck cannot know which of two versions of an overwritten block was intended.

Its second problem is speed. fsck must read all metadata, so its cost grows with the disk: checking a 600 GB volume takes about 70 minutes, and the file system stays off-line for the whole time. The fundamental issue is that fsck starts from a broken image and searches for any consistent repair. Journaling changes the question from "repair the damage" to "replay or discard the last transaction".

=== Journaling

A *journaling* (write-ahead logging) file system gives each update *atomicity for persistence*: after a crash, either all of the transaction's writes are visible or none are. The protocol is:

+ Append the new metadata (and, in data-journaling mode, the new data) to a *journal* region, leaving the old data untouched.
+ Write a *commit record* after all of the transaction's records. This is the atomic point.
+ *Checkpoint*: copy the records from the journal to their real locations.
+ Mark the journal space as free.

On recovery the OS scans only the journal. If the last transaction has a commit record, it is replayed (the replay is idempotent); otherwise it is discarded, and the old data is still intact. The invariant is that no old data is destroyed until all new data is durable, so every crash point yields either the all-old or the all-new image: with a journal it is always a good time to crash. Since a crash is repaired by writing redundancy (the journal) in front of the data, journaling can be seen as fighting redundancy with redundancy.

The price is extra writes; batching many updates into one transaction amortizes it. ext3 offers three modes: `data=journal` logs data as well as metadata, `data=ordered` (the default) writes data blocks before committing the metadata that points to them, and `data=writeback` logs metadata only and may leave a file pointing at stale data after a crash. ext4, XFS, JFS and NTFS all journal; btrfs and ZFS instead use copy-on-write, which never overwrites a live block.

A *log-structured file system* (LFS) takes journaling to its limit: the whole file system is a log. All writes are buffered and appended sequentially in large segments, and no block is ever overwritten in place. Sequential writes suit both disks and flash, whose FTL is itself a log. The cost is *cleaning*: live data in old segments must be copied into new ones, and a cleaner that keeps up with the write rate consumes bandwidth. btrfs and ZFS reach a similar arrangement through copy-on-write.

=== FAT

The *file allocation table* (FAT), used from MS-DOS to Windows ME and still common on USB sticks and SD cards, is the simplest surviving design. A FAT volume groups sectors into *clusters* and keeps one table with an entry per cluster: free, bad, end of chain, or the number of the next cluster of the same file. The directory entry holds the name, attributes, timestamps, first cluster and size; the rest of the file is found by following the chain.

#table(columns: (auto, auto, auto),
  [], [*FAT*], [*NTFS*],
  [Structure], [directory entry plus cluster chain in a table], [master file table with one record per file],
  [Consistency], [no journal, so lost clusters and cross-links], [journaled transactions],
  [Security], [none], [ACLs and encryption],
  [Limits], [small volumes, 2-4 GiB files], [large volumes, 16 TiB files],
  [Portability], [read by almost every OS], [read by Windows, Linux and macOS])

FAT-12, FAT-16 and FAT-32 differ only in the width of a table entry, which caps the number of clusters and therefore the volume size. The whole table is small enough to stay in memory, which makes chain walking fast. Deliberately *not* overwriting deleted data makes undelete easy: the delete operation writes `E5h` over the first character of the name and frees the chain, so the clusters remain in place until reused.

The weaknesses follow from the simplicity: a fragmented chain forces many seeks, there is no journaling and consequently no protection against lost clusters or duplicate allocation, and there is no protection or per-user access control. NTFS answers each of these with a journal (`$LogFile`), a *master file table* that stores a record per file and directory, B+ tree directory indexes, access control lists, encryption and compression. The MFT is itself a file with a reserved zone to grow into, and small files can live entirely inside their MFT record. NTFS's costs are overhead (it is not worth using on very small volumes) and compatibility: old systems cannot read it.

=== GFS

The *Google File System* (GFS, SOSP 2003) targets a workload and an environment that no local file system was designed for. Files are huge (gigabytes), they are usually read in their entirety, writes are mostly appends, concurrent appends are common, throughput matters more than latency, and the store runs on thousands of commodity machines that fail constantly.

GFS separates metadata from data. A single *master* holds the file namespace and the mapping from files to *chunks*, each chunk being a 64 MiB object stored as an ordinary Linux file on some *chunkserver*; each chunk is replicated (three copies by default). A client asks the master for the locations of one chunk index, caches the answer, and then reads and writes data directly to the chunkservers. The master is therefore not on the data path: it serves metadata and leases, while aggregate bandwidth grows with the number of chunkservers.

#figure(image("imgs/gfs.png"), caption: [GFS: the client fetches chunk locations from the master, then moves data directly to the chunkservers; the master keeps the namespace and chunk metadata, never the data])

Large chunks amortize the master's metadata and the client-master traffic and keep TCP connections busy; the cost is *hot spots* when many clients hit one chunk, which replication and staggered placement mitigate. The master's metadata is kept in memory and made durable by an operation log plus checkpoints, and a *lease* lets one replica serialize concurrent mutations. Because appends at replicas may be duplicated or interleaved, GFS offers only relaxed consistency: records are written at least once, and applications use unique IDs and checksums to discard duplicates. The design descends to Colossus inside Google and to HDFS in the open-source world.

The file system examples show a recurring pattern. FFS attacks seek latency with layout; journaling attacks crash recovery with ordering; FAT attacks simplicity with a table; NTFS attacks FAT's weaknesses with metadata and journals; GFS attacks scale by separating metadata from data. Above them, the VFS and FUSE provide the uniform interface that lets all of these coexist.

== I/O

Buzz words: _Block/character device, device controller, memory-mapped I/O, programmed I/O (PIO), interrupt-driven I/O, DMA, device driver, buffering, spooling, RAID._

I/O is the part of the operating system that talks to the outside world, and it is hard to do well: devices differ in speed by many orders of magnitude, in transfer unit from one byte to megabytes, and in semantics from a serial port to a network adapter with its own processor. Two goals pull in different directions. *Generality* wants one uniform interface for every device; *efficiency* wants each device driven in the way that wastes the least CPU and memory bandwidth. The standard resolution is a layered software structure with a common interface at the top and device-specific code only at the bottom.

=== Devices and Controllers

A first classification is by user: *human-readable* devices (terminals, printers, displays, keyboards, mice), *machine-readable* devices (disks, USB keys, sensors, controllers, actuators) and *communication* devices (network adapters, modems, line drivers). A classification that matters more to the OS is by interface:

- *Block devices* store fixed-size blocks, each separately addressable: hard disks, SSDs, optical discs, USB sticks. They support random access and are usually cached by the OS.
- *Character devices* deliver or accept a stream of bytes with no block structure: terminals, printers, mice, most network interfaces. They must be read in order and often cannot be rewound.

A device also splits into a mechanical part (head, arm, platter, or the flash chips behind a controller) and an electronic part, the *device controller* (adapter). The controller converts the device's serial bit stream into bytes and blocks, performs error correction, and exposes a few *registers* and often a *data buffer* to the CPU. The controller-to-device interface is standardized (SATA, SCSI/SAS, USB, Thunderbolt, FireWire), which is what allows one driver to serve many disks.

The CPU reaches the controller's registers in one of two ways. In *port-mapped I/O* the device lives in a separate I/O address space, accessed by special instructions (`in`, `out` on x86). In *memory-mapped I/O*, introduced with the PDP-11, the registers are ordinary physical addresses: the driver reads and writes them with normal loads and stores, so it can be written in C, and the MMU's page tables can protect them from user code. The catch is caching and ordering: a read may have a side effect (clearing a status bit), so the registers must be marked uncacheable, and ordinary load/store optimizations require care. x86 PCs use a hybrid of the two.

=== Performing I/O

Once the CPU can talk to a controller, it still has to move the data, and there are three classic ways:

- *Programmed I/O* (PIO): the CPU starts the transfer and then polls the status register until the device is ready, moving each word itself. It is simple and needs no interrupt hardware, but the CPU busy-waits through the entire mechanical latency of a disk.
- *Interrupt-driven I/O*: the CPU starts the transfer, blocks the process and switches to something else; the controller raises an *interrupt* when the transfer completes, and the handler wakes the waiting process. The CPU is no longer idle, but every transfer still costs an interrupt and the CPU still moves the data word by word.
- *Direct memory access* (DMA): the CPU programs a *DMA controller* with the memory address, the count and the direction, then forgets the transfer. The controller drives the bus and writes memory directly, and interrupts only once, when the whole block is done. The DMA engine competes with the CPU for the bus ("cycle stealing"), but it moves data close to memory speed and removes the per-word CPU cost.

DMA can be configured in three ways: the controller shares the system bus (each word costs two bus cycles, a request and a transfer), it has a direct path to the I/O module (fewer cycles), or the DMA controller is one interface on a dedicated I/O bus (expandable). The evolution is a ladder of offloading: the processor drives the device directly; a controller is added and driven by PIO; the controller gains interrupts; DMA moves blocks; the I/O module becomes an *I/O processor* that executes a channel program from memory; finally the I/O module is a computer with its own local memory. Each step hands more of the work to hardware and leaves the CPU with only setup and completion.

=== I/O Software Design

The software is organized as a hierarchy so that device-specific code is confined to the bottom and every layer has a well-defined interface to its neighbours. Requests flow down the layers, replies and interrupts flow up. Performance comes from overlap rather than from the hierarchy: multiprogramming lets another process run while one waits on I/O, and DMA, buffering and caching keep devices busy without the CPU.

#figure(image("imgs/io-layers.png"), caption: [The layers of I/O software and their functions: the device-independent layer provides the uniform interface, the driver talks to registers, the interrupt handler completes the operation])

- *User-level I/O software*: library calls and system calls (`read`, `write`, `open`), formatting such as `printf`, and *spooling* for dedicated devices. Spooling (simultaneous peripheral operations on-line) is the printer solution: a process writes its whole job to a spool directory, and a daemon with the only permission to touch the printer serializes the jobs. A dedicated device becomes a shared one.
- *Device-independent software*: naming and protection (the `/dev` namespace), blocking and unblocking (turning a stream into records for record-oriented devices), buffering, allocation and release of dedicated devices, error reporting, and a uniform block size. Much of this could live in drivers, but centralizing it avoids repetition.
- *Device drivers*: the only code that knows the device. A driver sets up registers, starts transfers, checks status and handles errors. Drivers are usually written by the manufacturer, run in kernel mode, and follow standard block or character interfaces so that the rest of the kernel need not care which device is attached. Buggy drivers are a leading cause of kernel crashes because a fault in kernel mode is fatal.
- *Interrupt handlers*: acknowledge the device, do the minimum work and wake the blocked driver or process. Long interrupt handlers are avoided by splitting the work into a top half (in interrupt context) and a bottom half (deferred).

=== Buffering

Buffering decouples the producer and consumer of data in space and in time. It is needed when the two sides differ in speed, when a transfer must be a whole block while the user asks for a few bytes, or when a copy is needed anyway for protection. Four arrangements cover the design space:

- *No buffer*: the device writes directly into user memory. Fast, but only works when the device and the request agree on sizes and timing.
- *Single buffer*: the OS owns one buffer. For block devices it reads the next block into the buffer before it is needed (*read-ahead*), relying on sequential access; for stream devices such as terminals it can collect a line at a time and deliver it when Enter is pressed, or a byte at a time when each keystroke matters.
- *Double buffer*: while the OS drains one buffer to the user, the device fills the other, so the device stays busy. It still fails under bursts.
- *Circular buffer*: many buffers in a ring, with the device filling from one end and the process draining from the other. It absorbs bursts and keeps up with continuous streams such as audio or network traffic.

Buffers only smooth peaks: under sustained overload every buffer fills and the producer must block. The user-level view matters too. Because a read copies into a user buffer, the returned data is a snapshot, and a write may be visible to other processes only after it is flushed.

=== I/O Examples

In Unix, devices are files. Each device has a *special file* in `/dev` (a block or character device node) that names the driver, and `read`/`write` on that file reach the driver through the same VFS path as a regular file. This gives devices the protection, naming and descriptor semantics of files for free.

The classic SVR4 implementation has three mechanisms. *Unbuffered I/O* is DMA straight between the device and the process's pages: the fastest path, but the process must be locked in memory and the device is dedicated to it. The *buffer cache* holds copies of disk sectors in memory: a request is a hit or a miss, and three lists (free buffers, buffers per device, the driver's I/O queue) manage them. A *character queue* is a producer/consumer ring for character devices such as terminals; unlike a cached sector, each character can be read only once.

Linux keeps the same special-file model and adds scheduling. The *elevator* scheduler keeps one queue sorted by block number and sweeps it in one direction, so the arm visits requests in disk order (the SCAN policy). The *deadline* scheduler adds two FIFO queues (reads and writes) and an expiry time per request: it normally dispatches in sorted order but jumps to an expired request, which bounds the worst-case latency and prevents starvation. The *anticipatory* scheduler delays for up to a few milliseconds after a read, betting on locality that the application will ask for a nearby block, then falls back to deadline. Since 2.4 Linux also has a single *unified page cache* for files and memory-mapped pages, with dirty pages written back in batches; modern kernels use multiqueue schedulers because SSDs care about queue depth rather than arm position.

Windows centralizes I/O in the *I/O manager*, which turns a request into an I/O request packet (IRP) and passes it down a stack of drivers: file system driver, volume driver, disk driver. A *cache manager* caches file data and a *lazy writer* kernel thread batches dirty pages to disk. Network drivers are software drivers in the same framework, and I/O can be synchronous or asynchronous, with asynchronous ("overlapped") I/O used wherever possible. Windows also provides software RAID 0, 1 and 5, and *volume shadow copies*, which snapshot a volume by copying blocks before they are overwritten.

=== RAID

One disk is limited by its head, its rotation and its failure rate. *RAID* (redundant array of independent disks, Patterson, Gibson and Katz, 1988) combines several physical disks into one logical disk, *striping* data across them for throughput and adding *redundancy* (mirroring or parity) for reliability. Its levels are standard combinations:

#table(columns: (auto, auto, auto, auto),
  [*Level*], [*Layout*], [*Min disks*], [*Survives*],
  [0], [striping, no redundancy], [2], [no failure],
  [1], [mirroring], [2], [1 disk],
  [2], [bit striping plus Hamming ECC], [—], [1 disk],
  [3], [bit/byte striping, one parity disk], [3], [1 disk],
  [4], [block striping, one parity disk], [3], [1 disk],
  [5], [block striping, distributed parity], [3], [1 disk],
  [6], [block striping, two independent parities], [4], [2 disks])

*RAID 0* stripes blocks round-robin across the disks, so a large transfer uses all of them in parallel and capacity and bandwidth both scale with the number of disks. There is no redundancy: one failed disk loses the whole array.

*RAID 1* mirrors every block on two disks. A read can be served by either copy, choosing the one with the smaller seek plus rotation; a write must update both, but in parallel, so the write completes at the speed of the slower disk. Capacity is halved, and recovery from one failure is a simple copy.

*RAID 2* stripes at the bit level across many disks and stores a Hamming code on extra disks, which can correct a single-bit error and detect a double-bit error. It requires synchronized rotation and is obsolete: disks already detect most errors, and the ECC costs too many disks. *RAID 3* is bit or byte interleaved with a single parity disk: the parity of the data bits in the same position is the XOR of those bits, so the array can rebuild one lost disk. It suits long sequential transfers and performs badly on small random ones.

*RAID 4* stripes at the block level with one dedicated parity disk. The parity of each stripe is the XOR of its data blocks; a lost block is recovered by XORing the survivors with the parity. Every write to a data block also updates the parity block, and a small write costs four I/Os (read old data, read old parity, write new data, write new parity). The single parity disk is also a bottleneck.

*RAID 5* removes that bottleneck by rotating the parity block around the disks: for an $n$-disk array, stripe $i$ keeps its parity on disk $i mod n$. Capacity is $(n-1)/n$, one disk may fail, and reads are spread over all disks. The small-write penalty remains, and a crash in the middle of updating data and parity leaves them inconsistent (the *write hole*), which battery-backed cache or journaling mitigates. *RAID 6* adds a second, independent parity block per stripe (the P and Q of a Reed-Solomon code), so two disks may fail; the cost is two parity disks and more computation.

The levels can be nested. *RAID 10* (1+0) is a stripe over mirror pairs: it needs at least four disks, gives the best random-write performance among redundant layouts, and loses only the pair containing a failed disk. *RAID 01* (0+1) mirrors a striped set, which sounds symmetric but rebuilds worse: losing one disk invalidates a whole stripe half. *RAID 50* stripes over RAID 5 groups, needing at least six disks: it gives RAID 5's capacity efficiency with more parallelism. In every case the array is not a backup: parity protects against a disk failure, not against deletion, corruption or a controller that writes garbage to several disks.

I/O software hides a zoo of devices behind a small set of abstractions. A controller exposes registers; PIO, interrupts and DMA move the data with decreasing CPU involvement; a layered driver stack turns `read` and `write` into register writes and interrupt handling; buffers and caches decouple speeds and absorb bursts. On top of that, disks are made faster and safer by scheduling and by RAID, and the same abstractions carry over to network and user-space devices.
