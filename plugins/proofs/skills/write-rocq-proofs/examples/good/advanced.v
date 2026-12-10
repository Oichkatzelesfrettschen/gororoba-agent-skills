(* Module signatures and functors, type classes, generalized rewriting,
   coercions, canonical structures, primitive numbers, coinduction. *)
From Stdlib Require Import Setoid Morphisms ZArith Lia.
From Corelib Require Import PrimFloat PrimInt63.

(* A signature, a functor over it, and an instance. *)
Module Type RING.
  Parameter t : Type.
  Parameter zero : t.
  Parameter add : t -> t -> t.
  Axiom add_zero : forall x, add x zero = x.
End RING.
Module Double (R : RING).
  Definition t := (R.t * R.t)%type.
  Definition zero : t := (R.zero, R.zero).
  Definition add (x y : t) : t := (R.add (fst x) (fst y), R.add (snd x) (snd y)).
  Lemma add_zero (x : t) : add x zero = x.
  Proof. destruct x; unfold add, zero; simpl; now rewrite !R.add_zero. Qed.
End Double.
Module ZRing <: RING.
  Definition t := Z.
  Definition zero := 0%Z.
  Definition add := Z.add.
  Lemma add_zero (x : Z) : (x + 0 = x)%Z.
  Proof. lia. Qed.
End ZRing.
Module ZPairs := Double ZRing.
Print Assumptions ZPairs.add_zero.

(* A type class with an operational method and a law. *)
Class Monoid (A : Type) := {
  unit : A;
  op : A -> A -> A;
  op_unit : forall x, op x unit = x
}.
#[export] Instance nat_monoid : Monoid nat :=
  {| unit := 0; op := Nat.add; op_unit := fun x => eq_sym (plus_n_O x) |}.
Lemma twice_unit {A} `{Monoid A} (x : A) : op (op x unit) unit = x.
Proof. now rewrite !op_unit. Qed.

(* Generalized rewriting: an equivalence and a morphism for it. *)
Definition same_parity (a b : Z) : Prop := Z.even a = Z.even b.
#[export] Instance same_parity_equiv : Equivalence same_parity.
Proof.
  split.
  - intro a; reflexivity.
  - intros a b h; unfold same_parity in *; now symmetry.
  - intros a b c h1 h2; unfold same_parity in *; congruence.
Qed.
#[export] Instance succ_proper : Proper (same_parity ==> same_parity) Z.succ.
Proof. intros a b h; unfold same_parity in *; rewrite !Z.even_succ, <- !Z.negb_even; now rewrite h. Qed.
Lemma rewrite_under (a b : Z) : same_parity a b -> same_parity (Z.succ a) (Z.succ b).
Proof. intro h. rewrite h. reflexivity. Qed.

(* A coercion and a canonical structure. *)
Record pos := { val :> nat; val_pos : 0 < val }.
Definition as_nat (p : pos) : nat := p + 1.
Structure eqType := { sort :> Type; eqb : sort -> sort -> bool }.
Canonical nat_eqType := {| sort := nat; eqb := Nat.eqb |}.
Definition same {T : eqType} (x y : T) : bool := eqb T x y.
Lemma same_nat : same 3 3 = true.
Proof. reflexivity. Qed.

(* Primitive 63-bit integers and binary64 floats compute in the kernel. *)
Lemma int_add : PrimInt63.add 2%uint63 3%uint63 = 5%uint63.
Proof. reflexivity. Qed.
Lemma float_add : PrimFloat.add 1%float 2%float = 3%float.
Proof. reflexivity. Qed.

(* A coinductive stream and a corecursive definition. *)
CoInductive stream := Cons : nat -> stream -> stream.
CoFixpoint from (n : nat) : stream := Cons n (from (S n)).
Definition head (s : stream) : nat := match s with Cons n _ => n end.
Lemma head_from (n : nat) : head (from n) = n.
Proof. reflexivity. Qed.
