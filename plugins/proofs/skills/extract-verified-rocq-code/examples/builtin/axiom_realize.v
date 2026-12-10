(* An informative axiom reaches the extracted root. Built-in extraction exits
   0 and emits failwith "AXIOM TO BE REALIZED" with the warning
   extraction-axiom-to-realize; under -w +default the compile fails. *)
From Stdlib Require Extraction.
Parameter n : nat.
Definition f := n.
Recursive Extraction f.
