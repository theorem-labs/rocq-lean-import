From LeanImport Require Import Lean.

(* Row X-require-exempt of the Rocq ids (README.md, "Rocq ids", item 9), with RLIN.Wm.g's library lazy: as
   tests/ids_order_reload_mg.v, but ids_order_saved_mgl saved RLIN.Wm.g undeclared under Lean Lazy Instantiation,
   while it held no key conflict, so the entry is not marked. Loading it meets the key conflict of RLIN.Wm, which
   already holds the name RLIN.Wm.g; instance 0 of RLIN.Wm.g is exempt, its saved entry not marked. So the export that
   then asks for RLIN.Wm.g at instance 0 (dumps/lean434/ids_wm_fg.ndjson, line 60, RLIN.useWmg) is accepted, as
   without lazy mode: this module declares RLIN.Wm.g from that entry, under its own id, which ids_order_saved_m1's
   projection holds in its own module only. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_mgl_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_mgl_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_mgl_require_g.log" From Test Require ids_order_saved_mgl.
Redirect "ids_order_reload_mgl.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 58.
Redirect "ids_order_reload_mgl_map.log" Lean Print Ids.
