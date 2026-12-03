From LeanImport Require Import Lean.

(* A library of row X-lazy-inst of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wk_u.ndjson under Lean Lazy Instantiation: it saves RLIN.Wk (its field keyed by name) and
   RLIN.useWk, which asks for RLIN.Wk at instance 1, undeclared; ids_order_saved_win is its twin. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wi.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_wi_map.log" Lean Print Ids.
