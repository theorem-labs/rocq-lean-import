From LeanImport Require Import Lean.

(* Row X-lazy-kept-out of the Rocq ids (README.md, "Rocq ids", item 9): this module loads ids_order_saved_m1, whose
   keys of RLIN.Wm, both fields keyed by name, it then holds ([field_keys]), then ids_order_saved_m1l and
   ids_order_saved_m2l, so that its saved entry of RLIN.Wm is ids_order_saved_m2l's, then ids_order_saved_mf
   (RLIN.Wm.f, not in projection form). ids_order_saved_wko's leaf, which holds every binding of that library, brings
   the same entry of RLIN.Wm, which changes nothing, its record of RLIN.Wm, which replaces the one here, and its
   marked entry RLIN.Wm.f, which does not replace ids_order_saved_mf's and so changes nothing either: check (B) does
   not read it, where it would meet the keys this module holds, keying that field by name. So the record stays
   ids_order_saved_wko's, the Require warns of no entry of ids_order_saved_wko, and RLIN.Wm.f stays
   ids_order_saved_mf's, as in tests/ids_order_reload_wkon.v, its twin without lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wko_require_1.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wko_require_1l.log" From Test Require ids_order_saved_m1l.
Redirect "ids_order_reload_wko_require_2l.log" From Test Require ids_order_saved_m2l.
Redirect "ids_order_reload_wko_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wko_require_k.log" From Test Require ids_order_saved_wko.
Redirect "ids_order_reload_wko_map.log" Lean Print Ids.
