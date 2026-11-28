From LeanImport Require Import Lean.

(* A library of row X-rec-lazy of the Rocq ids (README.md, "Rocq ids", item 9): under Lean Lazy Instantiation it saves
   the recursive RLIN.Rc undeclared (dumps/lean434/ids_rc.ndjson), its fields keyed by name.
   tests/ids_order_reload_rcl.v loads it. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_rcl.log" Lean Import "../dumps/lean434/ids_rc.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_rcl_map.log" Lean Print Ids.
