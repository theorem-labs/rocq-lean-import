From LeanImport Require Import Lean.

(* Row X-lazy-inst of the Rocq ids (README.md, "Rocq ids", item 9), the second exception lazy mode makes: this module
   loads ids_order_saved_wi, which saved RLIN.Wk and RLIN.useWk (asking for RLIN.Wk at instance 1) under Lean Lazy
   Instantiation, undeclared, then ids_order_saved_wkv, which records the key conflict of RLIN.Wk. The export that
   then asks for RLIN.Wk at instance 1 (dumps/lean434/ids_wk_u2.ndjson, line 185, RLIN.useWk2) is refused: lazy mode
   declares in the module that uses it only the instances asked there, and instance 1, which is no exempt instance, is
   first asked here, after the conflict. Without lazy mode the library declared it (tests/ids_order_reload_win.v). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wi_require_i.log" From Test Require ids_order_saved_wi.
Redirect "ids_order_reload_wi_require_v.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_reload_wi.log" Lean Import "../dumps/lean434/ids_wk_u2.ndjson" 185.
Redirect "ids_order_reload_wi_map.log" Lean Print Ids.
