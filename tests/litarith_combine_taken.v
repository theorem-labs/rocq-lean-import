From LeanImport Require Import Lean.

(* A taken lemma id at a held decision (README, "Rocq ids", item 8): dumps/lean434/combine.ndjson's lines before
   comb_min_false (1 to 2231), then RLI434CB_comb_min_false__nat_eq_3, the id of the lemma constant that
   comb_min_false's held decision places, declared before comb_min_false (2232) is imported, as
   tests/transport_work.v declares RLI434W_names__nat_eq_1: the lemma is refused, its message names the id, and
   the argument keeps Lean's term (no transported line). A file of its own, so that the rows of
   tests/litarith_combine.v import the export with no id taken. tests/litarith_combine_taken.expect checks the
   logs. *)
(* r5 log lacks: "litarith_combine_taken.log" line 2232: RLI434CB.comb_min_false: the generated lemma RLI434CB_comb_min_false__nat_eq_3 is refused: its Rocq id is already declared in this module *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_combine_taken_lib.log" Lean Import "../dumps/lean434/combine.ndjson" 1 2232.
Definition RLI434CB_comb_min_false__nat_eq_3 := 0.
Redirect "litarith_combine_taken.log" Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.

(* r5 error: The reference RLI434CB_comb_min_false__nat_eq_2 was not found *)
Check RLI434CB_comb_min_false__nat_eq_2.
