# Upstream synchronization

## Revisions

- Working-tree baseline (LARP-AMD-Linux `main`): `20747c7033c1a0143038f0395a5ba150283abedc`.
- LARP-AMD baseline: `52b27468d8b3126c0d89d449e978b2af69a61d94` (4.5.1, 2026-12-06).
- Original LARP reviewed: `6410ff7e92b16179f995fc42708895a9ccb3909f` (`main`, 2026-12-07).
- AMD/LARP common history: `f20975613ed3574707bf72653392b5b70da2801a`.

The upstream AMD release refs and tags were fetched and reviewed alongside original LARP `main`, its AMD branches and release tags. The integration was performed on `dev`, with per-change commits and original upstream hashes retained in commit subjects or bodies where practical. The AMD source is the comparison baseline; the LARP-AMD-Linux changes over it were treated as Linux/Victory-xmem adaptations and preserved.

## Integrated

- XAsync race and lifetime fixes: `0a9cc063`, `0d5e92c0`, and `87e3ce90` close result/status TOCTOU and use-after-free windows, track queue work, and honor termination waits and delayed callback cancellation.
- GPU resource and synchronization fixes: `09f94395`, `13e71fe8`, `7d92e863`, `555f4531`, `1a285779`, `b217c7ea`, `3b064aeb`, and `ed3d31d0` improve allocator/query reuse, realloc statistics safety, sparse range arithmetic, fence waits, mapped-view lookup, descriptor heap cleanup, and shadow-pool memory bounds.
- Storage, input, and loader fixes: `21c1c03e`, `a9a94f50`, `56e98078`, `ba76d6f5`, `dee0d4fd`, and `a727d701` cover mip destination cleanup, staging fairness and bounded worker counts, input buffer reuse, crash metadata validation, and safe detour writes. DirectStorage staging accounting was adapted to this port's Linux-safe file-read bounce buffers and covered by tests.
- Audio flowgraph diagnostics from `f36f3702`, adapted to the local audio graph representation.
- AMD shader correctness from `1759379086d27a7fd1aa15919cb7beb994adac12` and `c17045ac3c877657240f628177018639455015fc`: prevent merging uniform and non-uniform heap indices while retaining same-kind reuse. Regression tests cover both cases.
- AMD multi-CCD behavior from `46f8f104`: symmetric equal-cache CCDs stay unbound by default; `LARP_CORES=ccd` opts into one sufficiently large CCD. Existing heterogeneous-cache placement remains intact.
- The RT-instance-table sorted cursor optimization (`d30dae38`) was applied from original LARP.
- RADV facial-animation correction from AMD-specific upstream commit `44b6a8dd4f5fefa45e09b46b59cd9b20d0b4fa31`: the `CS_FormulaOperation` replacement keeps the animation graph's first 4096 workspace words in group shared memory, avoiding stale typed-UAV reads between rounds. Its heap layout is compiled for both the normal 1M-slot and optional 2M-slot heaps; the matching replacement variant is selected at runtime.

## Linux and Victory-xmem adaptations

The existing Linux runner, Wine/Proton path, RADV/Vulkan dependencies, Victory-xmem memory and rendering hooks, settings, and launch procedures remain in place. Changes were adapted at source level where the Linux port diverges: local audio flowgraph state, local PlayStation pad types, Linux file-read staging buffers, and shader heap-index representation. No Windows-only or NVIDIA-only runtime dependency was added. `LARP_DSTORAGE_WORKERS` and `LARP_CORES` are documented in `docs/SETTINGS.md`.

## Reviewed but not integrated

- Shader compilation parallelism (`dc8fb7bd`) and several shader lowering changes: the local translator has extensive Victory-specific lowering changes and does not share the upstream architecture; importing the upstream implementation would replace those changes and could not be validated as an isolated improvement.
- Descriptor lock striping (`b6c013df`) and compact memory-copy indexing (`6686d241`): the relevant local descriptor and memory paths have diverged substantially; the upstream patch did not apply as a behavior-preserving change. Heap lifetime cleanup was independently adapted.
- Empty command-list submission fast path (`d9645637`) and presentation fast path (`58079994`): both depend on upstream command-list/host ownership and presentation architecture that differs materially from the local Linux/Victory implementation.
- Agility SDK PE parsing (`f30f2214`): applies to Windows SDK selection and has no corresponding Linux/Wine runtime path here.
- Broader audio/DSP/XMA scratch-buffer reuse (`99dfaf28`): the local audio implementation is substantially different; safely porting it requires audio-output and workload validation beyond the available unit tests.
- Experimental AMD frame-generation pacing/instrumentation changes were reviewed but not substituted for the local FSR/MLFG paths, which have different scheduling and presentation ownership.
- The rest of `44b6a8dd`'s lighting/water replacements and masked FP16 wave-sum lowering were not part of this Jason-face follow-up: the user-reported regression maps directly to `0aa7934094794dbf`, while the additional replacements alter separate rendering paths and require broader image validation. The facial shader's portable and wide descriptor layouts were retained.
- Upstream improvements already present in the AMD baseline, including the descriptor spin limit and FSR frame-generation version selection, were not duplicated.

