From LeanImport Require Import Lean.

(* A taken lemma id at the lemma of a held decision itself (README, "Rocq ids", item 8; "Transport of proof arguments
   across Nat literals": a decision's constructor is placed by a lemma of its own): dumps/lean434/combine.ndjson's lines
   before comb_min_false (1 to 2231), then RLI434CB_comb_min_false__nat_eq_4 declared, the id that the lemma of
   comb_min_false's held decision takes after its nested lemmas (_1 to _3, tests/litarith_combine_taken.v), then
   comb_min_false (2232): that lemma is refused, its message names the id, and the argument keeps Lean's term (no
   transported line). The refusal ends the pair at 32,473 steps (counters of this file), before the pair's own lemma:
   at the cap 32472 the pair is declined and no line is written, at 32473 and 32474 the lemma is refused (an importer
   that places no lemma for the decision is declined at both caps), and then at the default cap. The pair needed
   32,504 steps before open places: the test of the entry's type, 31 steps that the held decision paid inside the
   pair, is paid before it since, at the first place the walk keeps whole (README, "Lean Transport Step Budget").
   Each cap row imports the entry under Succeed, so that each sees the same state; each Pair Cap line carries
   #[warnings="-unknown-option"], as in tests/litarith_budget.v. tests/litarith_combine_taken4.expect checks the logs. *)
(* r5 log lacks: "litarith_combine_taken4_at.log" line 2232: RLI434CB.comb_min_false: the generated lemma RLI434CB_comb_min_false__nat_eq_4 is refused: its Rocq id is already declared in this module *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_combine_taken4_lib.log" Lean Import "../dumps/lean434/combine.ndjson" 1 2232.
Definition RLI434CB_comb_min_false__nat_eq_4 := 0.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 32472.
Redirect "litarith_combine_taken4_lo.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 32473.
Redirect "litarith_combine_taken4_at.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 32474.
Redirect "litarith_combine_taken4_hi.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_combine_taken4.log" Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.

Redirect "litarith_combine_taken4_kept.log" Lean Import "../dumps/lean434/combine.ndjson" 2233 2243.
(* r5 error: The reference RLI434CB_comb_min_true__nat_eq_3 was not found *)
Check RLI434CB_comb_min_true__nat_eq_3.
