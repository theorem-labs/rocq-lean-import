From LeanImport Require Import Lean.

(* Row X-lazy-require-0-own of the Rocq ids (README.md, "Rocq ids", item 9), with RLIN.Wk.v's library lazy: as
   tests/ids_order_require0_v.v, but ids_order_saved_wkvl saved RLIN.Wk.v undeclared under Lean Lazy Instantiation.
   Its instance 0 is exempt, so this module declares it from that entry when the export asks for it (ids_wk_v0.ndjson,
   RLIN.useWkv), and refuses it there: its id RLIN_Wk_v is the projection of RLIN.Wk this module declared, where
   without lazy mode the library declared RLIN.Wk.v in its own module (README, item 9, the first of the two exceptions
   lazy mode makes). RLIN.useWk, which asks for RLIN.Wk at instance 0, is accepted. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_require0_vl_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Redirect "ids_order_require0_vl_require.log" From Test Require ids_order_saved_wkvl.
Redirect "ids_order_require0_vl.log" Lean Import "../dumps/lean434/ids_wk_v0.ndjson".
Redirect "ids_order_require0_vl_map.log" Lean Print Ids.