These exclusions are architectural compatibility decisions, not claims that the upstream changes lack merit. They remain candidates for separate subsystem work with targeted Linux runtime validation.

## Build and tests

- Intended Linux development environment: `nix-shell -I nixpkgs=channel:nixos-unstable`; project build targets the source-only Windows binary used by the Linux Wine launcher.
- Full `./build.sh` release build: passed on `dev` after synchronization.
- HLE library tests: 85 passed, 0 failed, 3 ignored.
- GPU library tests under Wine/RADV on AMD Radeon RX 7800 XT: 19 passed, 0 failed, 2 ignored. AMD Radeon(TM) Graphics was also enumerated by Vulkan.
- Shader library tests: 2 passed, 0 failed.
- Ignored tests require attached PlayStation hardware or a private populated shader cache/timing setup.
- Jason facial-animation follow-up: the full `./build.sh` release build passed in the documented Nix shell; the GPU library tests passed again (19 passed, 0 failed, 2 ignored), and DXC successfully compiled the new shader for both 1M and 2M descriptor heaps. Runtime image validation remains for the user; no benchmark was run for this visual fix.

## Runtime benchmarks and remaining validation

Six valid three-minute ray-tracing-enabled runs were completed on the same machine, with frame generation off, FSR quality at 4K output, `KEEP_FREE=4096`, and `VICTORY_BENCH_ROUTE=drive`. Each route sample records 150 seconds after its 30-second route warm-up. Hardware/software: Ryzen 5 7600, Radeon RX 7800 XT (RADV 26.3.1), NixOS 26.05, kernel 7.3.5-cachyos. The `drive` route is explicitly experimental: its AI may take varying paths, so these results are indicative rather than a fixed-scene performance claim.

| Branch | Average FPS, runs | Median | 1% low, runs | Median |
|---|---:|---:|---:|---:|
| LARP-AMD-Linux baseline (`20747c70`) | 25.1, 25.9, 25.3 | 25.3 | 14.7, 16.0, 15.5 | 15.5 |
| `dev` (source head `1572c47b`) | 25.6, 25.7, 25.3 | 25.6 | 16.3, 16.1, 15.8 | 16.1 |

The observed median difference is +1.2% average FPS and +3.9% 1% low for `dev`. Given the experimental route's path variation and the small sample, this does not establish a repeatable performance gain. `downtown` did not find ground at its start coordinate on this setup. Some `drive` attempts also hit the route's 60-second terrain-load timeout; only runs whose report says `route_status=ran` are included above. Detailed per-run reports are in ignored local paths `local/benchmark/20261207-183828-rt`, `local/benchmark/20261207-184300-rt`, `local/benchmark/20261207-185033-rt`, `local/benchmark/20261207-190256-rt`, `local/benchmark/20261207-190720-rt`, and `local/benchmark/20261207-191405-rt`.

Runtime confidence still depends on repeatable fixed-scene measurements and gameplay checks for image correctness, storage streaming, audio, and frame-generation pacing on this AMD/Linux setup.

## ReVictory-RDNA3 synchronization

