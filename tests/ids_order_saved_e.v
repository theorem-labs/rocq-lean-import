From LeanImport Require Import Lean.
From Test Require ids_order_saved_a.

(* A library of row X-view-1 of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_a, then
   ids_order_saved_b, which never loaded each other (both declare RLINP: ids_order_saved_b's holds here), and imports
   RLIN.useP over that RLINP (dumps/lean434/ids_use_p.ndjson). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_e_require.log" From Test Require ids_order_saved_b.
Redirect "ids_order_saved_e.log" Lean Import "../dumps/lean434/ids_use_p.ndjson".
