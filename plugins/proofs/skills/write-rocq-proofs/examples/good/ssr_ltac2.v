From Corelib Require Import ssreflect.
Lemma sym (a b : nat) (h : a = b) : b = a.
Proof. by rw h. Qed.
From Ltac2 Require Import Ltac2.
Ltac2 my_intro () := intros.
Goal forall n : nat, n = n.
Proof. my_intro (); reflexivity. Qed.
Ltac2 Eval List.map (fun x => Int.add x 1) [1;2;3] |> List.length.
