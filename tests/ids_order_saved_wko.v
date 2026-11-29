From LeanImport Require Import Lean.

(* A library of row X-lazy-kept-out of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1l,
   then ids_order_saved_m2l, whose saved entries of RLIN.Wm decided different keys (a key conflict on RLIN.Wm.f and
   RLIN.Wm.g); the keys it holds, ids_order_saved_m2l's, key field f by index. It then saves, under Lean Lazy
   Instantiation, the entry RLIN.Wm.f : Nat := Nat.zero, not in projection form (dumps/lean434/ids_wm_fg.ndjson, line
   55): check (B) passes it, its field keyed by index, and the key conflict refuses it, so it is marked.
   ids_order_saved_wkon is its twin without lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wko_require_1.log" From Test Require ids_order_saved_m1l.
Redirect "ids_order_saved_wko_require_2.log" From Test Require ids_order_saved_m2l.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wko.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 1 56.
Unset Lean Lazy Instantiation.
