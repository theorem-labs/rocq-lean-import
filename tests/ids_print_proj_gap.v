From LeanImport Require Import Lean.

(* Row P-proj-gap of the Rocq ids (README.md, "Lean Print Ids"): Lean Print Ids lists a projection of S at an
   instance only where S has it. dumps/lean434/ids_ws_b.ndjson declares RLIN.Ws (a proposition whose one field
   x : α is keyed by name) at instance 0, where the field is relevant, so RLIN.Ws is no record and has no
   projection there; then RLIN.useWs asks for RLIN.Ws at instance 1, where the field is a proof and RLIN.Ws is a
   record with the projection RLIN_Ws_x__i1. The map has no projection line of RLIN.Ws at 0, and the line of 1. *)
Set Lean Error Mode "Skip".
Redirect "ids_print_proj_gap.log" Lean Import "../dumps/lean434/ids_ws_b.ndjson".
Redirect "ids_print_proj_gap_map.log" Lean Print Ids.
