From LeanImport Require Import Lean.

(* Row X-lazy-inst-up of the Rocq ids (README.md, "Rocq ids", item 9), the second exception lazy mode makes, under
   Lean Upfront Instantiation: this module loads ids_order_saved_wup, then ids_order_saved_wkv, which records the key
   conflict of RLIN.Wk. The export that then asks for RLIN.Wk at instance 1 (dumps/lean434/ids_wk_u2.ndjson, line 185,
   RLIN.useWk2) is refused, where without lazy mode the library declared every instance
   (tests/ids_order_reload_wupn.v). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wup_require_u.log" From Test Require ids_order_saved_wup.
Redirect "ids_order_reload_wup_require_v.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_reload_wup.log" Lean Import "../dumps/lean434/ids_wk_u2.ndjson" 185.
Redirect "ids_order_reload_wup_map.log" Lean Print Ids.