- ReVictory source reviewed: `6caee830fa5e2fa686f452375947efe51a81b23a` (`revictory/main`, README identifies its engine base as LARP v1.1.6).
- Integrated candidate: `53bfedf9` on `dev`, based on LARP-AMD-Linux `main` commit `eac6763d`.
- The README's main measured changes were mapped to their actual ReVictory/LARP commits before porting. Pipeline retention and warm-start improvements (`c7325fa0`, LARP `8c4dd45c`/`fa4c25ab`), memory commit headroom and pipeline brake (`c7325fa0`), empty-list submission (`4af9fa6b`, LARP `f4643bdc`), and the follow-up present correctness fix (`7fa3d9b9`) are integrated in `ef91d8fb`, `710ea6af`, `7a7feb50`, and `eadb740a` respectively.
- Related performance and stability adaptations: copy planning, descriptor fast paths, and streaming lock/scratch reductions (`f96cde3c`, `29228866`, `10c22db6`, `a2b7d9a1`); placed-texture CPU read fixes (`a4235ce8`, `ff8461c9`); Wine worker stack and hot-guard configuration (`385b9006`, `b88b9210`); per-present timing diagnostics (`aa1e9ab2`); and audio mixer unlock safety (`53bfedf9`). The LARP-AMD moving main has an equivalent audio fix (`96dac891`), but it was absent from the pinned baseline used by this fork.
- FSR selection was already supported locally. ReVictory's launcher, Windows setup/page-file UI, bundled Windows/NVIDIA runtime, and cheat overlay were excluded from the Linux runtime. Its experiments that worsened frame pacing or lowered performance (skipping draws and background pipeline construction) were not ported. The NVIDIA-oriented no-sparse default was also excluded to preserve AMD behavior.
- Victory-xmem, Wine/Proton, RADV, Linux dependencies, configuration, and build/launch scripts remain the runtime environment. AMD capability behavior stays enabled; no mandatory NVIDIA or Windows-only runtime dependency was introduced.

### ReVictory candidate build and benchmarks

The full `./build.sh` release build passed in the documented Nix shell at `53bfedf9`. Three valid three-minute RT runs were then completed on `dev`; each used the `drive` route, and each report has `route_status=ran`. Settings and hardware were the same as the prior comparison above: RT on, frame generation off, FSR Quality at 2560x1440 render / 3840x2160 output, `KEEP_FREE=4096`; Ryzen 5 7600, Radeon RX 7800 XT, RADV 26.3.1, NixOS 26.05, kernel 7.3.5-cachyos, 30 GB RAM. Each recorded 150 seconds after 30 seconds of route warm-up.

| `dev` run | Average FPS | 1% low | Valid route report |
|---|---:|---:|---|
| `20261207-215443-rt` | 25.7 | 17.1 | `route_status=ran` |
| `20261207-215851-rt` | 26.1 | 16.6 | `route_status=ran` |
| `20261207-220826-rt` | 25.9 | 16.8 | `route_status=ran` |

The median is 25.9 average FPS and 16.8 FPS 1% low, versus the existing `main` baseline medians of 25.3 and 15.5. That is +2.4% and +8.4% in this small sample. The drive route is AI-driven and varies; these results do not prove a repeatable gain or guarantee performance on other systems. Two additional attempts were excluded because the route ground failed to load; the benchmark reports marked them `failed_after_setup`. Reports for the three included runs are in ignored local paths listed above and `local/benchmark/20261207-215443-rt`, `local/benchmark/20261207-215851-rt`, and `local/benchmark/20261207-220826-rt`.

The game's library tests include the new audio unlock regression test, which passed. The broader game library suite still has one unrelated host-font glyph assertion failure (`prompts::font::tests::the_host_font_outlines_every_label_character_within_its_advance`); rerunning with only that test excluded passes the other 60 tests. That test was not disabled or changed. Runtime visual correctness, long-session stability, and repeatability of frame-time improvements still need user gameplay validation on this AMD/Linux setup.

## CPU optimization pass on the accepted ReVictory candidate

- Working branch: `dev`, starting at accepted LARP-AMD-Linux `main` commit
  `29a179c91ff0bb64724c88745c64f177008b6922`; current candidate commit is
  `25309066`.
- Original LARP reviewed: `bf4bcefcaa892c4966ddc4e6b78c6f7585d8bb08`.
- LARP-AMD known source baseline: `52b27468d8b3126c0d89d449e978b2af69a61d94`;
  fetched current AMD `main`: `122dec1d`.
- ReVictory reviewed: `6caee830fa5e2fa686f452375947efe51a81b23a`.

Integrated runtime CPU changes, with source commit references retained in commit
subjects:

- Original LARP `5c43fe66`: bit-exact deduplication of repeated graphics state,
  batched barrier tracking, and larger thread-local recording caches. Kept the
  existing AMD heap/state behavior and made the heap-cleanup tests use this
  fork's `HostHeap` API.
- Original LARP `feb3edc1`: mimalloc as the Rust global allocator, with the
  diagnostics `Counting` wrapper composed around it. This applies to the LARP
  process allocations (including Rust-backed xmem allocation), not the title's
  CRT or driver allocators.
