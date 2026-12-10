(* Hints, opacity, goal names, record update and well-founded recursion. *)
From Stdlib Require Import Arith ZArith Lia Ring.
From Equations Require Import Equations.
Create HintDb mydb.
Lemma helper (n : nat) : n + 0 = n.
Proof. lia. Qed.
#[local] Hint Resolve helper : mydb.
#[global] Typeclasses Opaque Nat.mul.
Arguments Nat.mul : simpl never.
Strategy 100 [Nat.pow].
Opaque Nat.add.
Transparent Nat.add.
Class C (A : Type) := c : A.
#[local] Hint Mode C ! : typeclass_instances.
Lemma via_abstract (n m : nat) : n < m -> n <= m.
Proof. intros; abstract lia. Qed.
Lemma simplify (x y : Z) : ((x + y) * 1 = y + x)%Z.
Proof. ring_simplify. reflexivity. Qed.
Set Generate Goal Names.
Lemma named (n : nat) : n + 0 = n.
Proof. induction n; lia. Qed.
Record pt := { px : nat; py : nat }.
Definition up (p : pt) := {| p with py := 5 |}.
Equations half (n : nat) : nat by wf n lt :=
half 0 := 0;
half 1 := 0;
half (S (S n)) := S (half n).
