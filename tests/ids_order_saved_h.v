From LeanImport Require Import Lean.

(* A library of row X-require-conflict of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wk_b.ndjson up to the line before RLIN.useWk's (184): RLIN.Wk with its field keyed by index
   (the export holds RLIN.Wk.v, not in projection form) and the definition RLIN.Wk.v. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_h.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 184.
Redirect "ids_order_saved_h_map.log" Lean Print Ids.