- Original LARP `0db921c3`, `e81f3a05`, `419f724a`, `78e65bc0`, and `0e17413b`:
  lock-free/read-fast paths for GPU resource bounds, finals and private object
  data; less queue rescanning; and reuse of frame intervals.
- Original LARP `3bf768cf` and `fbe7875b`: write only changed root-constant
  spans and compact joined resource ranges in place.
- Original LARP experimental agent change `93df351c`: reuse scratch storage
  for card-range processing. Adapted as `9a4e037c`.
- The benchmark route fix `25309066` removes the 60-second drive-route ground
  wait. It requests collision and tries the ground query once, then starts at
  `z=0` when the game cannot answer. This is test-route behavior, not a game
  runtime optimization.

The shader translator optimization `dc8fb7bd` was reviewed but not ported in
this pass. Its hot-path implementation overlaps extensively with AMD-edited
translator logic (the lowering file has substantial line-level divergence),
and its measured gains are shader-catalog translation time rather than steady
frame CPU time. Replacing the subsystem without per-shader output equivalence
validation would risk AMD shader behavior. Original LARP's untouched-list
submission optimization `d9645637` was also not duplicated: LARP-AMD already
skips empty command lists via `LARP_SKIP_EMPTY_LISTS`, with different barrier
and timestamp handling. Experimental large-scale queue/descriptor lock-free
rewrites were left out because they depend on upstream ownership structures
not present in this fork.

The Linux release build passed before the final route-start-only adjustment.
GPU library tests passed (49 passed, 6 ignored); loader library tests passed
(20 passed). No i7-9700 was available to validate the reported 20 ms CPU frame.

The user stopped the new comparison while the drive route was waiting for
terrain. Two valid accepted-main runs completed (`route_status=ran`):
`20261207-224207-rt` at 25.8 average / 17.1 1% low and
`20261207-224630-rt` at 25.6 / 14.1. The two-run median is 25.7 / 15.6.
These are only partial baseline data; no CPU-candidate benchmarks were
completed, so there is no measured candidate gain or stability result. The
three-run-per-branch comparison remains incomplete. The route no longer blocks
on terrain in the latest `dev` commit, but this fix has not been runtime-tested.
At the time of this 2026-12-07 entry the candidate remained on `dev`; the later 2026-12-10 promotion and benchmark comparison are recorded below.

## 2026-12-10 upstream refresh on `dev`

### Branch state and reviewed history

- Project production `main` (`oDEVU/larp-amd-linux`): `1e30ed5c24624cbc00c56ed09afb7c645024a0b9`. It was fetched from GitHub and fast-forwarded into `dev`; the fetched project `dev` remains at `61240fab2d0dbadd0e8727c90b9f777c58f4218f`.
- Original LARP fetched `main`: `c9aa30a6`; common ancestor with this checkout: `65` local-only commits and `985` upstream-only commits by graph count.
- LARP-AMD fetched `main`: `6b5c936a` (amd-4.6.1 merge; baseline release remains `52b27468`). ReVictory-RDNA3 fetched `main`: `d05a2a25`.
- The history and path logs were screened for GPU resource/layout, descriptor/table fill, shader IR, streaming, RT, pipeline, audio, XAsync, input, and persistence changes. Full implementation diffs were examined for the three integrated changes below and the higher-risk candidates recorded here; the 985 upstream-only commits were not each individually diff-reviewed.

### Integrated in this refresh

| Original commit | Area | Port and expected effect | Local status / validation |
|---|---|---|---|
| `c9aa30a6` | GPU resource state | Clamp texture subresource range ends with saturating arithmetic, reject empty/out-of-range ranges and invalid shape products, and collapse complete ranges safely. This prevents overflow or invalid layout bookkeeping from generating incorrect barriers. | Adapted in `crates/larp-gpu/src/resource.rs`; 3 regression tests. GPU suite passed. |
| `a5d03aaf` | AMD shader translator | Reject scalar destination codes 128–255 outside the translator's scalar ALU moves that represent compiler-parked values. This avoids accepting invalid register writes or indexing beyond the translator's parked-scalar map. | Adapted in `crates/larp-shader/src/ir.rs`; boundary test covers 127, 128, 255, and parked move allowance. Shader suite passed. |
| `e9ff69c1` | Descriptor views / rendering correctness | Allow a 4 KiB overrun for non-raw buffer views, then clamp the resulting element count to the actual host backing copy. This preserves the title's ray-tile producer/consumer behavior when its typed view is undersized. | Adapted in `crates/larp-gpu/src/descriptor/host.rs`; bounds test covers the 7200-entry R32 list and confirms the backing-copy cap. GPU suite passed. |
| `ac496ca8` | GPU buffer-object range churn | Reuse the `BTreeMap` overlap-key scratch vector during object replacement/removal, avoiding repeated key-vector allocations under the table lock. Scratch capacity is capped at 4,096 entries to avoid retaining an exceptional allocation. | Adapted in `crates/larp-gpu/src/bufobj.rs`; regression test checks reuse across removal and replacement. GPU suite passed. |
| `92949ff6` | Copyback source deduplication | Walk the kept source list in place and skip prior occurrences of the same allocation, removing a temporary `Vec` from copyback submission. | Adapted in `crates/larp-gpu/src/copyback.rs`; pointer-identity test passed. GPU suite passed. |

