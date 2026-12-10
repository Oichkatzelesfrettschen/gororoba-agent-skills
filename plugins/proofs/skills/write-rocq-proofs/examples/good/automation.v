From Stdlib Require Import Lia ZArith Lra Reals Ring Field.
Set Default Goal Selector "!".
Lemma lin (x y : nat) : x < y -> x + 1 <= y.
Proof. lia. Qed.
Lemma nonlin (x y : Z) : (0 <= x -> 0 <= y -> 0 <= x * y)%Z.
Proof. nia. Qed.
Lemma real_lin (x y : R) : (x < y -> x < (x + y) / 2 + (y - x))%R.
Proof. intros. lra. Qed.
Lemma square (x y : Z) : ((x + y) * (x + y) = x * x + 2 * x * y + y * y)%Z.
Proof. ring. Qed.
Lemma inv (x : R) : (x <> 0 -> x / x = 1)%R.
Proof. intros. field. assumption. Qed.
Lemma cong (f : nat -> nat) a b : a = b -> f a = f b.
Proof. congruence. Qed.
Lemma both : True /\ True.
Proof.
  split.
  - exact I.
  - exact I.
Qed.
