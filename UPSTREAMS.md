# Upstream sources

This repository is a source snapshot that combines and adapts two GPL-licensed
projects:

- [LARP-AMD](https://github.com/iceboerg00/larp-amd), version 4.5.1, commit
  `52b27468d8b3126c0d89d449e978b2af69a61d94`. The in-tree `apps/larp`,
  `crates/larp-*`, and `shaders/replace` are derived from this source. The Linux
  launcher/build integration and subsequent local frame-generation pacing and
  reporting changes are adaptations for this project.
- [VIctory-xmem](https://github.com/lobomfz/VIctory-xmem), including its Linux
  RADV/vkd3d-proton work, benchmark path, setup scripts, and retained runtime
  changes. This checkout also incorporates upstream xmem history through the
  merge at `2c6501e1`, followed by local changes on the integration branch.

The upstream projects and their contributors retain their respective
copyrights. This project is distributed under GPL-3.0-or-later; see
`LICENSE`. Third-party notices for specific components are in
`THIRD-PARTY.md` and in the component directories.

For the 2026-12-10 source review, the fetched refs were original LARP `main`
`c9aa30a6`, LARP-AMD `main` `6b5c936a` (amd-4.6.1 merge), ReVictory-RDNA3
`main` `d05a2a25`, and this project's production `main` `1e30ed5c`. The
selected upstream fixes ported from that review, plus reviewed/deferred
candidates and the limits of the history audit, are recorded in
[`UPSTREAM_SYNC.md`](UPSTREAM_SYNC.md).

The `shaders/replace` directory contains source HLSL rewrites and binding
metadata. Compiled DXIL, game files, game saves, SDK binaries, and driver DLLs
are not included.
