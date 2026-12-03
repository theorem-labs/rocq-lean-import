From LeanImport Require Import Lean.
From Test Require ids_order_saved_b.

(* Row X-view-1 of the Rocq ids (README.md, "Rocq ids", item 9): a library's own view replaces what its dependencies
   left. Loading ids_order_saved_e after ids_order_saved_b loads ids_order_saved_a last, then ids_order_saved_e's
   leaves put ids_order_saved_b's RLINP back: RLIN.useP2 over RLIN.useP imports. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_e1_require.log" From Test Require ids_order_saved_e.
Redirect "ids_order_reload_e1.log" Lean Import "../dumps/lean434/ids_use_p2.ndjson".
Redirect "ids_order_reload_e1_map.log" Lean Print Ids.
Check RLIN_useP2.
