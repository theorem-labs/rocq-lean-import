From LeanImport Require Import Lean.

(* The step budget at an entry whose last payment is a BitVec pair's Fin cast (gbv-table.md, rows BV-step and
   BV-total), in this file's order (the lemma cache of the file changes the count: each cached lemma looked at is a
   step), dumps/lean434/bvfin.ndjson's library lines first:
   - BV-step: sh_w32_k6 (20689), one proof argument, its part P = 21827 steps: the stop line at P - 1, the cast at P,
     P + 1 and the default (Lean Transport Step Budget is the budget of each part).
   - BV-hole: shl_w32_k12 (20941), whose pair is sh_w32_k12's (20704, imported first at the default budget), so that
     its part, P' = 19535 steps, is the walk, fin_hole's reading of the two Fin values (the divisor through
     BitVec.toNat), the cached lemma and the cast, with no lemma built: the stop line at P' - 1, the cast at P',
     P' + 1 and the default. A stop line does not say where in the part the pass stopped, so no row isolates
     fin_hole's charge from the cast's; both rows move when either does (mutants gbv-read-free and the f7 ones).
   - BV-total: tot12 (21727), twelve proof arguments, one Fin cast each (k = 1 to 12, twelve lemmas), the entry's
     total T = 477,329 steps, its largest part 29,205: at N = 47733 the twelve cast, at N - 1 the pass stops
     for the total, and at N + 1 and at the default the twelve cast.
   P, P' and N moved with open places (README, "Lean Transport Step Budget": at each place where the two types differ
   in shape the part also pays for the test of the entry's type and of whether each side is closed): P from 21,652,
   P' from 19,360 (23 steps more each), N from 47,602 (T from 476,018, its first argument's part 22 steps more), each
   measured with step counters in this file's order.
   The kernel's check of Lean's value after a stop outlasts the 20 s limit at width 32. tests/bvfin_budget.expect
   checks the logs.
   With the rule of dependent places (README, "Transport of proof arguments across Nat literals": each cast first
   reads the places of its holes) the budgets of this file moved, each measured with step counters in this file's
   order: hole_part 19,535 from 19,385; step_part 21,827 from 21,675; total_part 47,733 from 47,605 (T 477,329 from
   476,044). *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Redirect "bvfin_budget_lib.log" Lean Import "../dumps/lean434/bvfin.ndjson" 1 20465.
Set Lean Transport Step Budget 21826.
Redirect "bvfin_budget_step_stop.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 20689 20690.
Set Lean Transport Step Budget 21827.
Redirect "bvfin_budget_step_part.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 20689 20690.
Set Lean Transport Step Budget 21828.
Redirect "bvfin_budget_step_over.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 20689 20690.
Unset Lean Transport Step Budget.
Redirect "bvfin_budget_step.log" Lean Import "../dumps/lean434/bvfin.ndjson" 20689 20690.
Redirect "bvfin_budget_hole_lib.log" Lean Import "../dumps/lean434/bvfin.ndjson" 20704 20705.
Redirect "bvfin_budget_hole_deps.log" Lean Import "../dumps/lean434/bvfin.ndjson" 20724 20941.
Set Lean Transport Step Budget 19534.
Redirect "bvfin_budget_hole_stop.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 20941 20942.
Set Lean Transport Step Budget 19535.
Redirect "bvfin_budget_hole_part.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 20941 20942.
Set Lean Transport Step Budget 19536.
Redirect "bvfin_budget_hole_over.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 20941 20942.
Unset Lean Transport Step Budget.
Redirect "bvfin_budget_hole.log" Lean Import "../dumps/lean434/bvfin.ndjson" 20941 20942.
Set Lean Transport Step Budget 47732.
Redirect "bvfin_budget_total_stop.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 21727 21728.
Set Lean Transport Step Budget 47733.
Redirect "bvfin_budget_total_part.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 21727 21728.
Set Lean Transport Step Budget 47734.
Redirect "bvfin_budget_total_over.log" Succeed Lean Import "../dumps/lean434/bvfin.ndjson" 21727 21728.
Unset Lean Transport Step Budget.
Redirect "bvfin_budget_total.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21727 21728.
