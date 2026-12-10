(* Compiles with exit 0. Each declaration is reported by Print Assumptions
   and by the context summary of rocq check -o. *)
Axiom ax : False.
Lemma from_axiom : 1 = 2.
Proof. destruct ax. Qed.
Lemma admitted_lemma : 2 = 3.
Proof. Admitted.
#[bypass_check(guard)] Fixpoint loop (n : nat) : False := loop n.
Unset Universe Checking.
Definition U := Type.
Definition bad : U := U.
Set Universe Checking.
#[bypass_check(positivity)] Inductive Bad := mk : (Bad -> False) -> Bad.
Print Assumptions from_axiom.
Print Assumptions admitted_lemma.
Print Assumptions loop.
Print Assumptions bad.
Print Assumptions Bad.
