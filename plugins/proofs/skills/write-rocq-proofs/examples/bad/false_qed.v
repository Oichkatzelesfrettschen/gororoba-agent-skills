(* A false statement with an opaque proof. rocq compile rejects it;
   rocq compile -vos accepts it, because -vos skips opaque proof bodies. *)
Lemma wrong : 1 = 2.
Proof. reflexivity. Qed.
