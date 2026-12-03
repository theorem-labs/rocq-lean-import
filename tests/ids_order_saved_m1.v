From LeanImport Require Import Lean.

(* A library of row X-require-conflict-3 of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wm_a.ndjson, RLIN.Wm and no entry RLIN.Wm.f or RLIN.Wm.g: both fields keyed by name. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_m1.log" Lean Import "../dumps/lean434/ids_wm_a.ndjson".
