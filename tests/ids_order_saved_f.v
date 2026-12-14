From LeanImport Require Import Lean.

(* A library of row X-view-2 of the Rocq ids (README.md, "Rocq ids", item 9): it imports its own RLINP and RLIN.W
   (dumps/lean434/ids_nowv.ndjson), then loads ids_order_saved_a, whose RLINP replaces its own, then imports
   RLIN.useP over that RLINP (ids_use_p.ndjson). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_f_nowv.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
Redirect "ids_order_saved_f_require.log" From Test Require ids_order_saved_a.
Redirect "ids_order_saved_f.log" Lean Import "../dumps/lean434/ids_use_p.ndjson".
