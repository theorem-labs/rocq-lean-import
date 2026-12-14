From LeanImport Require Import Lean.

(* Lets (README, "Transport of proof arguments across Nat literals", the item on lets): a let's value is
   transported to the let's declared type where its type differs from it, as an SProp argument is to its domain, when
   the let's type is a proposition. dumps/lean434/litarith_open.ndjson, the rows l_* (dumps/lean434/src/RLI434Open.lean).
   - A closed pair of different heads, a constant against a literal (the shape of a corpus entry): l_pair, the value
     rfl at big = big where the let declares big = 8388608, big a constant whose body is 2 ^ 23 at Int; without the
     cast the kernel computes 2 ^ 23 on the unary Nat (past the 10 s limit at this suite's stack). l_openval: the
     same pair, the value a variable: a proof is cast whether or not it is closed, as an argument is.
   - An open place at a let (l_open): the value is cast along its own type, as an argument is.
   - Left as it is: two types that differ at a place that holds a variable and no closed sub-term with an operation
     (l_var); a relevant let, whose value the body reads (l_rel, a let whose type is data, Fin 100000 against the
     value's Fin (100 * 1000), inside a data definition: never cast); a pair that gets no lemma (l_no). The kernel
     converts each as without the pass.
   - A lemma the kernel refuses (l_refused, tests/litarith_open_planted.v): the let keeps Lean's value.
   - The limits: l_cap's pair casts from the cap 4679 on (below it the pair is declined, the let keeps Lean's value
     and the kernel computes 2 ^ 17); its part is 7280 steps, so that at the step budget 7280 - 1 the pass stops.
   - An entry with a relevant cast and a let's cast (l_rel_a): the relevant pass casts the let at the same place.
   - The cost of a let's cast site in the relevant pass (l_sites32: 32 proof lets, then one relevant argument at a
     Fin 5 place): the relevant pass records each let's site, so at the step budget 16185 it stops at 161,850 steps
     in total (each let keeps its cast from the SProp pass), and at 16186 and 16187 it casts the relevant argument.
   - Two lets, one in the other's value (l_nested): two casts, the inner one a site of its own, visited first. A
     proof let inside a data definition (l_data) is cast; an open place there (l_data_open) is not searched. A let
     whose declared type, walked, gets a relevant cast with no Fin place to match (l_rel_miss): the relevant pass
     misses the SProp pass's let cast and is dropped, and the let keeps that cast.
   - The inputs of this file's limits, each measured at the importer with open places and lets, the rows at N - 1, N
     and N + 1 checking each: LL = 4679 and PL = 7280 (l_cap's pair and part, read from the step counters of one
     import of the export at the defaults) and l_sites32's budget 16186 (its relevant pass's total, 161,860 steps,
     from the step counters of one import with no budget set).
   - The lines before the let rows (the first three imports below) hold o_rel_a, imported alone at 20 s, and
     o_rel_b, which times out at 10 s, as in tests/litarith_open.v.
   The importer that casts no let's value: l_pair, l_openval, l_rel_a, l_nested, l_data and l_sites32 are skipped
   at the time limit. tests/litarith_let.expect checks the logs.
   With the rule of dependent places (README, "Transport of proof arguments across Nat literals": each cast first
   reads the places of its holes) the budgets of this file moved, each measured with step counters in this file's
   order: budget_at 7,280 from 7,215; site_at 16,186 from 16,038. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_let_lib.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 1 22666.
Set Lean Entry Timeout 20.
Redirect "litarith_let_lib_rel_a.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22666 22667.
Set Lean Entry Timeout 10.
Redirect "litarith_let_lib_2.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22667 23414.
Redirect "litarith_let.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 23414 23623.
Set Lean Transport Pair Cap 4678.
Redirect "litarith_let_cap_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23624.
Set Lean Transport Pair Cap 4679.
Redirect "litarith_let_cap_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23624.
Set Lean Transport Pair Cap 4680.
Redirect "litarith_let_cap_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23624.
Unset Lean Transport Pair Cap.
Set Lean Transport Step Budget 7279.
Redirect "litarith_let_budget_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23624.
Set Lean Transport Step Budget 7280.
Redirect "litarith_let_budget_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23624.
Set Lean Transport Step Budget 7281.
Redirect "litarith_let_budget_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23624.
Unset Lean Transport Step Budget.
Redirect "litarith_let_tail.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 23623 23824.
Set Lean Transport Step Budget 16185.
Redirect "litarith_let_site_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23824 23825.
Set Lean Transport Step Budget 16186.
Redirect "litarith_let_site_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23824 23825.
Set Lean Transport Step Budget 16187.
Redirect "litarith_let_site_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 23824 23825.
Unset Lean Transport Step Budget.
Redirect "litarith_let_new.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 23824 23971.

(* l_pair's lemma is declared: before lets are cast the row is skipped and the id is not (ci/build-9.2-cut.sh
   --revert-fix). *)
(* r5 error: The reference RLI434O_l_pair__nat_eq_2 was not found *)
Check RLI434O_l_pair__nat_eq_2.
