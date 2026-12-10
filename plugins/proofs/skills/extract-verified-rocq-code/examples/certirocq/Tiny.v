(* CertiRocq on its own switch (rocq-certirocq 0.9.1+9.1, Rocq 9.1.1):
   a specification theorem for the root, then C for it. Writes
   Tiny.double.c and .h through the default (direct) C back end. *)
From CertiRocq.Plugin Require Import CertiRocq.
Definition double (n : nat) : nat := n + n.
Theorem double_spec (n : nat) : double n = 2 * n.
Proof. unfold double; simpl; rewrite <- plus_n_O; reflexivity. Qed.
CertiRocq Compile double.
Print Assumptions double_spec.
Print Assumptions double.
