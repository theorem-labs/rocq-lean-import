From LeanImport Require Import Lean.

(* A library of the Rocq ids' order rows (README.md, "Rocq ids", item 9): it imports dumps/lean434/ids_nowv.ndjson
   (RLIN.W, its field keyed by name, and no RLIN.W.v). tests/ids_order_reload_b.v and others load it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_b.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
