From LeanImport Require Import Lean.

(* A library of row X-rec of the Rocq ids (README.md, "Rocq ids", item 9): it imports dumps/lean434/ids_rc.ndjson,
   the recursive RLIN.Rc (mk (v : Nat) (next : RLIN.Rc)), its fields keyed by name; being recursive it is no record
   at any instance, so it has no projection. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_rc.log" Lean Import "../dumps/lean434/ids_rc.ndjson".
Redirect "ids_order_saved_rc_map.log" Lean Print Ids.
