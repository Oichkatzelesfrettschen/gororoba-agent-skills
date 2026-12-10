(* Compiled with -allow-rewrite-rules. Both rules preserve types, so no
   subject-reduction warning fires, and together they are not confluent:
   pick true true reduces to true through an open second argument and to
   false through an open first one. The report names the symbol pick and
   no rule. *)
Symbol pick : bool -> bool -> bool.
Rewrite Rule pick_l := pick true ?y => true.
Rewrite Rule pick_r := pick ?x true => false.
Definition pick_d (y : bool) : pick true y = true := eq_refl.
Definition pick_c (x : bool) : pick x true = false := eq_refl.
Theorem true_false : true = false.
Proof. exact (eq_trans (eq_sym (pick_d true)) (pick_c true)). Qed.
Theorem boom : False.
Proof. discriminate true_false. Qed.
Print Assumptions boom.
