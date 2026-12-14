From LeanImport Require Import Lean.

(* Row X-lazy-require-0-s of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode: as
   tests/ids_order_reload_wvl.v, but ids_order_saved_g declared RLIN.Wk with its projection RLIN_Wk_v in its own
   module, and ids_order_saved_wkv declared its entry RLIN.Wk.v in its own; loading the second records the key
   conflict. The export that uses RLIN.Wk.v (dumps/lean434/ids_wk_v0.ndjson, line 187, RLIN.useWkv) and the one that
   uses RLIN.Wk at instance 0 (line 183, RLIN.useWk) are both accepted, with the libraries' constants. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wv_require_g.log" From Test Require ids_order_saved_g.
Redirect "ids_order_reload_wv_require_v.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_reload_wv_v.log" Lean Import "../dumps/lean434/ids_wk_v0.ndjson" 184.
Redirect "ids_order_reload_wv.log" Lean Import "../dumps/lean434/ids_wk_v0.ndjson" 183 184.
Redirect "ids_order_reload_wv_map.log" Lean Print Ids.
