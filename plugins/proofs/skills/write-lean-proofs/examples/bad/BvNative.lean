import Std.Tactic.BVDecide
/-! `bv_decide` on a goal that reaches the SAT solver records a
`_native.bv_decide` axiom. -/
theorem bvd (x y : BitVec 16) (h : x &&& y = x) : x ||| y = y := by bv_decide
#print axioms bvd
