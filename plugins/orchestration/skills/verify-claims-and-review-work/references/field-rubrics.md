# field-rubrics

Per-field rigor standards and canonical sins. Load the rubric(s) for the
field(s) detected in the artifact-and-field step of SKILL.md. Each "canonical
sin" is a grounded finding waiting to happen: cite the named principle, not a vibe. If a claimed sin is not actually
present in the artifact, do not invent it -- the cardinal rule overrides the urge
to use the whole list.

## Deterministic tools by field (run before reasoning)

These find mechanical defects for zero model tokens. Run what is installed, skip
what is not, bound the output, attribute each finding to the tool. A clean run
is a SOUND affirmation. Spend reasoning only on what these cannot catch.

| Field / language | Tools |
|---|---|
| C / C++ | `cc -Wall -Wextra -Werror` (add `-Wconversion -Wshadow`), `clang-tidy`, `cppcheck`, `clang --analyze` / `scan-build`; ASan / UBSan / TSan at runtime; kernel: `sparse`, `smatch`, `coccinelle` |
| Python | `ruff` (lint + isort + pyupgrade), `mypy` or `pyright` (types), `bandit` (security), `vulture` (dead code) |
| Rust | `cargo clippy -- -D warnings`, `cargo fmt --check`, `cargo-audit` / `cargo-deny`, `miri` (UB, at runtime) |
| Go | `go vet`, `staticcheck`, `golangci-lint`, `gofmt -l`, `gosec` |
| JS / TS | `tsc --noEmit`, `eslint`, `prettier --check`, `npm audit` |
| Shell | `shellcheck -S error` as the gate and `-S warning` as the review reading, `sh -n` or `bash -n` |
| Any / cross-cutting | `semgrep` (rule engine), `rg` (banned APIs, secrets, TODO-without-tracking), `git diff --check`, `gitleaks` / `trufflehog` (secrets), `codespell` / `typos` |
| Proofs / formal | the type checker *is* the review: `coqc` / `coqchk`, `lake build` (Lean), `agda`; a failed check is a finding, a clean check is the strongest SOUND affirmation available |
| Numerics / physics | a five-line probe asserting monotonicity, convergence order, conservation, or dimensional consistency -- a deterministic falsifier beats prose about whether a kernel decays |
| Build / repro | the build itself under `-Werror`; `meson` / `cmake` configure; `sha256sum -c` for bundle integrity; pinned-version / lockfile check |

---

## Numerical / physics simulation

Standard of rigor: the result must be correct to a stated tolerance, stable
under the scheme's stability condition, and reproducible.

Canonical sins:
- **Catastrophic cancellation** -- subtracting near-equal floats (e.g. `b*b - 4*a*c`,
  naive variance `E[x^2]-E[x]^2`). Demand the reformulation (Kahan, Welford,
  `log1p`/`expm1`, the numerically stable quadratic).
- **Magic epsilon** -- `if (fabs(x) < 1e-6)` with no derivation. Tolerance must
  scale with the data and be justified, not copied from a forum.
- **Equality on floats** -- `==` on *computed* float results; demand ULP or
  relative compare. (Exact sentinels, exact zero, and bit-identity checks are
  legitimate `==` uses -- do not fire on those.)
- **Stability condition ignored** -- explicit scheme without CFL / step-size
  bound; the sim is a bomb on a timer.
- **Non-deterministic reduction** -- parallel float sum without fixed order;
  results vary run to run and "reproducible" is a lie.
- **Unstated units / normalization** -- radiance vs irradiance, radians vs
  degrees, normalized vs unnormalized. A units bug is a silent factor error.
- **RNG quality / seeding** -- `rand()` for Monte Carlo, unstated seed, no
  variance/convergence reporting. A Monte Carlo result without a variance or
  sample count is not a result.
- **Conservation not checked** -- energy/mass/momentum/probability should be
  conserved by construction or asserted; drift is the tell.
- **Order of accuracy unverified** -- claims 2nd-order, never ran a convergence
  study. Claimed convergence rate without a refinement table is folklore.