The upstream-described visual symptom for `e9ff69c1` is stale fog/cloud tiles during camera movement. This checkout has not been run with the game to confirm the visual result. None of these correctness fixes has a measured FPS claim.

### Candidate inventory: reviewed, present, or deferred

The ordered follow-up work, benchmark gates, and focused test requirements are in [`docs/UPSTREAM_PERF_PLAN.md`](docs/UPSTREAM_PERF_PLAN.md).

| Original upstream candidate | Subsystem / expected benefit | Decision for this Linux port |
|---|---|---|
| `60cf468e` | Coalesce small fed-heap writes to reduce upload/copy submission overhead. | Still deferred. The upstream implementation adds a bounded scratch/coalescing scheduler and alters overlap ordering, staging, and CPU-readable gap handling. The local feed has extra Linux diagnostics and different submission ownership. A port needs tests for last-writer ordering, `cards_own` gaps, allocation failure/retry, and send/submit races before runtime benchmarking. |
| `bf9ae05f` | Descriptor-table write bounds and Release/Acquire publication. | Deferred pending a line-by-line mapping to local `tablefill`; the upstream change adds persistent-table write generations and concurrency semantics, so a mechanical transplant is unsafe. |
| `fcf0591e` | Synchronize streaming window snapshots against torn reads. | Deferred pending proof that the local `streamed` window ownership and locking contract match; this touches concurrent memory shared with title code. |
| `a57e5019` | Retain APU heap blocks and bound audio step/notification writes. | Deferred for a local audio-graph/APU mapping and targeted lifetime tests. The audio implementation differs from upstream and the commit changes ownership. |
| `d4592b39`, `e40a9ebf`, `45a1509f` | XAsync, descriptor backing-resource, and DirectStorage file lifetime fixes. | Candidate fixes are high value, but each changes object ownership and completion ordering. Existing local XAsync/DirectStorage lifetime fixes and tests cover related cases; these commits require focused comparison against those implementations before adding another ownership layer. |
| `06f513b8`, `86ae4598`, `7d8c67e1` | RT queue ordering, update compatibility, and barriers. | Deferred for explicit local queue/resource transition analysis plus AMD runtime validation; incorrect fences can corrupt GPU results. |
| `8f49177b` | Sample commit headroom on guarded pipeline completions. | Already represented by the local commit-headroom cleanup and pipeline brake described above; no duplicate port. |
| AMD `6b5c936a` merge | FSR frame-generation flicker, tile mapping race, ultrawide, XeSS frame generation, save behavior, input, and Linux fixes. | No wholesale merge. FSR scheduling and frame generation are locally adapted; XeSS and other Windows launcher/runtime pieces are not part of this Linux runtime. Save/input fixes remain candidates for per-subsystem diff review. |
| ReVictory `d05a2a25` | RDNA performance and pipeline work. | README benchmark claim is not itself a patch. Its source history must be mapped commit-by-commit against the already-integrated ReVictory code; no new ReVictory runtime change was inferred from the README. |

The target repository's production branch is `larp-linux/main`; its local working alias is `larp-amd-linux-published` because local `main` tracks the unrelated original LARP upstream. On 2026-12-10, `dev` was merged into the production branch as `dd19b4b2`. The pre-existing `run.sh` DLSS/Streamline path edit was preserved and committed with the benchmark selector changes. The user authorized pushing the target repository's `dev` and `main` refs; unrelated upstream remotes are not targets.

### Validation for this refresh

