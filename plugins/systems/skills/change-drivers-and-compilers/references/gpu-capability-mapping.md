# Mapping what a legacy or fixed-function GPU can compute

Opcode tables, register and cache limits, pipeline counts, format precision and raster-to-compute mappings, extracted from
driver source and hardware documents with every row cited. The GPU register, display-path, option-ROM and runtime-monitor
tools are rows of [tool-inventory.md](tool-inventory.md).

When the task is to figure out what a fixed-function or legacy GPU can actually
*compute* -- which IR opcodes the compiler exposes, which hardware ALU op
encodings they map to, what the format-conversion path can carry, which caches
or buffer registers can be repurposed, how many pipes the SIMD has -- do it
mechanically with the tool stack below, not by reading files one by one.
The corpus regenerates when the source moves; every row cites a primary source.

## Tooling

Route every symbol, xref, call-tree, structural-search, static-analysis,
disassembly, and dynamic-tracing question through `analyze-source-code`, which
owns the tool routing table and the host inventory. Two rules bind here:

- grep and read are fallbacks, never the primary index. A result reachable only
  by reading files one at a time has not been decomposed.
- Every symbol cites how it was found -- `(global -rx FUNC)`,
  `(cflow --main=FUNC)`, `(ast-grep -p PATTERN)`, `(lizard FILE.c)`. The
  citation is what lets the corpus regenerate when the source moves.

## The mechanical-extraction pattern

A driver's IR opcode table and its hardware ALU op encodings are the
authoritative ISA description. Turn them into a `.tsv` corpus with a small
Python extractor so the decomposition is reproducible and regenerates with the
source.

- The IR opcode table is usually a C struct-initializer array
  (`opcodes[X] = { {.Opcode=..., .Name="ADD", .NumSrcRegs=2, ...}, ... };`).
  Brace-depth-parse from the `=` past balancing braces -- the array's closing
  brace is often fused to the last entry (`}};`) so a line-anchored regex misses
  it. For each entry, `re.findall(r'\.(\w+)\s*=\s*([^,\n]+)', block)` and treat
  any absent field as zero-initialized.
- The hardware ALU op encodings are typically `#define MACRO (N << S)`-shaped
  defines in a register header. Mesa and similar trees indent nested defines
  (`#       define MACRO ...`), so the regex needs `^#\s*define\s+...`.
- Output a `.tsv` with one row per opcode + metadata; commit the extractor and
  the `.tsv` together. The extractor IS the proof that the corpus is mechanical.
- Use `ast-grep` or `semgrep` to find the table site first, then extract with
  Python. Use `tree-sitter parse` to sanity-check the extractor against the
  actual parse tree.

## Analysis workflow

1. **Orient**: `scc --by-file DIR` for scale; `ctags`/`global -x` for symbol map.
2. **Call tree**: `cflow --depth=4 --main=ENTRY FILE.c` before reading code.
3. **Pattern search**: `semgrep` or `weggli` for API usage across the tree.
4. **Complexity gate**: `lizard FILE.c` before proposing changes to hot functions.
5. **Data flow**: `joern` or `infer` for taint / null-deref before silicon probes.
6. **Binary RE**: `r2 -A` + `radiff2` for shader binary differences.
7. **Dynamic**: `bpftrace` / `frida-trace` for live DRM/ioctl observation (both need tracing privilege: take it on the operator's word).
8. **Fuzz gate** (optional): `honggfuzz` or `afl++` on a driver entry harness.

Grep, Read, and shell one-liners are valid for spot checks and confirmed paths;
they are NOT valid as the primary discovery mechanism. Every new find must cite
the tool that produced it.

## What a substrate decomposition records

For a target GPU's compute surface:

1. **ALU op set** (RGB + alpha pipes for vector-and-scalar VLIW; verbs like MAD,
   DP3, DP4, MIN, MAX, CND, CMP, FRC, transcendentals EX2/LG2/RCP/RSQ).
2. **Output operations** that are not ALU ops but provide compute primitives:
   blend modes (ADD/MIN/MAX/SUB as atomic reductions), ROP bitwise ops, stencil
   counters, occlusion query reductions (per-pipe sums), MRT (parallel scatter).
3. **Numeric envelope of the ALU** (the integer-exact ceiling, the exponent
   range, no-denormal / saturate-on-overflow behavior). Derive the Q-format
   bit budget: a Qm.f fits a single register iff `m + f <= integer_exact_bits`.
   For wider data, multi-limb: `add(w)`-safe iff `2*(2^w - 1) + carry <= ceiling`;
   single partial product exact iff `(2^w - 1)^2 <= ceiling`; column accumulation
   of `L` partials exact iff `L * (2^w - 1)^2 <= ceiling`. Verify each algorithm
   with a small numpy reproducer that asserts every intermediate stays in range.
4. **Caches and buffers** that can carry compute data: constant store size,
   temp register count, texture-cache partition modes, color-cache flush points,
   any scratch / GART path. State explicitly which are repurposable.
5. **Pipes** (raster-SIMD width). Often fixed; not reconfigurable.
6. **Format support** (which texture / RT formats are both sampler-renderable
   and bit-exact through the round-trip through the ALU). For an FP24-class
   ALU the universal-container theorem: any `floatN(e<=7, m<=mantissa)` is
   exactly carried; the `e=8` family (BF16/TF32/FP32) is the exponent wall.
7. **The ComputeGrid-to-RasterGrid functor** (when emulating compute on a
   rasterizer): grid `(gx, gy, gz)` -> linear `n` -> 2D fragment coord; binding
   the input buffer as a texture (driver may forbid PIPE_BUFFER as sampler view,
   forcing a wrap to PIPE_TEXTURE_2D), the output as a render target; the
   coord-to-index map in the fragment NIR; the readback (texture -> buffer copy).

## Hand-off

The output of a decomposition is: the `.tsv` corpus, the extractor, a
finding/doc that lists the verbs (with the hardware-confirmed vs
register-grounded distinction and the falsification criterion for each
unconfirmed one), the Q-budget + multi-limb scripts, and any `bpftrace` /
`frida-trace` scripts used for dynamic confirmation. The next stage (an
executor that lowers a kernel onto the substrate) builds against those.