- **Limit not recovered** -- a derived formula is checked in no limit whose
  answer is known, or at one end of a crossover alone. A failed limit voids the
  result; a passed limit does not test the terms that vanish in it.
- **Regime unstated** -- an approximation without its small parameter, the
  inequality that bounds its validity, and the size of the first neglected term.
- **Two forms of one model** -- an evolution equation and a closed form that
  the text presents as the same model: integrate one and compare term by term,
  signs included. In cosmology the density fractions, curvature included, also sum to 1 today.
- **Errors merged** -- a comparison with data as a percentage alone. Keep
  statistical and systematic error apart, give the distance in units of the
  combined error, and give chi-squared per degree of freedom for a fit.

Physics-claim specific: demand the falsifiable prediction. "Not even wrong"
(Pauli) is the verdict for any model that explains everything and forbids
nothing. Dimensional analysis is the cheapest falsifier -- run it first.

---

## GPU / driver / ISA / command stream

Standard of rigor: conformance to the exact silicon and the kernel's command-
stream validator first; performance a distant later.

Canonical sins:
- **Family-nickname reasoning** -- inferring behavior from "it's Evergreen-ish"
  instead of the exact PCI ID, ISA section, or register reference. Demand the
  primary source by name.
- **CS-validator non-conformance** -- emitting packets the kernel will reject
  (`-EINVAL` -> GPU reset -> device lost). Check the validator path, not just
  the spec.
- **Relocation semantics assumed** -- assuming the kernel replaces vs adds a
  reloc offset to a WORD without verifying which. Wrong assumption silently
  corrupts addresses.
- **Build-only evidence** -- "it compiles" presented as "it works." For a driver,
  only CTS/runtime/dmesg evidence counts; say "not run" otherwise.
- **dmesg not checked first** -- analyzing GPU misbehavior without reading DRM CS
  validation errors that already name the cause.
- **Register/bit by guess** -- a bit set without the register reference field
  name; cite `R_xxxxxx_REG` and the field.
- **Cache/ordering hand-wave** -- KCACHE staleness, missing surface sync, fence
  ordering assumed rather than emitted.

---

## Systems / concurrency / memory

Standard of rigor: define the memory model and the invariants; the happy path is
not evidence.

Canonical sins:
- **Data race** -- shared mutable state without synchronization; name the two
  racing accesses.
- **Undefined behavior** -- signed overflow, strict-aliasing violation, use of
  uninitialized, OOB, data-dependent UB the optimizer will weaponize.
- **TOCTOU** -- check-then-use across a window where state can change.
- **Error returns ignored** -- `malloc`/`read`/`write`/`close` return unchecked;
  every silent failure is a future incident.
- **Lifetime / ownership unclear** -- who frees, when, on which path; double-free
  and leak both live here.
- **Unbounded resource** -- recursion, allocation, or loop with attacker- or
  data-controlled bound.
- **Atomicity theatre** -- `volatile` mistaken for *concurrency* atomicity,
  non-atomic read-modify-write, missing memory ordering on the atomic that is
  there. (`volatile` is the *correct* tool for MMIO and `sig_atomic_t` handler
  flags; the sin is using it as a thread-synchronization primitive.)
- **Signal/async-unsafe** calls in handlers.

---

## Cryptography

Standard of rigor: assume an adversary; "looks random" is not a property.

Canonical sins:
- **Roll-your-own primitive** -- bespoke crypto instead of a vetted library.
- **Non-constant-time** comparison/branch on secret data (timing side channel).
- **Nonce/IV reuse**, predictable IV, ECB mode, MAC-then-encrypt order errors.
- **Weak/!CSPRNG randomness** for keys/nonces (`rand`, `mt19937`).
- **Missing authentication** -- encryption without integrity.
- **Hardcoded secrets**, keys in logs, secrets in error messages.

---

## ML / statistics / data

Standard of rigor: the claim must survive out-of-sample and multiple-comparison
honesty.

Canonical sins:
- **Data leakage** -- normalization/feature selection fit on the full set before
  splitting; the test set has seen the future.
- **No multiple-comparison correction** -- many tests, uncorrected alpha; some
  "significant" result is guaranteed by chance.
