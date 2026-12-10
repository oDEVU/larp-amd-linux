# Upstream performance and stability plan

## Goal

Raise Downtown performance toward **30 FPS at the 1% low** on the RX 7800 XT, with repeatable 1440p measurements and no loss of rendering correctness or stability. Current matched measurements are about 31 FPS average and 23 FPS 1% low, so average throughput is near the target while frame-time consistency is not.

## Measurement first

1. Keep the 3-minute RT Downtown run at 2560×1440, FSR quality, frame generation off, and LSFG-vk disabled as the comparison preset. Wait for `benchmark: timed capture started`; exclude invalid route setup and incomplete captures.
2. Record at least three valid runs per candidate and compare medians. Keep current per-run logs and `bench_stats.txt`; do not infer a win from a single run.
3. Add a frame-time trace or histogram for future candidates so 1% low spikes can be separated into CPU preparation, GPU execution, shader/pipeline work, and route/loading variation. Current five-second log summaries cannot identify individual long frames.
4. Capture process CPU use, GPU busy time, and VRAM/system-memory use during the same fixed scene. Repeat at one lower output resolution only as a diagnostic to establish whether a candidate is CPU or GPU bound.

## Candidate work, in priority order

### P1 — Fed-heap small-write coalescing (`60cf468e`)

- Port the bounded small-write snapshot and batching idea into `crates/larp-gpu/src/heapfeed.rs` without importing upstream submission ownership wholesale.
- Preserve announcement-time snapshots and last-writer-wins order across threads. Never coalesce across `cards_own`; only bridge gaps that are safe to read from title memory.
- Add targeted tests for overlap order, adjacent writes, bounded gap/span budgets, card-owned gaps, scratch/metadata caps, allocation failure and retry, and concurrent `written` versus `send`.
- Benchmark only after those tests pass. Compare copy count, bytes uploaded, lock hold time, average FPS, and 1% low. Keep a disable switch for A/B and rollback.

### P2 — Pipeline first-use and residency stalls

- Map LarpCity drawn-pipeline persistence/residency changes to the local `crates/larp-pipeline` cache and Linux cache paths.
- Measure first traversal and a restart separately from warmed steady-state play. Bound persistent tracking memory and validate corrupt/stale cache recovery.
- Preserve local shader replacements, binding metadata, RADV/VKD3D-Proton compatibility, and the startup pipeline completion barrier.

### P3 — Streaming and memory pressure

- Review `fcf0591e` against local streamed-window ownership and add race tests before changing synchronization.
- Measure asset-load stalls and memory pressure with the existing diagnostics. Avoid longer-lived staging or shadow allocations unless captures show a benefit.
- Review DirectStorage worker scheduling against the Linux file-read and bounce-buffer path; do not port Windows runtime code.

### P4 — Stability and compatibility fixes

- Map `a57e5019` audio ownership/bounds changes to the local APU/audio graph and test lifetime, notification bounds, and concurrent access.
- Compare the AMD `6b5c936a` changes individually for Linux-relevant shader/compiler and save/input fixes. Preserve the local FSR and frame-generation implementations.
- Review `bf9ae05f` descriptor-table publication only after matching the local `tablefill` synchronization contract. Exercise zero-length writes and boundary/race cases.

## Landed in this synchronization

- Correctness ports: texture subresource bounds (`c9aa30a6`), AMD shader scalar destination validation (`a5d03aaf`), and bounded typed-view slack (`e9ff69c1`).
- Allocation reductions: `ObjectsTable` overlap-key scratch reuse (`ac496ca8`) and in-place copyback source deduplication (`92949ff6`).
- The matched run medians show no measurable performance change from the allocation reductions. They are retained as behavior-preserving reductions in transient allocation churn, not as FPS claims.

## Release gate

For each follow-up, require targeted unit/regression tests, the documented Nix build, three valid matched benchmark runs, and a source-level compatibility review. Keep a candidate only when it has a clear correctness/stability benefit or a repeatable performance benefit; otherwise revert it and record the result in `docs/perf-log.md`.
