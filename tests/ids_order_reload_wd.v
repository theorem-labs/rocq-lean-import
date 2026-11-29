From LeanImport Require Import Lean.

(* Row X-lazy-later-d of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_wd, which never loads
   ids_order_saved_mf, saved RLIN.Wm.g, in projection form, under Lean Lazy Instantiation, not marked; this module
   loads it after ids_order_saved_m1 and ids_order_saved_mf, which record the key conflict of RLIN.Wm. The export that
   then uses RLIN.Wm.g at instance 0 (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is accepted, RLIN.Wm.g
   declared here from that entry, as in tests/ids_order_reload_wdn.v, its twin without lazy mode, where the library
   declared it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wd_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wd_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wd_require_d.log" From Test Require ids_order_saved_wd.
Redirect "ids_order_reload_wd.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wd_map.log" Lean Print Ids.
