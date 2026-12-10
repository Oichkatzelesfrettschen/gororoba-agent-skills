(* Print Assumptions reports a closed term; the extraction directive still
   replaces its code. *)
From Stdlib Require Extraction.
Definition two : nat := 2.
Print Assumptions two.
Extract Constant two => "666".
Recursive Extraction two.
