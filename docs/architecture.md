# atto-source.zig architecture

Status: **scaffold** (2026-12-25). Nothing here is implemented beyond the fail-closed stub.

## Pipeline

```text
Atto MIR -> Zig lowering -> LLVM C API or QBE IL -> cross-compiled object -> link with freestanding OresVM runtime pieces
```

## What is shared, what is unique

| Layer | Source |
|---|---|
| Grammar and semantics | atto-spec (normative) |
| Portable core/alloc/std `.atto` | atto-common-source |
| Target profiles and capability limits | atto-target-profiles |
| Runtime root, scheduler, actor heaps (C ABI) | OresVM / ores-scheduler, consumed through the common native C ABI |
| Intermediate representation | A versioned Atto MIR interchange; until one is ratified, consume the typed linked IR contract (`atto-spec/language/typed-linked-ir-v1.md`) and record the exact schema version |
| **Unique to this repository** | Zig build system and cross toolchains; native code through the **LLVM C API** or textual **QBE** IL (Zig's internal ZIR/AIR are not stable third-party APIs and are not used). |

The long-term goal is that frontends and backends combine through the MIR interchange (for example an OCaml frontend with a GCC backend), so this repository should keep its frontend and backend halves separable.

## Milestones

0. M0 scaffold and fail-closed stub (this PR).
1. M1 scalar MIR subset to QBE IL; cross-compile for x86_64-linux, aarch64-linux, aarch64-macos.
2. M2 freestanding allocator and actor-heap arenas with explicit budgets; embedded profile from atto-target-profiles.
3. M3 LLVM C API path; differential tests against atto-source.qbe and atto-source.llvm.

## Risks and constraints

- Zig is pre-1.0 and its std/build APIs change; pin `minimum_zig_version` and update deliberately.
- Embedded profiles must reject unsupported actor features explicitly.

## Evidence rules

Each milestone is complete only with executed positive and negative fixtures recorded in atto-platform-conformance (exact head, toolchain, target, executed steps). Golden-file or host-only tests are useful but are not guest-execution evidence.
