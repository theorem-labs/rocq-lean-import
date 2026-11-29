From LeanImport Require Import Lean.

(* Row X-lazy-two-saves of the Rocq ids (README.md, "Rocq ids", item 9), X then Y: this module loads
   ids_order_saved_m1 and ids_order_saved_mf (the key conflict of RLIN.Wm), then ids_order_saved_wd, whose entry
   RLIN.Wm.g, saved under Lean Lazy Instantiation before it held any conflict, is not marked, then ids_order_saved_wl,
   which never loaded ids_order_saved_wd and whose entry RLIN.Wm.g, saved lazily under the key conflict, is marked: a
   marked entry does not replace an unmarked one. The export that then uses RLIN.Wm.g at instance 0
   (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is accepted, RLIN.Wm.g declared here from
   ids_order_saved_wd's entry, as in tests/ids_order_reload_wxyn.v, its twin without lazy mode, where
   ids_order_saved_wln saved no entry RLIN.Wm.g. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wxy_require_0.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wxy_require_1.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wxy_require_2.log" From Test Require ids_order_saved_wd.
Redirect "ids_order_reload_wxy_require_3.log" From Test Require ids_order_saved_wl.
Redirect "ids_order_reload_wxy.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wxy_map.log" Lean Print Ids.
