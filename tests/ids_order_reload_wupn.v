From LeanImport Require Import Lean.

(* Row X-lazy-inst-up of the Rocq ids (README.md, "Rocq ids", item 9), the twin of tests/ids_order_reload_wup.v
   without lazy mode: ids_order_saved_wupn declared RLIN.Wk at instance 1 under Lean Upfront Instantiation, so after
   ids_order_saved_wkv the export that asks for that instance (dumps/lean434/ids_wk_u2.ndjson, line 185, RLIN.useWk2)
   is accepted with that constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wupn_require_u.log" From Test Require ids_order_saved_wupn.
Redirect "ids_order_reload_wupn_require_v.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_reload_wupn.log" Lean Import "../dumps/lean434/ids_wk_u2.ndjson" 185.
Redirect "ids_order_reload_wupn_map.log" Lean Print Ids.
