import Lean
/-! Metaprogramming, quotients, universes and class design in core Lean 4.38. -/
universe u v
namespace Adv

/-- A term-level macro. -/
macro "twice! " x:term : term => `(($x) + ($x))
example : (twice! 3) = 6 := rfl

open Lean Elab Command in
/-- A command that reports how many axioms a declaration depends on. -/
elab "#axiom_count " id:ident : command => do
  let name ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
  let axioms ← liftCoreM <| collectAxioms name
  logInfo m!"{name}: {axioms.size} axioms"

theorem two_two : 2 + 2 = 4 := rfl

/-- info: Adv.two_two: 0 axioms -/
#guard_msgs in #axiom_count two_two

open Lean Elab Tactic in
/-- A tactic that closes a goal by `rfl` or else by `omega`. -/
elab "rfl_or_omega" : tactic => do
  evalTactic (← `(tactic| first | rfl | omega))
example (a b : Nat) (h : a ≤ b) : a ≤ b + 1 := by rfl_or_omega

/-- Integers mod 2 as a quotient of `Nat`. -/
def parityRel (a b : Nat) : Prop := a % 2 = b % 2
instance paritySetoid : Setoid Nat where
  r := parityRel
  iseqv := ⟨fun _ => rfl, fun h => h.symm, fun h₁ h₂ => h₁.trans h₂⟩
def Parity := Quotient paritySetoid
def Parity.mk (n : Nat) : Parity := Quotient.mk paritySetoid n
def Parity.isEven : Parity → Bool :=
  Quotient.lift (fun n => n % 2 == 0) (fun a b (h : a % 2 = b % 2) => by simp [h])
theorem Parity.sound (n : Nat) : Parity.mk (n + 2) = Parity.mk n :=
  Quotient.sound (show (n + 2) % 2 = n % 2 by omega)

/-- info: 'Adv.Parity.sound' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms Parity.sound

/-- A universe-polymorphic structure and a class with an output parameter. -/
structure Box (α : Type u) : Type u where
  val : α
def Box.map {α : Type u} {β : Type v} (f : α → β) (b : Box α) : Box β := ⟨f b.val⟩
class Carrier (α : Type u) (β : outParam (Type v)) where
  get : α → β
instance : Carrier (Box Nat) Nat where
  get b := b.val
example : Carrier.get (Box.mk 3) = 3 := rfl

/-- Extending a structure, and a class hierarchy with a default instance priority. -/
class Mul' (α : Type u) where
  mul : α → α → α
class Monoid' (α : Type u) extends Mul' α where
  one : α
  mul_one : ∀ a : α, mul a one = a
instance (priority := low) natMonoid : Monoid' Nat where
  mul := Nat.mul
  one := 1
  mul_one := Nat.mul_one
theorem mul_one_one {α : Type u} [Monoid' α] (a : α) :
    Mul'.mul (Mul'.mul a Monoid'.one) Monoid'.one = a := by
  rw [Monoid'.mul_one, Monoid'.mul_one]

mutual
  inductive Even : Nat → Prop
    | zero : Even 0
    | succ : Odd n → Even (n + 1)
  inductive Odd : Nat → Prop
    | succ : Even n → Odd (n + 1)
end
example : Even 2 := .succ (.succ .zero)

end Adv
