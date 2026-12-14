From LeanImport Require Import Lean.

(* Row X-require-exempt of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode: three libraries that never
   loaded each other. ids_order_saved_m1 declares RLIN.Wm, both fields keyed by name; ids_order_saved_mf brings
   RLIN.Wm.f and ids_order_saved_mg brings RLIN.Wm.g, each not in projection form and declared at instance 0 by its
   library. Loading mf records the key conflict of RLIN.Wm on both names, RLIN.Wm.g with no entry yet; loading mg
   meets it again with RLIN.Wm.g's entry. The export that then asks for RLIN.Wm.g at instance 0
   (dumps/lean434/ids_wm_fg.ndjson, line 60, RLIN.useWmg) is accepted with mg's constant.
   tests/ids_order_reload_mgl.v meets the same under lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_mg_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_mg_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_mg_require_g.log" From Test Require ids_order_saved_mg.
Redirect "ids_order_reload_mg.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 58.
Redirect "ids_order_reload_mg_map.log" Lean Print Ids.
