From LeanImport Require Import Lean.
From Test Require ids_order_saved_c.

(* Row X-require-inst of the Rocq ids (README.md, "Rocq ids", item 9): the keys of RLIN.Wu, kept with the loaded
   library, hold at every instance. RLIN.Wu.v, not in projection form, is refused at instance 0, and RLIN.Wu at
   instance 1, declared here, keys its field by name all the same. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_c.log" Lean Import "../dumps/lean434/ids_wu_b.ndjson".
Redirect "ids_order_reload_c_map.log" Lean Print Ids.
Check RLIN_Wu_v__i1.
Check RLIN_useWu.
