From LeanImport Require Import Lean.
From Test Require ids_order_saved_a.

(* A library of row X-view-3 of the Rocq ids (README.md, "Rocq ids", item 9): a dependent of ids_order_saved_a that
   imports dumps/lean434/ids_wu_a.ndjson; its first leaf repeats ids_order_saved_a's values. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_a2.log" Lean Import "../dumps/lean434/ids_wu_a.ndjson".
