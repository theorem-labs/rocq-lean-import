From LeanImport Require Import Lean.

(* Literal arithmetic and the step budget (README, "Lean Transport Step Budget"): every step of the evaluation is
   charged to the part, to the entry's total and to the pair's cap, which this file sets to 200000 (Set Lean
   Transport Pair Cap 200000., README "Lean Transport Pair Cap"), the cap every count below was measured at; the cap
   declines the pair (its steps stay in the argument's part, and no pair inside it is evaluated again). bud_total at
   the default budget, chain_8 and chain_9 run at the default cap and are undone after it (Succeed), so that the
   later counts stay those of 200000. Each Pair Cap line carries #[warnings="-unknown-option"], so that the file
   runs as before on an importer without that option (its row of tests/lean434_features.txt).
   dumps/lean434/litarith.ndjson: the
   definitions (lines 1 to 23878), the budget entries below by
   their own lines; dumps/lean434/litarith_deep.ndjson (litarith.ndjson and the lines of its row appended, from
   line 45911): the chain of 1218 constants of each side that row E-cap needs and the deep nest of row
   D-depth. Every budget below is measured from the counters of this file at every part's default budget (Job of
   its row in the port's report); the three runs of one entry are at its largest part - 1, at it and + 1. The held
   decisions of literal arithmetic (README) moved the parts of chain_fix, mod_65537, wait_op_op, pl_add_25, nd_3,
   nest_pair, lit_q8191 and lit_q8192 and bud_total_s's total (by 53 to 231 steps, 799 for the total): the earlier
   entries of this file declare more lemma constants, each cached lemma looked at is a step, and the pass's setup
   reads Lean's Decidable and False. A held decision valued once per pair, its own lemma placed as a constant, and
   the walk that returns a literal as it is moved them again: bud_tidy, chain_fix, wait_op_op and nest_pair need 8 to
   1,291 steps fewer (the literals of their normal forms are not walked), mod_65537, pl_add_25, nd_3, lit_q8191 and
   lit_q8192 20 to 26 more and bud_total_s's total 552 more (each decision's own lemma is one more cached lemma
   looked at), and chain_refused's pair casts under the file's cap. Open places (README, "Lean Transport Step
   Budget": at each place where the two types differ in shape the part also pays for the test of the entry's type,
   once per entry, and of whether each side is closed) moved them once more: the parts of bud_tidy, bud_dvd,
   bud_hold, lit_5000, chain_fix, mod_65537, wait_op_op, pl_add_25, nd_3, nest_pair, lit_q8191 and lit_q8192 need 12
   steps more, bud_total's declined part 1 more (its total 43 more), bud_total_s's total 33 more, and chain_refused's
   pair 12 fewer: the test of the entry's type, which its held decision paid inside the pair, now comes before it
   (the argument's part is the same).
   - E-step, B-part: bud_tidy (tidy_big's shape on terms of its own; its argument part 59,936), bud_dvd (dvd_256's shape;
     66,054) and bud_hold (h_operand's shape; 14,355): the stop line one step below the part, the cast at the part and
     above, and the cast at the default. The kernel's check of Lean's value, after a stop, outlasts the 10 s limit.
   - X-lit: lit_5000 (a held 65536 - 60536, where the importer's literal changes form) at its argument part 8,417.
   - B-part-declined (bud_total, the row B-total was before gcurl-table-g-q): thirty-three arguments each a pair of its own, next to an entry part smaller than one argument's:
     all the parts together take 2,781,190 steps; the part of the argument whose pair is declined at the cap is the
     largest, 337,818 (the last charge, a literal certificate's, takes the pair 90,806 past the cap), more than a
     tenth of the total, so that no N lets the total stop the pass first (gcurl-table-g-q.md): at N = 337,818 it casts
     32 of the arguments (the kernel then outlasts the 10 s limit on the declined one: the entry is skipped), at N - 1 the pass stops at that argument's part.
     At the default budget and the default cap its 33 pairs cast and the entry imports (undone after it).
   - E-loop (loop_head: Nat.repeat id 4294967296 0 on both sides, a fixpoint that does not end within the pair's
     cap), N-cap (nested_cap: the nested evaluation of a decide's proposition alone needs more than the cap), E-share
     (expo_share, the closed substitution's row: dupT applied 60 times, each argument shared
     by the two sons of the next, 2 ^ 60 nodes as a tree and 61 as a graph; the evaluation walks it as a tree and
     stops at the cap): no lemma and no line; the kernel converts the two sides (the first fields are the same term).
   - B-order-pair, B-total-pair: order_pair (one pair of more than the cap, in the entry's own result) at
     N = D + 200000, D the part's debit when the pair starts, and order_total (nine arguments of pairs declined at the
     cap, then the same pair in the result; ten fixtures, order_total to order_total_j, whose last argument's literal adds
     1 to S each (the entry's walk takes the literal whole), so that S + 200000 divides by 10: order_total_f) at N = (S + 200000) / 10, S the entry's total debit then: one charge takes
     the pair and the part (or the total) below zero together, and the part (or the total) is tested first, so the
     pass stops with its line.
   - E-cap, E-cap-next: the pair of a chain of constants (dl_1214 against dr_1214, behind a few applications of idl,
     idl2 and idl3 that adjust the count: cap_1214_23_3_2, cap_1214_25_2_2 and cap_1214_23_4_0, lines 98091, 98169
     and 98128): needs 200001 steps and is declined (cap_hi, no lemma), 200000 (cap_at) and 199999 (cap_lo) and
     casts. cap_next (dl_1217 and dl_811) puts the declined pair of the first with one of about two thirds of its
     steps in one argument: the second casts, the counter starting again at each outer pair. The count of an entry
     depends on the lemmas declared before it (the cache of a file), so the runs are in this order.
   - D-depth: deep_lo, deep_at and deep_hi, dwrap applied 9961, 9962 and 9963 times to a pair: the nesting the
     pass follows reaches 9999, 10000 and 10001 levels; the first two cast, the third stops the pass (nothing else
     descends into the evaluation: its own nesting is about 40 levels).
   - The proof's tree: proof_size (dupT applied 4 times over a held 70535 - 65536, so that the last round puts the
     literal 4999, about 10000 nodes as a tree, at 16 places of the final normal form): the pair's walks stay far
     below the cap, the tree size of its proof's evaluated terms does not, so it is declined (no lemma, no line).
   - A nest of declined pairs: nest_capped (nf1 (... (nf5 ncA)) against ng1 (... (ng5 100)), ncA's evaluation alone
     more than the cap, beside the Nat place 2 ^ 32 against 4294967296): the outermost pair is declined and no pair
     inside it is evaluated, so the Nat place casts (six declines would take the part past its budget).
   - A chain of waits (the lines 26220 to 26671 of litarith.ndjson, after every other range of this file, chain_fix
     last): chain_8 (26524), -(4096 * 117349959766017) + 1 + ... + 1 with 8 additions against its literal at Int,
     9 replacement rounds, and chain_9 (26537), 9 additions and 10 rounds: at 200000 their pairs are declined (every
     term their proofs place is paid, gcurl-table-g-p.md), and the kernel's check of Lean's term then overflows the
     stack or the limit, so the entries are skipped; at the default cap their pairs (290,283 and 332,755 steps in
     this file's order, chain_8 undone before chain_9) cast, so both run at the default cap, one after the other, each
     undone (litarith_budget_chain_8_d.log, litarith_budget_chain_9_d.log), the lines around them at 200000; chain_refused (26609), (if (0 : Int) ≤ 256 * 256 - 1 then 1 else 0, 65536 - 31) with the 256s
     written unary, a chain at the match of Decidable: the match is a held decision (README: the one match with
     parameters that a chain may wait through), and the pair, its decision's nested evaluation included, needs
     168,283 steps in this file's order (its literals are not walked and its decision is valued once), under the
     file's cap: the import of lines 26604 to 26652 runs under Succeed at the caps 168282 (the
     pair declined, no line), 168283 and 168284 (it casts), then for real at the file's cap 200000, where it casts
     (as at the default cap, tests/litarith_check.v).
   - A-step: chain_fix (26462), cond (isz (65536 - 1)) 0 1 in the pair's first field, a match on a fixpoint that
     waits on a held subtraction (one link, a step charged for it and for the base's test): its argument part is
     9,886 steps in this file's order: the stop line at 9,885, the cast at 9,886 and at 9,887, and at the default.
   tests/litarith_budget.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 200000.
Redirect "litarith_budget_lib.log" Lean Import "../dumps/lean434/litarith.ndjson" 1 23879.
Redirect "litarith_budget_defs_0.log" Lean Import "../dumps/lean434/litarith.ndjson" 24766 24782.
Redirect "litarith_budget_defs_1.log" Lean Import "../dumps/lean434/litarith.ndjson" 25340 25455.
Redirect "litarith_budget_defs_2.log" Lean Import "../dumps/lean434/litarith.ndjson" 25463 25661.
Redirect "litarith_budget_defs_3.log" Lean Import "../dumps/lean434/litarith.ndjson" 25669 25676.
Redirect "litarith_budget_defs_4.log" Lean Import "../dumps/lean434/litarith.ndjson" 25684 25696.
Redirect "litarith_budget_defs_5.log" Lean Import "../dumps/lean434/litarith.ndjson" 25732 25856.
Redirect "litarith_budget_defs_6.log" Lean Import "../dumps/lean434/litarith.ndjson" 25866 25885.
Redirect "litarith_budget_defs_7.log" Lean Import "../dumps/lean434/litarith.ndjson" 25981 25990.
Redirect "litarith_budget_defs_8.log" Lean Import "../dumps/lean434/litarith.ndjson" 25998 26014.
Redirect "litarith_budget_defs_9.log" Lean Import "../dumps/lean434/litarith.ndjson" 26022 26036.
Redirect "litarith_budget_defs_10.log" Lean Import "../dumps/lean434/litarith.ndjson" 26064 26071.
Redirect "litarith_budget_defs_11.log" Lean Import "../dumps/lean434/litarith.ndjson" 26077 26085.
Redirect "litarith_budget_defs_12.log" Lean Import "../dumps/lean434/litarith.ndjson" 26100 26133.
Redirect "litarith_budget_defs_13.log" Lean Import "../dumps/lean434/litarith.ndjson" 26146 26164.
Redirect "litarith_budget_defs_14.log" Lean Import "../dumps/lean434/litarith.ndjson" 26172 26192.

Redirect "litarith_budget_chain.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 85774 97964.
Redirect "litarith_budget_cap_next.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 98050 98051.
Redirect "litarith_budget_cap_hi.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 98091 98092.
Redirect "litarith_budget_cap_lo.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 98128 98129.
Redirect "litarith_budget_cap_at.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 98169 98170.
Redirect "litarith_budget_deep_lo.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 45911 45912.
Redirect "litarith_budget_deep_at.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 65841 65842.
Redirect "litarith_budget_deep_hi.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 85773 85774.

Set Lean Transport Step Budget 8417.
Redirect "litarith_budget_lit5000.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24337 24338.
Unset Lean Transport Step Budget.

Set Lean Transport Step Budget 59935.
Redirect "litarith_budget_bud_tidy_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24765 24766.
Set Lean Transport Step Budget 59936.
Redirect "litarith_budget_bud_tidy_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24765 24766.
Set Lean Transport Step Budget 59937.
Redirect "litarith_budget_bud_tidy_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24765 24766.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_bud_tidy.log" Lean Import "../dumps/lean434/litarith.ndjson" 24765 24766.

Set Lean Transport Step Budget 66053.
Redirect "litarith_budget_bud_dvd_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24796 24797.
Set Lean Transport Step Budget 66054.
Redirect "litarith_budget_bud_dvd_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24796 24797.
Set Lean Transport Step Budget 66055.
Redirect "litarith_budget_bud_dvd_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24796 24797.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_bud_dvd.log" Lean Import "../dumps/lean434/litarith.ndjson" 24796 24797.

Set Lean Transport Step Budget 14354.
Redirect "litarith_budget_bud_hold_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24804 24805.
Set Lean Transport Step Budget 14355.
Redirect "litarith_budget_bud_hold_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24804 24805.
Set Lean Transport Step Budget 14356.
Redirect "litarith_budget_bud_hold_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 24804 24805.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_bud_hold.log" Lean Import "../dumps/lean434/litarith.ndjson" 24804 24805.

Set Lean Transport Step Budget 337817.
Redirect "litarith_budget_bud_total_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 25339 25340.
Set Lean Transport Step Budget 337818.
Redirect "litarith_budget_bud_total_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 25339 25340.
Set Lean Transport Step Budget 337819.
Redirect "litarith_budget_bud_total_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 25339 25340.
Unset Lean Transport Step Budget.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_budget_bud_total.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 25339 25340.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 200000.

Redirect "litarith_budget_loop_head.log" Lean Import "../dumps/lean434/litarith.ndjson" 25462 25463.
Redirect "litarith_budget_nested_cap.log" Lean Import "../dumps/lean434/litarith.ndjson" 25668 25669.
Redirect "litarith_budget_expo_share.log" Lean Import "../dumps/lean434/litarith.ndjson" 25865 25866.

Set Lean Transport Step Budget 200983.
Redirect "litarith_budget_order_pair.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 25683 25684.
Unset Lean Transport Step Budget.

Redirect "litarith_budget_keep9.log" Lean Import "../dumps/lean434/litarith.ndjson" 25695 25696.
Set Lean Transport Step Budget 201218.
Redirect "litarith_budget_order_total.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 25932 25933.
Unset Lean Transport Step Budget.

Redirect "litarith_budget_proof_size.log" Lean Import "../dumps/lean434/litarith.ndjson" 26146 26172.
Redirect "litarith_budget_nest_capped.log" Lean Import "../dumps/lean434/litarith.ndjson" 26172 26220.

(* A chain of waits: the lines 26220 to 26671 of dumps/lean434/litarith.ndjson, every line of them but the theorem
   lines of tests/litarith_eval.v and tests/litarith_dvd.v, then chain_fix (26462 to 26463) at its budgets. *)
Redirect "litarith_budget_chain_0.log" Lean Import "../dumps/lean434/litarith.ndjson" 26220 26456.
Redirect "litarith_budget_chain_1.log" Lean Import "../dumps/lean434/litarith.ndjson" 26457 26462.
Redirect "litarith_budget_chain_2.log" Lean Import "../dumps/lean434/litarith.ndjson" 26463 26468.
Redirect "litarith_budget_chain_3.log" Lean Import "../dumps/lean434/litarith.ndjson" 26469 26488.
Redirect "litarith_budget_chain_4.log" Lean Import "../dumps/lean434/litarith.ndjson" 26489 26501.
Redirect "litarith_budget_chain_5.log" Lean Import "../dumps/lean434/litarith.ndjson" 26502 26524.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_budget_chain_8_d.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26524 26525.
Redirect "litarith_budget_chain_9_d.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26537 26538.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 200000.
Redirect "litarith_budget_chain_6.log" Lean Import "../dumps/lean434/litarith.ndjson" 26546 26553.
Redirect "litarith_budget_chain_7.log" Lean Import "../dumps/lean434/litarith.ndjson" 26554 26561.
Redirect "litarith_budget_chain_8.log" Lean Import "../dumps/lean434/litarith.ndjson" 26562 26567.
Redirect "litarith_budget_chain_9.log" Lean Import "../dumps/lean434/litarith.ndjson" 26568 26573.
Redirect "litarith_budget_chain_10.log" Lean Import "../dumps/lean434/litarith.ndjson" 26574 26579.
Redirect "litarith_budget_chain_11.log" Lean Import "../dumps/lean434/litarith.ndjson" 26580 26589.
Redirect "litarith_budget_chain_12.log" Lean Import "../dumps/lean434/litarith.ndjson" 26590 26597.
Redirect "litarith_budget_chain_13.log" Lean Import "../dumps/lean434/litarith.ndjson" 26598 26603.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 168282.
Redirect "litarith_budget_chain_14_lo.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26604 26653.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 168283.
Redirect "litarith_budget_chain_14_at.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26604 26653.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 168284.
Redirect "litarith_budget_chain_14_hi.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26604 26653.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 200000.
Redirect "litarith_budget_chain_14.log" Lean Import "../dumps/lean434/litarith.ndjson" 26604 26653.
Redirect "litarith_budget_chain_15.log" Lean Import "../dumps/lean434/litarith.ndjson" 26654 26659.
Redirect "litarith_budget_chain_16.log" Lean Import "../dumps/lean434/litarith.ndjson" 26660 26671.

Set Lean Transport Step Budget 9885.
Redirect "litarith_budget_chain_fix_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26462 26463.
Set Lean Transport Step Budget 9886.
Redirect "litarith_budget_chain_fix_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26462 26463.
Set Lean Transport Step Budget 9887.
Redirect "litarith_budget_chain_fix_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26462 26463.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_chain_fix.log" Lean Import "../dumps/lean434/litarith.ndjson" 26462 26463.

(* G-a1's step rows (gcurl-table-a1.md §2e): mod_65537 (the remainder certificate) and wait_op_op (an
   operation over a waiting operation), each at its argument part P - 1, P, P + 1 in this file's order,
   after the definitions of lines 26672 to 26993. *)
Redirect "litarith_budget_ga1_d0.log" Lean Import "../dumps/lean434/litarith.ndjson" 26672 26747.
Redirect "litarith_budget_ga1_d1.log" Lean Import "../dumps/lean434/litarith.ndjson" 26748 26755.
Redirect "litarith_budget_ga1_d2.log" Lean Import "../dumps/lean434/litarith.ndjson" 26756 26763.
Redirect "litarith_budget_ga1_d3.log" Lean Import "../dumps/lean434/litarith.ndjson" 26764 26771.
Redirect "litarith_budget_ga1_d4.log" Lean Import "../dumps/lean434/litarith.ndjson" 26772 26779.
Redirect "litarith_budget_ga1_d5.log" Lean Import "../dumps/lean434/litarith.ndjson" 26780 26787.
Redirect "litarith_budget_ga1_d6.log" Lean Import "../dumps/lean434/litarith.ndjson" 26788 26795.
Redirect "litarith_budget_ga1_d7.log" Lean Import "../dumps/lean434/litarith.ndjson" 26796 26853.
Redirect "litarith_budget_ga1_d8.log" Lean Import "../dumps/lean434/litarith.ndjson" 26854 26861.
Redirect "litarith_budget_ga1_d9.log" Lean Import "../dumps/lean434/litarith.ndjson" 26862 26867.
Redirect "litarith_budget_ga1_d10.log" Lean Import "../dumps/lean434/litarith.ndjson" 26868 26873.
Redirect "litarith_budget_ga1_d11.log" Lean Import "../dumps/lean434/litarith.ndjson" 26874 26881.
Redirect "litarith_budget_ga1_d12.log" Lean Import "../dumps/lean434/litarith.ndjson" 26882 26889.
Redirect "litarith_budget_ga1_d13.log" Lean Import "../dumps/lean434/litarith.ndjson" 26890 26931.
Redirect "litarith_budget_ga1_d14.log" Lean Import "../dumps/lean434/litarith.ndjson" 26932 26943.
Redirect "litarith_budget_ga1_d15.log" Lean Import "../dumps/lean434/litarith.ndjson" 26944 26955.
Redirect "litarith_budget_ga1_d16.log" Lean Import "../dumps/lean434/litarith.ndjson" 26956 26964.
Redirect "litarith_budget_ga1_d17.log" Lean Import "../dumps/lean434/litarith.ndjson" 26965 26993.
Set Lean Transport Step Budget 14359.
Redirect "litarith_budget_mod_65537_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26747 26748.
Set Lean Transport Step Budget 14360.
Redirect "litarith_budget_mod_65537_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26747 26748.
Set Lean Transport Step Budget 14361.
Redirect "litarith_budget_mod_65537_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26747 26748.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_mod_65537.log" Lean Import "../dumps/lean434/litarith.ndjson" 26747 26748.
Set Lean Transport Step Budget 12398.
Redirect "litarith_budget_wait_op_op_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26861 26862.
Set Lean Transport Step Budget 12399.
Redirect "litarith_budget_wait_op_op_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26861 26862.
Set Lean Transport Step Budget 12400.
Redirect "litarith_budget_wait_op_op_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26861 26862.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_wait_op_op.log" Lean Import "../dumps/lean434/litarith.ndjson" 26861 26862.

(* G-p's rows (gcurl-table-g-p.md §2a), after their definitions (lines 26994 to 27230): the planted pairs, a
   chain 65536 + 1 + ... + 1 of K additions held as one operation, whose certificate places the rest of the
   chain at each step, every place paid: pl_add_25 at its argument part P - 1, P, P + 1 in this file's order,
   and pl_add_100, declined at the pair's cap (no lemma; the kernel converts the two terms). *)
Redirect "litarith_budget_gp_d0.log" Lean Import "../dumps/lean434/litarith.ndjson" 26994 27061.
Set Lean Transport Step Budget 26691.
Redirect "litarith_budget_pl_add_25_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27061 27062.
Set Lean Transport Step Budget 26692.
Redirect "litarith_budget_pl_add_25_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27061 27062.
Set Lean Transport Step Budget 26693.
Redirect "litarith_budget_pl_add_25_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27061 27062.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_pl_add_25.log" Lean Import "../dumps/lean434/litarith.ndjson" 27061 27062.
Redirect "litarith_budget_gp_d1.log" Lean Import "../dumps/lean434/litarith.ndjson" 27062 27231.
Redirect "litarith_budget_pl_add_100.log" Lean Import "../dumps/lean434/litarith.ndjson" 27231 27232.

(* G-p's rows of its review (gcurl-table-g-p.md §2a, §2d), after their definitions (lines 27239 to 27289): ND,
   nd_3, a nested division 524288 / 2 / 2 / 2 (each dividend the division before: certify_div places the
   certificate of its dividend twice, each place paid), and NP, nest_pair, a nested pair (a held decide of an
   equality at Nat x Nat and one of an Int comparison, each proved by a pair nested in the outer one, whose own
   two terms are paid at every place, over Lean's Nat.div through the bridge), each at its argument part P - 1,
   P, P + 1 in this file's order. *)
Redirect "litarith_budget_gp_d2.log" Lean Import "../dumps/lean434/litarith.ndjson" 27239 27250.
Set Lean Transport Step Budget 58282.
Redirect "litarith_budget_nd_3_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27250 27251.
Set Lean Transport Step Budget 58283.
Redirect "litarith_budget_nd_3_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27250 27251.
Set Lean Transport Step Budget 58284.
Redirect "litarith_budget_nd_3_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27250 27251.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_nd_3.log" Lean Import "../dumps/lean434/litarith.ndjson" 27250 27251.
Redirect "litarith_budget_gp_d3.log" Lean Import "../dumps/lean434/litarith.ndjson" 27251 27290.
Set Lean Transport Step Budget 69690.
Redirect "litarith_budget_nest_pair_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27290 27291.
Set Lean Transport Step Budget 69691.
Redirect "litarith_budget_nest_pair_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27290 27291.
Set Lean Transport Step Budget 69692.
Redirect "litarith_budget_nest_pair_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27290 27291.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_nest_pair.log" Lean Import "../dumps/lean434/litarith.ndjson" 27290 27291.

(* G-q's step rows (gcurl-table-g-q.md §2), after the definitions of lines 27291 to 27402: lit_q8191 (65536 + 8191
   beside the replacement field, the literal 8191 below small_literal, certified by refl_cert) and lit_q8192 (65536 +
   8192, two literals certified by lit_cert, one of them twice), each at its argument part P - 1, P, P + 1 in this
   file's order, lit_q8191's runs each undone after it (Succeed), so that its lemmas leave lit_q8192's count as it
   was. *)
Redirect "litarith_budget_gq_d0.log" Lean Import "../dumps/lean434/litarith.ndjson" 27291 27395.
Set Lean Transport Step Budget 8880.
Redirect "litarith_budget_lit_q8191_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27395 27396.
Set Lean Transport Step Budget 8881.
Redirect "litarith_budget_lit_q8191_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27395 27396.
Set Lean Transport Step Budget 8882.
Redirect "litarith_budget_lit_q8191_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27395 27396.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_lit_q8191.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27395 27396.
Redirect "litarith_budget_gq_d1.log" Lean Import "../dumps/lean434/litarith.ndjson" 27396 27403.
Set Lean Transport Step Budget 10190.
Redirect "litarith_budget_lit_q8192_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27403 27404.
Set Lean Transport Step Budget 10191.
Redirect "litarith_budget_lit_q8192_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27403 27404.
Set Lean Transport Step Budget 10192.
Redirect "litarith_budget_lit_q8192_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27403 27404.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_lit_q8192.log" Lean Import "../dumps/lean434/litarith.ndjson" 27403 27404.

(* G-q's B-total row (gcurl-table-g-q.md §2): bud_total_s (27685), 24 held decides 2 ^ k ∣ M (k = 14 to 21, M = 2 ^ 33,
   2 ^ 34, 2 ^ 35), every part under a tenth of the total (the largest 83,810 of 1,135,497, the entry's own 74,211):
   at N = 113550 (10 N above the total) it casts the 24, at N - 1 the pass stops for the entry's total, at N + 1 and at
   the default it casts (N was 113547 before open places, the total 1,135,464: see the head of this file). *)
Set Lean Transport Step Budget 113549.
Redirect "litarith_budget_bud_total_s_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27685 27686.
Set Lean Transport Step Budget 113550.
Redirect "litarith_budget_bud_total_s_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27685 27686.
Set Lean Transport Step Budget 113551.
Redirect "litarith_budget_bud_total_s_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27685 27686.
Unset Lean Transport Step Budget.
Redirect "litarith_budget_bud_total_s.log" Lean Import "../dumps/lean434/litarith.ndjson" 27685 27686.

(* The pair's cap after a chain (the diff reviews' row), after every other range: chain_reset (27787), whose first
   round waits through a chain (cond's match on isz's, on the held 65536 - 1) and evaluates rz 1200 (1200 turns of a
   recursor, to 0), and whose second round evaluates rz 1200 again, once isz is decided. Each round alone stays
   under the cap and the two together pass it, so the pair is declined (no lemma, no line; the kernel converts the
   two terms): the cap counts every round of the pair, a chain's included. As at pl_add_100, the row asserts only
   that no cast happens (no transported line, no stop line), not why. That is enough because a decline at the cap
   writes no line to assert, and the cap's one outcome is the cast it prevents: a cap that restarts after the chain
   lets this pair cast (the mutant a3-cap-chain turns the row red). A decline for any other cause passes it too. *)
Redirect "litarith_budget_chain_reset.log" Lean Import "../dumps/lean434/litarith.ndjson" 27762 27788.
