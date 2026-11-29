From LeanImport Require Import Lean.

(* A library of row X-lazy-kept-out of the Rocq ids (README.md, "Rocq ids", item 9), the twin of ids_order_saved_wko
   without lazy mode: it loads ids_order_saved_m1, then ids_order_saved_m2, which fixed different keys of RLIN.Wm (a
   key conflict on RLIN.Wm.f and RLIN.Wm.g); the keys it holds, ids_order_saved_m2's, key field f by index. The key
   conflict refuses the entry RLIN.Wm.f : Nat := Nat.zero (dumps/lean434/ids_wm_fg.ndjson, line 55). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wkon_require_1.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wkon_require_2.log" From Test Require ids_order_saved_m2.
Redirect "ids_order_saved_wkon.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 1 56.
