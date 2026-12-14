From LeanImport Require Import Lean.

(* Row X-lazy-require-0 of the Rocq ids (README.md, "Rocq ids", item 9), the instance-0 variant of
   X-lazy-require, under Lean Lazy Instantiation: RLIN.Wk's export (ids_wk_a.ndjson) saves RLIN.Wk undeclared, its
   field keyed by name; then a library that never loaded this module brings an entry RLIN.Wk.v, not in projection
   form (ids_order_saved_wkv), and the Require warns. The export that then asks for RLIN.Wk at instance 0
   (ids_wk_u0.ndjson, RLIN.useWk) is accepted, as without lazy mode (tests/ids_order_require0.v): this module saved
   RLIN.Wk before the Require, so instance 0 is exempt and declared from that entry, its projection keyed by name. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_lazy_require0_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_lazy_require0_require.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_lazy_require0.log" Lean Import "../dumps/lean434/ids_wk_u0.ndjson".
Redirect "ids_order_lazy_require0_map.log" Lean Print Ids.
