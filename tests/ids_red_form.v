From LeanImport Require Import Lean.

(* Rows J-index, J-univ and J-params of the Rocq ids (README.md, "Rocq ids", item 6): dumps/lean434/ids_planted_form.ndjson
   plants three values that differ from the projection function in one point each, their types the projection's:
   RLINI.x projects field 1, RLINU.x's binder takes RLINU's universes swapped, RLINO.x's binder RLINO's parameters
   swapped. None is in projection form: each field is keyed by index, and each entry is a definition of its own. *)
Set Lean Error Mode "Skip".
Redirect "ids_red_form.log" Lean Import "../dumps/lean434/ids_planted_form.ndjson".
Redirect "ids_red_form_map.log" Lean Print Ids.
Check RLINI_x.
Check RLINI_y.
Check RLINI__m0.
