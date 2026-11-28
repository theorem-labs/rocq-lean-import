From LeanImport Require Import Lean.
From Test Require ids_order_saved_b.

(* Row X-view-3 of the Rocq ids (README.md, "Rocq ids", item 9): one level of indirection. Loading
   ids_order_saved_e3 after ids_order_saved_b loads ids_order_saved_a (warned: the two never loaded each other),
   then ids_order_saved_a2, whose leaf repeats ids_order_saved_a's values unchanged (no warning, check (B) not run
   on it), then ids_order_saved_e3, which saw ids_order_saved_a through ids_order_saved_a2 (no warning). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_e3_require.log" From Test Require ids_order_saved_e3.
Redirect "ids_order_reload_e3.log" Lean Import "../dumps/lean434/ids_use_p2.ndjson".
Check RLIN_useP2.
