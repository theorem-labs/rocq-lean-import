From LeanImport Require Import Lean.

(* Row X-require-exempt-leaf of the Rocq ids (README.md, "Rocq ids", item 9): this module loads ids_order_saved_m1
   and ids_order_saved_mf, which records the key conflict of RLIN.Wm on RLIN.Wm.f and RLIN.Wm.g, then
   ids_order_saved_mf2, whose entry RLIN.Wm.f replaces ids_order_saved_mf's, then ids_order_saved_mgpl, which never
   loaded ids_order_saved_mf2: its leaf brings ids_order_saved_mf's entry RLIN.Wm.f again, so its merge meets the
   conflict again, and its own entry RLIN.Wm.g, saved in lazy mode while it held the record, which its own record of
   RLIN.Wm names unexempted. RLIN.Wm.g stays unexempted, and the export that then uses it at instance 0
   (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is refused, as without lazy mode, where the library
   refused the entry when it saved it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_mgpo_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_mgpo_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_mgpo_require_f2.log" From Test Require ids_order_saved_mf2.
Redirect "ids_order_reload_mgpo_require_g.log" From Test Require ids_order_saved_mgpl.
Redirect "ids_order_reload_mgpo.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_mgpo_map.log" Lean Print Ids.
