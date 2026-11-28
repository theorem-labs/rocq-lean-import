From LeanImport Require Import Lean.

(* A library of the Rocq ids' order rows (README.md, "Rocq ids", item 9): it imports dumps/lean434/ids_wv.ndjson
   (RLIN.W.v, not in projection form, and no RLIN.W). tests/ids_order_reload_a.v and others load it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_a.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
