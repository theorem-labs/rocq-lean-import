From LeanImport Require Import Lean.

(* A library of row X-require-conflict of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wk_a.ndjson, RLIN.Wk with its field keyed by name. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_g.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Redirect "ids_order_saved_g_map.log" Lean Print Ids.
