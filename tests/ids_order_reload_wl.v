From LeanImport Require Import Lean.

(* Row X-lazy-second-leaf of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_wl saved RLIN.Wm.g, in
   projection form, under Lean Lazy Instantiation, in its second import, while it held the key conflict of RLIN.Wm, so
   the entry carries the mark of that refusal, and that leaf holds no record of RLIN.Wm. This module loads it after
   ids_order_saved_m1 and ids_order_saved_mf; the export that then uses RLIN.Wm.g at instance 0
   (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is refused by the key conflict, as in
   tests/ids_order_reload_wln.v, its twin without lazy mode, where the library refused the entry when it saved it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wl_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wl_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wl_require_l.log" From Test Require ids_order_saved_wl.
Redirect "ids_order_reload_wl.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wl_map.log" Lean Print Ids.
