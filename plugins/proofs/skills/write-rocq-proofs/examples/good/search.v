(* Search forms of references/proof-engineering.md. *)
From Stdlib Require Import Arith.
Search (_ + 0 = _).
Search "comm" inside Nat.
Search concl:(_ <= _) (_ + _) inside Nat.
Search [ is:Lemma headconcl:le (_ * _) ].
About Nat.add_comm.
Locate "_ + _".
Check Nat.add_comm.
Print Assumptions Nat.add_comm.
Set Fuzzy Search 1.
Search "add_comn" inside Nat.
