From LeanImport Require Import Lean.

(* A taken lemma id at the lemma of a held decision itself, in an entry with several held-decision arguments (README,
   "Rocq ids", item 8): RLI434D_two_args__nat_eq_4 declared, then dumps/lean434/data.ndjson's lines before two_args (1
   to 2062), then two_args (2063): the lemma of the third pair's held decision takes that id after the nested lemmas
   (_1 to _3, tests/litarith_data_taken.v) and is refused, its message names the id, and that argument keeps Lean's
   term; the other arguments cast (3 transported). The refusal ends the third pair at 28,200 steps (counters of this
   file): at the cap 28199 every pair is declined and no line is written, at 28200 and 28201 the lemma is refused (an
   importer that places no lemma for the decision is declined at both caps), and then at the default cap. Each cap row
   imports the entry under Succeed, so that each sees the same state; each Pair Cap line carries
   #[warnings="-unknown-option"], as in tests/litarith_budget.v. tests/litarith_data_taken4.expect checks the logs. *)
(* r5 log lacks: "litarith_data_taken4_at.log" line 2063: RLI434D.two_args: the generated lemma RLI434D_two_args__nat_eq_4 is refused: its Rocq id is already declared in this module *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Definition RLI434D_two_args__nat_eq_4 := 0.
Redirect "litarith_data_taken4_lib.log" Lean Import "../dumps/lean434/data.ndjson" 1 2063.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 28199.
Redirect "litarith_data_taken4_lo.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 28200.
Redirect "litarith_data_taken4_at.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 28201.
Redirect "litarith_data_taken4_hi.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_data_taken4.log" Lean Import "../dumps/lean434/data.ndjson" 2063 2064.

(* r5 error: The reference RLI434D_two_args__nat_eq_6 was not found *)
Check RLI434D_two_args__nat_eq_6.
