/-! Core Lean 4.38 snippets of references/proof-engineering.md; no Mathlib. -/
universe u
namespace Demo

structure Pt where
  x : Nat
  y : Nat
deriving Repr, DecidableEq

def Pt.swap (p : Pt) : Pt := { p with x := p.y, y := p.x }

@[simp] theorem Pt.swap_swap (p : Pt) : p.swap.swap = p := by cases p; rfl

class Magma (α : Type u) where
  op : α → α → α

instance : Magma Nat where
  op := Nat.add

def fib : Nat → Nat
  | 0 => 0
  | 1 => 1
  | n + 2 => fib n + fib (n + 1)

theorem fib_ten : fib 10 = 55 := by decide

def gcd' (a b : Nat) : Nat :=
  if h : b = 0 then a
  else
    have : a % b < b := Nat.mod_lt _ (Nat.pos_of_ne_zero h)
    gcd' b (a % b)
termination_by b

theorem add_zero' (n : Nat) : n + 0 = n := by
  induction n with
  | zero => rfl
  | succ k ih => simp

theorem and_swap' (p q : Prop) (h : p ∧ q) : q ∧ p := by
  obtain ⟨hp, hq⟩ := h
  exact ⟨hq, hp⟩

theorem or_swap' (p q : Prop) (h : p ∨ q) : q ∨ p := by
  rcases h with hp | hq
  · exact Or.inr hp
  · exact Or.inl hq

theorem calc_demo (a b c : Nat) (h₁ : a = b) (h₂ : b = c) : a = c :=
  calc a = b := h₁
    _ = c := h₂

theorem conv_demo (a b : Nat) : a + b = b + a := by
  conv => lhs; rw [Nat.add_comm]

theorem funext_demo (f g : Nat → Nat) (h : ∀ x, f x = g x) : f = g := by
  funext x; exact h x

theorem lin (a b : Nat) (h : a ≤ b) : a ≤ b + 1 := by omega
theorem lin_int (x y : Int) (h : 2 * x + 1 = 2 * y) : False := by lia
theorem fin_all : ∀ x : Fin 4, x.val < 4 := by decide
theorem distrib (a b c : Nat) : a * (b + c) = a * b + a * c := by grind
theorem big_mod : (10 : Nat) ^ 20 % 7 = 2 := by decide +kernel
theorem dne (p : Prop) [Decidable p] (h : ¬¬p) : p := by
  by_cases hp : p <;> simp_all
theorem rev_rev (xs : List Nat) : xs.reverse.reverse = xs := by simp
theorem simp_at (a b : Nat) (h : a + 0 = b) : a = b := by simp at h; exact h
theorem arith (a b : Nat) : a + b = b + a := by simp +arith

/-- info: 'Demo.fib_ten' does not depend on any axioms -/
#guard_msgs in #print axioms fib_ten

/-- info: 'Demo.lin' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms lin

set_option maxHeartbeats 400000 in
set_option maxRecDepth 2000 in
theorem range_len : (List.range 50).length = 50 := by decide

end Demo
