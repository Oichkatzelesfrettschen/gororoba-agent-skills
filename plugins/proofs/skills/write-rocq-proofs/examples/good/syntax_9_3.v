(* Term syntax added in Rocq 9.3. *)
Definition is_zero (n : nat) : bool := if n is O then true else false.
Record pt := { px : nat; py : nat }.
Definition p0 := {| px := 1; py := 2 |}.
Definition p1 := {| p0 with py := 5 |}.
Lemma p1_ok : px p1 = 1 /\ py p1 = 5.
Proof. split; reflexivity. Qed.
Variant t3 (a b : Type) := C1 of a & b | C2 x of x = 0.
Definition anon & nat & bool := 0.
