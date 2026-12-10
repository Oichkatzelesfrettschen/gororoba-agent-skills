#[universes(polymorphic)] Definition pid@{u} (A : Type@{u}) (a : A) := a.
Inductive sUnit : SProp := stt.
Definition conv (P : sUnit -> Type) (a b : sUnit) (x : P a) : P b := x.