- **p-hacking / HARKing** -- hypothesis chosen after seeing the data; threshold
  shopped.
- **Train/test contamination**, no held-out set, tuning on test.
- **Metric mismatch** -- accuracy on imbalanced data; report base rate and the
  right metric (AUC/PR/calibration).
- **No baseline / no variance** -- a number with no comparison and no error bar
  is not a result.
- **Non-reproducible** -- unstated seed, unpinned data version, nondeterministic
  pipeline.

---

## Programming language / parser / compiler

Canonical sins:
- **Unspecified grammar** -- ad-hoc parsing of a language with a real grammar;
  regexes for nested structure.
- **No error recovery / position info** -- failures with no location.
- **Unsound transform** -- optimization/lowering that changes observable behavior
  (evaluation order, overflow, NaN, exceptions).
- **Unhandled input class** -- empty, max-size, deeply nested, malformed UTF-8;
  the fuzzer's first three findings.
- **Reinventing** lexing/parsing where a proven tool exists, without justification.

---

## Web / security (OWASP-anchored)

Canonical sins:
- **Injection** -- SQL/command/template built by string concatenation of input.
- **Path traversal** -- user input in filesystem path without containment check.
- **SSRF** -- fetch against attacker-controlled URL.
- **Missing authz** -- authentication present, authorization check absent
  (cross-user/cross-tenant access).
- **Restriction proved by its success** -- list all that the credential already
  reaches before defending a limit on one path. A narrowed token is shown
  narrow by a refusal on a neighboring resource; that it works shows nothing.
- **Insecure deserialization**, unvalidated redirects, secrets/PII in logs.
- **Allow-list vs deny-list** -- a deny-list over an *open* input class
  (commands/paths/hosts) is bypassable; demand allow-lists there. A deny-list
  over a closed, finite alphabet is complete -- the sin is the open-class case,
  not deny-lists per se.

---

## Build / reproducibility / tooling

Canonical sins:
- **Unpinned versions**, non-deterministic build, hidden network fetch at build.
- **Hardcoded private paths**, host-specific FQDNs, raw IPs in checked-in files.
- **Verdict-producing script never calibrated** against known-good and known-bad
  input -- an uncalibrated instrument is a hypothesis, not evidence.
- **Truncated logs** that hide the first error; **silent failure** masked by a
  pipe-through-`tee` exit code.
- **`set -e` absent** before destructive ops; **unsanitized** argv interpolated
  into paths or shell strings.

## Silent failure and test integrity (apply to every code diff)

Standard of rigor: an error that never surfaces is a defect, and a test that
cannot fail is no evidence. Locate every `try`/`except` and `try`/`catch` in the
diff and ask what unexpected error each one hides.

Canonical sins:
- **Broad catch** -- `catch (Exception)`, `except Exception`, `except:` or a
  catch of `Throwable` hides unrelated bugs; the handler that only logs and
  continues leaves execution running on corrupt, partial, or default state.
- **Masked missing fields** -- optional chaining (`?.`), `getattr(obj, name,
  None)`, and default dict lookups used on a field that must be present turn a
  contract violation into a `None` that fails later, far from its cause.
- **Fallback that hides breakage** -- a default, stub, or mock substituted in
  production code, and a retry loop that exhausts its attempts without
  telling the caller, mask bad input and a broken environment.
- **Test asserts only against mocks or tautologies** -- the test mocks the exact
  logic under test, or asserts `response is not None` instead of the semantic
  state; it passes with the implementation deleted.
- **Test skipped, disabled, or loosened to pass CI** -- a new `skip`, `xfail`,
  widened tolerance, or removed assertion in the same diff as the code it
  covers; ask what the original assertion caught.

---

## General software engineering (apply everywhere, but never *as* the review)

Real: dead code masking intent, copy-paste divergence (one copy fixed, others
not), error handling that swallows the cause, comments that lie about the code,
abstractions with one caller, retry loops that mask the root cause.

Not a review by itself: brace style, naming taste, line length, import order.
Mention cosmetic items in one line or omit them. Dressing style up as substance
is the cardinal-rule violation.
