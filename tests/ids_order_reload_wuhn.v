From LeanImport Require Import Lean.

(* Row X-lazy-failed-held of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode, the twin of
   tests/ids_order_reload_wuh.v: this module holds RLIN.Wm.g, which ids_order_saved_wdn declared, but
   ids_order_saved_wun refused RLIN.useWmgp and saved no entry of it, so the export line that uses it
   (dumps/lean434/ids_wm_gp2.ndjson, line 72, RLIN.useWmgp2) is refused, RLIN.useWmgp missing. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wuhn_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wuhn_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wuhn_require_d.log" From Test Require ids_order_saved_wdn.
Redirect "ids_order_reload_wuhn_require_u.log" From Test Require ids_order_saved_wun.
Redirect "ids_order_reload_wuhn.log" Lean Import "../dumps/lean434/ids_wm_gp2.ndjson" 70.
Redirect "ids_order_reload_wuhn_map.log" Lean Print Ids.
