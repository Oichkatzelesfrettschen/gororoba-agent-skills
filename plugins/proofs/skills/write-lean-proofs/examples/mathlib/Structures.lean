import Mathlib.Algebra.Quaternion
import Mathlib.Algebra.DualNumber
import Mathlib.NumberTheory.Padics.PadicIntegers
import Mathlib.RingTheory.Nilpotent.Basic
import Mathlib.Algebra.GroupWithZero.NonZeroDivisors
import Mathlib.LinearAlgebra.CliffordAlgebra.Basic
import Mathlib.Algebra.Star.Basic
import Mathlib.Algebra.Ring.Defs
import Mathlib.Algebra.Jordan.Basic
import Mathlib.RingTheory.WittVector.Basic
import Mathlib.Tactic

/-! Mathlib v4.35.0 homes of the structures in references/libraries.md,
and one line per Mathlib tactic of references/proof-engineering.md. -/

open Quaternion in
example (a b : ℍ[ℚ]) : star (a * b) = star b * star a := star_mul a b

example : (DualNumber.eps : DualNumber ℚ) * DualNumber.eps = 0 := DualNumber.eps_mul_eps

example (p : ℕ) [Fact p.Prime] (x : ℤ_[p]) : ‖x‖ ≤ 1 := PadicInt.norm_le_one x

example {R : Type} [MonoidWithZero R] (x : R) (h : x ^ 2 = 0) : IsNilpotent x := ⟨2, h⟩

example {R : Type} [Ring R] [NoZeroDivisors R] (a b : R) (h : a * b = 0) :
    a = 0 ∨ b = 0 := mul_eq_zero.mp h

example {R : Type} [CommRing R] [IsReduced R] (x : R) (h : IsNilpotent x) : x = 0 := h.eq_zero

example {R : Type} [MonoidWithZero R] (x : R) (hx : x ∈ nonZeroDivisors R) (y : R)
    (h : y * x = 0) : y = 0 := (mem_nonZeroDivisors_iff.mp hx).2 y h

#check @NonUnitalNonAssocRing
#check @IsCommJordan
#check @CliffordAlgebra.ι_sq_scalar
#check @WittVector

theorem m1 (a b : ℚ) (h : a ≤ b) : a / 2 ≤ b / 2 := by linarith
theorem m2 (a b : ℝ) : (a + b) ^ 2 = a ^ 2 + 2 * a * b + b ^ 2 := by ring
theorem m3 (a b : ℝ) (ha : 0 ≤ a) (hb : 0 ≤ b) : 0 ≤ a * b + a := by positivity
theorem m4 : (2 : ℝ) ^ 10 = 1024 := by norm_num
theorem m5 (a b : ℝ) (h : a ≤ b) (c : ℝ) : a + c ≤ b + c := by gcongr
theorem m6 (a b : ℝ) (hb : b ≠ 0) : a / b * b = a := by field_simp
theorem m7 (a b : ℤ) (h : a < b) : a + 1 ≤ b := by lia
theorem m8 (s : Finset ℕ) : s ⊆ s := by aesop
theorem m9 (a b : ℝ) (h : 0 < a) (h2 : a < b) : a ^ 2 < b ^ 2 := by nlinarith
theorem m10 {R : Type} [Ring R] (a b : R) : (a + b) * (a + b) = a * a + a * b + b * a + b * b := by
  noncomm_ring
theorem m11 : Continuous fun x : ℝ => x ^ 2 + 1 := by fun_prop

/-- info: 'm2' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms m2
