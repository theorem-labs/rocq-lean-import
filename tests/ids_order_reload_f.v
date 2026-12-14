From LeanImport Require Import Lean.

(* Row X-view-2 of the Rocq ids (README.md, "Rocq ids", item 9): loading ids_order_saved_f loads ids_order_saved_a
   first, then ids_order_saved_f's leaves, the first written before it loaded ids_order_saved_a: each replacement is
   silent (ids_order_saved_f saw ids_order_saved_a), and RLINP ends ids_order_saved_a's, as in ids_order_saved_f. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_f_require.log" From Test Require ids_order_saved_f.
Redirect "ids_order_reload_f.log" Lean Import "../dumps/lean434/ids_use_p2.ndjson".
Redirect "ids_order_reload_f_map.log" Lean Print Ids.
Check RLIN_useP2.
