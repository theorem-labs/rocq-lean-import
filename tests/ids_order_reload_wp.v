From LeanImport Require Import Lean.

(* Row X-lazy-later of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_wp saved RLIN.Wm.g, in projection
   form, under Lean Lazy Instantiation before it loaded ids_order_saved_mf, so the entry is not marked; this module
   loads it (with ids_order_saved_m1 and ids_order_saved_mf), then ids_order_saved_mf2, which meets the key conflict
   of RLIN.Wm again but does not bring RLIN.Wm.g. The export that then uses RLIN.Wm.g at instance 0
   (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is accepted, RLIN.Wm.g declared here from that entry and
   bound to the projection of ids_order_saved_m1, as in tests/ids_order_reload_wpn.v, its twin without lazy mode,
   where the library declared it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wp_require_p.log" From Test Require ids_order_saved_wp.
Redirect "ids_order_reload_wp_require_f2.log" From Test Require ids_order_saved_mf2.
Redirect "ids_order_reload_wp.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wp_map.log" Lean Print Ids.
