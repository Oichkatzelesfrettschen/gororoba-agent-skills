(* Print Assumptions on these prints "Closed under the global context". *)
From Stdlib Require Import Lia.
From Equations Require Import Equations.
Lemma add_zero (n : nat) : n + 0 = n.
Proof. lia. Qed.
Equations fact (n : nat) : nat :=
fact 0 := 1;
fact (S n) := S n * fact n.
Check fact_equation_2.
Lemma fact_pos (n : nat) : 0 < fact n.
Proof. funelim (fact n); lia. Qed.
Print Assumptions add_zero.
Print Assumptions fact_pos.
