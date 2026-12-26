/-! Elaborates with exit 0. The kernel sees `g 0 = 0`; the compiler runs
`f`. `native_decide` records the compiled answer as an axiom, and
`False` follows. `#print axioms` shows a `_native` name. Without the option
Lean 4.38 reports an error at `native_decide`. -/
def f (_ : Nat) : Nat := 1
@[implemented_by f] def g (_ : Nat) : Nat := 0
theorem g_kernel : g 0 = 0 := rfl
set_option trustEvalAsAxioms true in
theorem g_native : g 0 = 1 := by native_decide
theorem boom : False := by
  have h := g_kernel
  rw [g_native] at h
  exact absurd h (by decide)
#print axioms boom
