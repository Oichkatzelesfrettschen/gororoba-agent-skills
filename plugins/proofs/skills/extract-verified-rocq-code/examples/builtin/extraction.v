(* Extraction to OCaml, printed to the log. Print Assumptions on the
   extracted root is the audit of what the code rests on. *)
From Stdlib Require Extraction.
From Stdlib Require Import ExtrOcamlBasic.
Fixpoint sum_to (n : nat) : nat :=
  match n with
  | O => O
  | S k => n + sum_to k
  end.
Lemma sum_to_3 : sum_to 3 = 6.
Proof. reflexivity. Qed.
Extraction Language OCaml.
Recursive Extraction sum_to.
Print Assumptions sum_to.
