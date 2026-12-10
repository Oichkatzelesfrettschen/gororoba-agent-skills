# Hypercomplex and Clifford libraries

Qualify a library before its products enter a record. The procedure holds for any Cayley-Dickson or Clifford package; the decision table at the end records one audit in gororoba-quantum (single run per library, one 32-thread machine, 10^5-product loops, measured 2026-11-28), and `docs/notes/hypercomplex-libraries.md` there keeps the live version.

## Procedure

1. **Find the product API and bind the import.** Read the module's `__all__`, its element constructor and its multiplication. A distribution name differs from its import name (`numpy-quaternion` imports `quaternion`), and a namesake can answer instead: the PyTorch `octonion` package shadows a package that ships `octonion.py`. Check that the imported file belongs to the distribution through `importlib.metadata`.
2. **Compute the full basis table.** Multiply every pair of basis units, never a sample. Require each product to be a signed basis unit and reject anything else; the table of D = 2^n units has D^2 entries.
3. **Compare with the specification table.** The outcome is one of three. *Identical*: sign and index agree at every pair. *Signed relabeling*: an index permutation pi and sign flips eta carry the library onto the specification, with T(xy) = T(x)T(y) checked at every pair; derive pi from the index table, which is the group table of Z/2 to the n, and fix eta from the signs. *Incompatible*: reject the library for evidence and keep it as a negative control. Compare the basis squares as well as the associator signs, because a split algebra shares every associator sign with the ordinary one.
4. **Check conjugate, norm and one zero-divisor certificate.** The conjugate fixes e_0 and negates the other units. The norm multiplies at D = 8 and fails from D = 16. Take the zero-divisor pair from the specification's own corpus and verify the zero product in exact integers through the package product.
5. **Benchmark with fresh operands.** Time 10^5 products over varying pairs with caches cleared, and read CPU seconds beside wall seconds. A package that memoizes its table reports the throughput of the cache.
6. **Declare the role.** Write one of: evidence through a declared map, cross-check only, not usable. Name the distribution version and the interpreters that hold it. Land the table comparison as a test that skips with the import name when the package is absent, beside package-free controls: the comparator accepts the specification's own table and rejects a one-entry mutant.

## Decision table (gororoba-quantum audit)

| Library | Dimensions | Map | Speed | Role |
|---|---|---|---|---|
| numpy-quaternion | 4 | identity | 0.01 s | evidence |
| Octonion-Sedenion | 8, 16 | identity | 0.05 s, 0.35 s | evidence; its sedenion import needs a module binding |
| hypercomplex-engine `build_table` | 4 to 32 | identity | 1.6 s | evidence; signs and tables at any dimension |
| pyquaternion, quaternionic | 4 | identity | 0.34 s, 0.41 s | evidence |
| pyoctonion | 8 | identity | 2.9 s | evidence |
| hypercomplex `cayley_dickson_algebra` | 4 to 32 | identity | 48 s | cross-check; exact `Fraction` coefficients |
| hypercomplex-algebra, cayley-dickson | 8 to 16 | identity | cached | cross-check only |
| splitoct | 8 | split octonions | not applicable | incompatible |
| Cayley-Calculator 1.3.1 | 16 | identity in a retained table | not applicable | open: the PyPI install fails on import (missing `gamma_mod`) |
| octonion 0.1.0 | 8 | signed relabeling | not applicable | needs torch to import |
| clifford, kingdon, galgebra | Cl(0,2) = 4 | identity on blades in bitmask order | not applicable | geometric-algebra cross-check only |

## Pitfalls

- A Clifford algebra is associative, so no Clifford package carries the octonion or sedenion product; use it for rotors, spinors and Spin(7) or G_2 action cross-checks.
- A package `inverse()` is no invertible operator in the sedenions; take kernels and ranks from the left-multiplication matrix.
- Some packages turn `Fraction` inputs into floats and certify no exact identity.
- A release change moves nothing silently only after the table check reruns: hypercomplex-engine 0.5.0 and 0.7.2 both equal the specification at every pair.

## Interpreter rule

Exploratory libraries live in an exploratory environment that no retained record imports. A result from a library enters evidence through its declared map, with the interpreter and version written into the result.
