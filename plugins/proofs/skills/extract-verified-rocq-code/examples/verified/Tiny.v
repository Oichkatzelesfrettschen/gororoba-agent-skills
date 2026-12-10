(* Verified extraction on its own switch (rocq-verified-extraction 1.0.0+9.1,
   Rocq 9.1.1): a specification theorem for the root, then a Malfunction
   module for it, printed. *)
From VerifiedExtraction Require Import Extraction.
Definition double (n : nat) : nat := n + n.
Theorem double_spec (n : nat) : double n = 2 * n.
Proof. unfold double; simpl; rewrite <- plus_n_O; reflexivity. Qed.
Verified Extraction double.
Print Assumptions double_spec.
