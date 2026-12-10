(* Compiled with -impredicative-set, the report gains a Theory line only
   because Printing All Assumptions is on. *)
Lemma harmless : True.
Proof. exact I. Qed.
Set Printing All Assumptions.
Print Assumptions harmless.
