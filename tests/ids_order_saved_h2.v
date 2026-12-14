From LeanImport Require Import Lean.

(* A library of row X-require-conflict-p of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wk_b.ndjson up to the line before RLIN.Wk.v's (159): RLIN.Wk with its field keyed by index, and
   no entry RLIN.Wk.v. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_h2.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 159.
