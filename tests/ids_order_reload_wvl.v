From LeanImport Require Import Lean.

(* Row X-lazy-require-0-s of the Rocq ids (README.md, "Rocq ids", item 9), the case of S of the first exception lazy
   mode makes (an id the module that uses the entry already holds): ids_order_saved_l1 saved RLIN.Wk (its field keyed
   by name) and ids_order_saved_wkvl the entry RLIN.Wk.v, not in projection form, both under Lean Lazy Instantiation,
   undeclared and not marked; loading the second records the key conflict, and instance 0 of both is exempt. The
   export that uses RLIN.Wk.v first (dumps/lean434/ids_wk_v0.ndjson, line 187, RLIN.useWkv) declares it here, under
   its id RLIN_Wk_v; the one that then uses RLIN.Wk at instance 0 (line 183, RLIN.useWk) is refused: the projection's
   id RLIN_Wk_v is already declared in this module. Without lazy mode each library declared its entry in its own
   module, and both uses are accepted (tests/ids_order_reload_wv.v). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wvl_require_l1.log" From Test Require ids_order_saved_l1.
Redirect "ids_order_reload_wvl_require_v.log" From Test Require ids_order_saved_wkvl.
Redirect "ids_order_reload_wvl_v.log" Lean Import "../dumps/lean434/ids_wk_v0.ndjson" 184.
Redirect "ids_order_reload_wvl.log" Lean Import "../dumps/lean434/ids_wk_v0.ndjson" 183 184.
Redirect "ids_order_reload_wvl_map.log" Lean Print Ids.
