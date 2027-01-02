# atto-source.zig

> **AI agent instructions (organization-wide):** Before working on code, issues, or pull requests, read and follow the [organization `AGENTS.md`](https://github.com/atto-lang/.github/blob/main/AGENTS.md) and this repository's [`AGENTS.md`](AGENTS.md).

AttoLang Zig systems and embedded compiler.

## Design role

**Systems, embedded and cross-compilation.** A compiler and runtime path for bare-metal, embedded, AttoOS and small static executables, using Zig's explicit allocation, cross-compilation and first-class C ABI.

- **Implementation language:** Zig
- **Toolkit:** Zig build system and cross toolchains; native code through the **LLVM C API** or textual **QBE** IL (Zig's internal ZIR/AIR are not stable third-party APIs and are not used).
- **Driver binary:** `attoc-zig`

```text
Atto MIR -> Zig lowering -> LLVM C API or QBE IL -> cross-compiled object -> link with freestanding OresVM runtime pieces
```

This compiler is one of several independent `atto-source.*` implementations. Its value is that it is built on a **different toolkit** from the existing Java, Rust, LLVM, .NET, Cranelift, WASM and Forge compilers, so disagreements between implementations expose specification gaps and compiler bugs. See [`docs/architecture.md`](docs/architecture.md).

## Shared contracts (non-negotiable)

- **One language.** [atto-spec](https://github.com/atto-lang/atto-spec) defines observable semantics. Selecting this compiler must not change ownership, actor isolation, effects, suspension, failure or numeric behaviour. Unsupported constructs are **rejected with a diagnostic** (`ATTO-E-CAPABILITY-UNSUPPORTED` / `ATTO-E-BACKEND-*`), never emulated with weaker semantics.
- **Full AOT, zero guest GC.** The implementation language of this compiler may have its own runtime or GC; that runs only at compile time. Compiled guests link no tracing GC, interpreter or JIT in sealed AOT profiles.
- **Actors and continuations.** Actor-native execution, isolated actor heaps, stackless continuations, single-threaded and multithreaded parity, and the common native C ABI with the OresVM runtime root are required before any guest-execution claim.
- **Portable sources.** Core, alloc and std APIs come from [atto-common-source](https://github.com/atto-lang/atto-common-source); target constraints from [atto-target-profiles](https://github.com/atto-lang/atto-target-profiles). Do not fork them here.
- **Evidence.** Positive and negative guest results go to [atto-platform-conformance](https://github.com/atto-lang/atto-platform-conformance) and [atto-compilers-parity-testing](https://github.com/atto-lang/atto-compilers-parity-testing) as `passed`, `failed`, `unsupported` or `not executed`, with exact head, toolchain, target and nonzero executed steps. Host-only, parser-only and zero-step CI are NOT_EXECUTED.
- **Tooling.** Diagnostics follow [portable compiler diagnostics](https://github.com/atto-lang/atto-spec/blob/main/language/compiler-diagnostics-v1.md) and the structured `--diagnostics-v1/v2` transport. Editor support goes through the semantic provider interface proposed in [atto-spec#1062](https://github.com/atto-lang/atto-spec/pull/1062), not a second parser.
- **Naming.** Callables are `snake_case`, types `UpperCamelCase`. Source files use `.atto`.

## Current status

**Default build.** The `attoc-zig` stub prints its version and **refuses every compilation request** with exit code 2 and an `ATTO-E-CAPABILITY-UNSUPPORTED` message on stderr, so nothing can mistake it for a working compiler. Built and smoke-tested locally on macOS on 2026-12-25 with Zig 0.17.1; CI runs the same build and smoke test on Ubuntu (`.github/workflows/ci.yml`).

Capability state lives in [`atto-capabilities.json`](atto-capabilities.json): every feature is `not_executed`, certification `NOT_CERTIFIED`.

## Hosted archive session preview

An explicit Linux x86-64 build accepts only the straight-line archive-session-v1
profile. The checker from a trusted atto-source.llvm checkout validates source,
handle ownership and grant arguments at compile time. There is no general
Atto frontend here. Keep the checker, launcher and host grants out of tenant
VMs. Use a fresh build tree and absolute paths for LLVM and SOURCE.

```sh
set -e
OBJ="$PWD/session.o"
c++ -std=c++17 -DATTO_SESSION_LIBRARY -I"$LLVM/src/main/cpp" \
  -c "$LLVM/native-deps/session-check.cpp" -o "$OBJ"
zig build -Dsession-object="$OBJ" -Dsession-runtime="$(g++ -print-file-name=libstdc++.so)" -Dsession-unwind="$(g++ -print-file-name=libgcc_s.so.1)"
ln -s zig-out/bin/attoc-zig driver
./driver --native-session-v1 regular archive_store session_blocking "$HASH" "$SOURCE" > guest.zig
zig build-obj -O ReleaseSmall -fPIC -femit-bin=guest.o guest.zig
cc guest.o "$LLVM/native-deps/launch.c" -o guest
```

On a memory-constrained builder, the following direct driver build skips
compilation of the Zig build runner. Use it in place of the zig build and
symlink steps above with the same trusted OBJ. Use a fresh output path.

```sh
printf 'pub const session = true;\n' > session-options.zig
zig build-exe -j1 -lc "$OBJ" "$(g++ -print-file-name=libstdc++.so)" \
  "$(g++ -print-file-name=libgcc_s.so.1)" --dep features \
  -Mroot=src/main.zig -Mfeatures=session-options.zig -femit-bin=driver
```

HASH is the host-approved SHA-256 of the installed archive_store image.
Use the shared atto-platform-conformance/native-session-v1 harness for the
worker setup, denial checks and actual SQLite round trips. The compiler
object is a host tool. The guest links only the C launcher.

## Build and smoke test

```sh
zig build && ./tests/smoke.sh zig-out/bin/attoc-zig
```

## Roadmap (intent, not feature support)

- M0 scaffold and fail-closed stub (this PR).
- M1 scalar MIR subset to QBE IL; cross-compile for x86_64-linux, aarch64-linux, aarch64-macos.
- M2 freestanding allocator and actor-heap arenas with explicit budgets; embedded profile from atto-target-profiles.
- M3 LLVM C API path; differential tests against atto-source.qbe and atto-source.llvm.

## Locked byte-returning native imports

Use a trusted regular Linux host and the matching atto-source.llvm
checkout. LLVM, SOURCE and all runtime paths must be absolute. HASH is
the operator-approved lowercase SHA-256. The compiler checks one import
and one return of a Bytes call. Never provide this driver to a tenant VM.

```sh
set -eu
c++ -std=c++17 -fPIC -DATTO_BUFFER_LIBRARY -I"$LLVM/src/main/cpp" \
  -c "$LLVM/native-deps/buffer-check.cpp" -o buffer.o
zig build -Dbuffer-object="$PWD/buffer.o" -Dsession-runtime="$(g++ -print-file-name=libstdc++.so)" \
  -Dsession-unwind="$(g++ -print-file-name=libgcc_s.so.1)"
zig-out/bin/attoc-zig --native-dep-v1 regular reverse reverse_blocking "$HASH" "$SOURCE" 'bytes->bytes' > guest.zig
zig build-obj -O ReleaseSmall -fPIC -femit-bin=guest.o guest.zig
cc guest.o "$LLVM/native-deps/launch.c" -o guest
./guest regular reverse reverse_blocking "$HASH" "$MANAGER" "$MANIFEST" \
  "$HELPER" "$STORE" "$LOCK" "$LENGTH" < input.bin > frame.bin
```

The trusted host supplies the ABI 1.2 lock, a private working directory,
a deadline and exactly LENGTH bytes through EOF. Require exit zero, then
one little-endian unsigned 32-bit length of at most 1048576 followed by
exactly that many bytes. The shared launcher rechecks the grant and
replaces the guest process with the manager. See
atto-platform-conformance/native-buffer-v1 for both C and C++ fixtures.