- `PKG=larp-gpu JOBS=4 ./build.sh test --lib` in the documented Nix shell: 60 passed, 0 failed, 6 ignored. The tests enumerated Radeon RX 7800 XT and Radeon integrated graphics on RADV 26.3.1.
- `PKG=larp-shader JOBS=4 ./build.sh test --lib`: 3 passed, 0 failed.
- `PKG=larp-hle JOBS=4 ./build.sh test --lib`: 85 passed, 0 failed, 3 ignored.
- `JOBS=4 ./build.sh`: passed. Existing warnings remain for loader dead code, an FSR version descriptor assignment, PlayStation input imports/functions, and a couple of app fields/functions.
- `git diff --check`: passed.
- Three game benchmark runs were completed after the source refresh; they establish a 1440p runtime snapshot, not a before/after improvement from the source fixes. No save/load or visual comparison was performed.
- Benchmark setup: RT on, Downtown route, 2560x1440 output, LARP FSR quality at 0.667 (1712x960 render), application frame generation off, and the CLI set `LSFGVK_PROFILE=` and `LSFG_PROCESS=`. Benchmark mode clears both selectors and sets the LSFG disable flags. Hardware/software: Ryzen 5 7600, RX 7800 XT, RADV 26.3.1, system Wine 11.23, NixOS 26.05, kernel 7.3.5-cachyos. The first 30 s of the route were excluded; each report contains 150 measured seconds.

| Run | Average FPS | 1% low | Frames | Route status |
|---|---:|---:|---:|---|
| `20261210-143645-rt` | 30.7 | 21.7 | 4607 | ran |
| `20261210-144219-rt` | 31.7 | 22.4 | 4750 | ran |
| `20261210-144629-rt` | 31.2 | 22.7 | 4675 | ran |

Median: **31.2 average FPS**, **22.4 FPS 1% low**. These differ from the historical 4K `drive` route in output resolution and route, so the two sets are not directly comparable and the new figures do not demonstrate a gain from this refresh. The `drive` attempt `20261210-143231-rt` was interrupted before a route/capture; the 4K Downtown attempt `20261210-143330-rt` was also stopped before capture when the requested 1440p output was clarified. They have no valid stats and are excluded. The first completed capture logged a PulseAudio `mainloop_io_free` assertion after the benchmark reported `done, closing`; the other two completed without that message. The samples are retained with this shutdown issue noted, not treated as an FPS improvement.

### Production `main` comparison and deferred CPU allocation candidates

Three matched 3-minute RT Downtown runs were taken on production `main` (`1e30ed5c`) and on `dev` after adapting `ac496ca8` and `92949ff6`. All six used 2560×1440 output, FSR quality at 0.667 (1712×960 render), application frame generation off, and disabled LSFG-vk selectors; all reports say `route_status=ran` and record 150 measured seconds after 30 seconds of route warm-up. The `run.conf` `LSFGVK_PROFILE="victory"` value was overridden by the benchmark launcher; logs show `frame_generation=off` and reports list no frame generation. Main's old report template incorrectly says 4K in its heading, but its runtime log and settings confirm 2560×1440.

| Tree / run | Average FPS | 1% low | Frames |
|---|---:|---:|---:|
| `main` `20261210-151935-rt` | 31.1 | 23.4 | 4660 |
| `main` `20261210-152348-rt` | 31.4 | 23.0 | 4710 |
| `main` `20261210-152801-rt` | 31.3 | 23.3 | 4691 |
| `dev` `20261210-153716-rt` | 31.6 | 23.0 | 4740 |
| `dev` `20261210-154328-rt` | 31.3 | 23.4 | 4694 |
| `dev` `20261210-154739-rt` | 31.1 | 23.1 | 4673 |

Median is **31.3 / 23.3 FPS** on `main` and **31.3 / 23.1 FPS** on `dev` (average / 1% low). The allocation reductions do not establish an FPS improvement; the difference is within route and scene variation. They preserve the behavior and reduce transient allocation churn. The target of 30 FPS 1% low remains unmet. No PresentMon frame-time capture or per-run CPU/GPU utilization trace was available. Detailed stats and logs are in ignored `local/benchmark/20261210-{151935,152348,152801,153716,154328,154739}-rt/` and `local/run/play-20261210-{151935,152348,152801,153716,154328,154739}.log`.

The production `main` comparison took a clean 7m16s Nix build because its shader replacement target was isolated. The first `dev` launch took roughly three minutes to rebuild and warm its pipeline cache; subsequent launches reused it. Benchmark sampling started only after the logs reported `timed capture started`.
