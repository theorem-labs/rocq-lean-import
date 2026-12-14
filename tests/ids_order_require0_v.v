From LeanImport Require Import Lean.

(* Row X-lazy-require-0-own of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode: as
   tests/ids_order_require0.v, this module declares RLIN.Wk at instance 0 with its projection RLIN_Wk_v, keyed by name
   (ids_wk_a.ndjson), then loads ids_order_saved_wkv, a library that never loaded this module and declared its entry
   RLIN.Wk.v, not in projection form, at instance 0 when it saved it; the Require warns. The export that then asks
   for RLIN.Wk.v at instance 0 (ids_wk_v0.ndjson, RLIN.useWkv) is accepted with the library's constant.
   tests/ids_order_require0_vl.v loads the library's lazy twin instead. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_require0_v_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Redirect "ids_order_require0_v_require.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_require0_v.log" Lean Import "../dumps/lean434/ids_wk_v0.ndjson".
Redirect "ids_order_require0_v_map.log" Lean Print Ids.
