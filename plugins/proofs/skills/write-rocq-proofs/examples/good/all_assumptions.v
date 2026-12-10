(* With Printing All Assumptions on, an axiom-free theorem about equality
   reports the standard library's eq and no Theory line. *)
From Stdlib Require Import Lia.
Lemma one_one : 1 = 1.
Proof. reflexivity. Qed.
Lemma lin (n : nat) : n <= n + 1.
Proof. lia. Qed.
Print Assumptions one_one.
Set Printing All Assumptions.
Print Assumptions one_one.
Print Assumptions lin.
