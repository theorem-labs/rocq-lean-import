From LeanImport Require Import Lean.

(* Rows T1, T4 and L-taken of the Rocq ids (README.md, "Rocq ids", item 8): a Rocq id already declared in the
   importing module refuses the entry, the structure or the lemma, with a message that names the id and what holds
   it; the import never renames. *)
Set Lean Error Mode "Skip".
Definition RLIN_ofNat_inj := 0.
Definition RLINP_x := 0.
Redirect "ids_taken.log" Lean Import "../dumps/lean434/ids.ndjson".
Definition Char_ofNatAux__nat_eq_1 := 0.
Redirect "ids_taken_char.log" Lean Import "../dumps/lean434/char.ndjson".
Redirect "ids_taken_map.log" Lean Print Ids.
