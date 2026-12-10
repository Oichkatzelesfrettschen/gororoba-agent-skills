(* Compiles. Each lemma depends on a standard-library axiom. *)
From Stdlib Require Import Classical FunctionalExtensionality Reals Program.Equality.
Lemma em (P : Prop) : P \/ ~ P.
Proof. apply classic. Qed.
Lemma fe (f g : nat -> nat) : (forall x, f x = g x) -> f = g.
Proof. apply functional_extensionality. Qed.
Lemma real (x : R) : (x + 0 = x)%R.
Proof. apply Rplus_0_r. Qed.
Inductive vec : nat -> Type := vnil : vec 0 | vcons n : nat -> vec n -> vec (S n).
Lemma v0 (v : vec 0) : v = vnil.
Proof. dependent destruction v. reflexivity. Qed.
Print Assumptions em.
Print Assumptions fe.
Print Assumptions real.
Print Assumptions v0.
