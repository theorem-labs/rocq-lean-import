From LeanImport Require Import Lean.

(* Lean Transport Pair Cap (README): the cap of the steps of one outer pair of literal arithmetic, an option; its
   default, 36000000 steps (the rows of the default are tests/litarith_default_limits.v); and the nest, an outer
   pair that was evaluated and got no lemma, whose cap the pairs below it share (gc-table.md §2).
   - The option's values: 1, 2, 1_000, 16 (0x10 and 0X10), max_int (4611686018427387903, and 0x3FFFFFFFFFFFFFFF) and
     max_int - 1 are read as the numbers they write; 0, -1, min_int (-4611686018427387904) and 0x0 are refused by the
     option, and so is 0x4000000000000000, which Rocq reads as min_int; "5" and no value are refused by Rocq; a
     decimal value above max_int is refused by Rocq's numeral reader before the option sees it, a parse error that
     Fail does not catch on its own line, so it is loaded from tests/litarith_pair_cap_over.v under Fail Load. A
     refused write keeps the value, and Unset gives back the default. The values alternate, so that each Test reads
     another value than the one before.
   - The limit: P_D, RLI434L.cap_2424_3_9_0 (dumps/lean434/litarith_deep.ndjson line 107852), needs exactly 400000
     steps at its place below, and P_D1, RLI434L.cap_2424_0_10_0 (line 107878), 400001: the pair of the chain of the
     E-cap rows of tests/litarith_budget.v, carried on to dl_2424 and dr_2424, behind the knobs idl, idl2 and idl3
     that adjust its count (dumps/lean434/README.md). P_D is declined at the caps 1 and 399999 and casts at 400000
     and 400001; P_D1 casts at 400001 and max_int and is declined at 400000, which was the default before the cap of
     36000000 and is a set cap here; at max_int, with a step budget one below P_D1's argument part (401648 steps),
     the part stops the pass before any cap. Each import runs under Succeed, so that each sees the same state (an
     entry's count depends on the lemmas declared before it), and each Set follows a cap under which the rows it
     governs read otherwise.
   - The nest (README, "Lean Transport Pair Cap"): nest_capped (litarith.ndjson 26219, tests/litarith_budget.v), whose
     outer pair ends with nothing held at the cap of 400000, set for its row: the first pair below it is declined at what is left of its
     cap and no other is evaluated, so its Nat place casts; at 600000 the outer pair and the first pair below it end
     with nothing held and the second below is declined, pinned through the argument's part (616449 steps: one less
     stops the pass).
     nest_two (27818): an outer pair that ends with nothing held above two pairs, p1 (w_match's, 23996) and then p2
     (deep_lo's, smaller), each under the wrapper nw. L1 = 49762 is the least cap at which p1 casts, L0 = 49778 the
     largest at which p2's place is not evaluated (nothing is left after p1; L0 - L1 are the checks at p1's place
     before its pair, which the nest counts), L = 51480 the least at which p2 casts; P = 51511 is the argument's
     part from L1 to L0, P' = 51524 at L0 + 1 (a scan of the caps around them, counters of this file: p1 needs
     49,650 steps, its literals not walked). Each limit runs at limit - 1, limit and limit + 1; where the lemma
     lists are the same, the step budget pins the part. At the default both pairs cast.
   The parts moved with open places (README, "Lean Transport Step Budget": at each place where the two types differ
   in shape the part also pays for the test of the entry's type and of whether each side is closed): P_D1's from
   401636, nest_capped's from 616432, P from 51499 and P' from 51512; the caps, which count a pair's steps, do not.
   An importer without the option fails at its first Set below (unknown-option is an error here; this file's row of
   tests/lean434_features.txt). tests/litarith_pair_cap.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Set Lean Transport Pair Cap 1.
Redirect "litarith_pair_cap_one.log" Test Lean Transport Pair Cap.
Redirect "litarith_pair_cap_zero.log" Fail Set Lean Transport Pair Cap 0.
Redirect "litarith_pair_cap_negative.log" Fail Set Lean Transport Pair Cap -1.
Redirect "litarith_pair_cap_min.log" Fail Set Lean Transport Pair Cap -4611686018427387904.
Redirect "litarith_pair_cap_over.log" Fail Load "litarith_pair_cap_over.v".
Redirect "litarith_pair_cap_string.log" Fail Set Lean Transport Pair Cap "5".
Redirect "litarith_pair_cap_novalue.log" Fail Set Lean Transport Pair Cap.
Redirect "litarith_pair_cap_hexzero.log" Fail Set Lean Transport Pair Cap 0x0.
Redirect "litarith_pair_cap_hexwrap.log" Fail Set Lean Transport Pair Cap 0x4000000000000000.
Redirect "litarith_pair_cap_kept.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 1_000.
Redirect "litarith_pair_cap_underscore.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 4611686018427387903.
Redirect "litarith_pair_cap_max.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 4611686018427387902.
Redirect "litarith_pair_cap_maxm1.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 0x10.
Redirect "litarith_pair_cap_hex.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 2.
Redirect "litarith_pair_cap_two.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 0X10.
Redirect "litarith_pair_cap_hexcap.log" Test Lean Transport Pair Cap.
Set Lean Transport Pair Cap 0x3FFFFFFFFFFFFFFF.
Redirect "litarith_pair_cap_hexmax.log" Test Lean Transport Pair Cap.
Unset Lean Transport Pair Cap.
Redirect "litarith_pair_cap_unset.log" Test Lean Transport Pair Cap.

(* The definitions, the knobs idl, idl2 and idl3, the chain of the E-cap rows, and its lines carried on to dl_2424. *)
Redirect "litarith_pair_cap_lib.log" Lean Import "../dumps/lean434/litarith.ndjson" 1 23879.
Redirect "litarith_pair_cap_defs.log" Lean Import "../dumps/lean434/litarith.ndjson" 25866 25886.
Redirect "litarith_pair_cap_chain.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 85774 97964.
Redirect "litarith_pair_cap_chain_k.log" Lean Import "../dumps/lean434/litarith_deep.ndjson" 98170 107852.
Set Lean Transport Pair Cap 1.
Redirect "litarith_pair_cap_d_one.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107852 107853.
Set Lean Transport Pair Cap 400000.
Redirect "litarith_pair_cap_d_at.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107852 107853.
Set Lean Transport Pair Cap 399999.
Redirect "litarith_pair_cap_d_lo.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107852 107853.
Set Lean Transport Pair Cap 400001.
Redirect "litarith_pair_cap_d_hi.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107852 107853.
Redirect "litarith_pair_cap_d1_at.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107878 107879.
Set Lean Transport Pair Cap 400000.
Redirect "litarith_pair_cap_d1.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107878 107879.
Set Lean Transport Pair Cap 4611686018427387903.
Redirect "litarith_pair_cap_d1_max.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107878 107879.
Set Lean Transport Step Budget 401647.
Redirect "litarith_pair_cap_d1_budget.log" Succeed Lean Import "../dumps/lean434/litarith_deep.ndjson" 107878 107879.
Unset Lean Transport Step Budget.
Unset Lean Transport Pair Cap.

(* The nest: the definitions nest_capped and nest_two reach (ida to mk_nc', with mk_dp and mk_dp'; nf1 to ng5; nk,
   nk' and nw). *)
Redirect "litarith_pair_cap_nest_defs.log" Lean Import "../dumps/lean434/litarith.ndjson" 25463 25662.
Redirect "litarith_pair_cap_nest_defs_1.log" Lean Import "../dumps/lean434/litarith.ndjson" 26172 26219.
Redirect "litarith_pair_cap_nest_defs_2.log" Lean Import "../dumps/lean434/litarith.ndjson" 27788 27818.
Set Lean Transport Pair Cap 400000.
Redirect "litarith_pair_cap_nest_capped.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26219 26220.
Set Lean Transport Pair Cap 600000.
Set Lean Transport Step Budget 616448.
Redirect "litarith_pair_cap_nest_capped_600k_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26219 26220.
Set Lean Transport Step Budget 616449.
Redirect "litarith_pair_cap_nest_capped_600k.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 26219 26220.
Unset Lean Transport Step Budget.
Set Lean Transport Pair Cap 49762.
Redirect "litarith_pair_cap_nest_l1_at.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Step Budget 51510.
Redirect "litarith_pair_cap_nest_part_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Step Budget 51511.
Redirect "litarith_pair_cap_nest_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Step Budget 51512.
Redirect "litarith_pair_cap_nest_part_over.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Unset Lean Transport Step Budget.
Set Lean Transport Pair Cap 51480.
Redirect "litarith_pair_cap_nest_at.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Pair Cap 49763.
Redirect "litarith_pair_cap_nest_l1_hi.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Pair Cap 51481.
Redirect "litarith_pair_cap_nest_hi.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Pair Cap 49777.
Set Lean Transport Step Budget 51511.
Redirect "litarith_pair_cap_nest_l0_lo.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Pair Cap 49779.
Redirect "litarith_pair_cap_nest_l0_hi.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Step Budget 51524.
Redirect "litarith_pair_cap_nest_l0_hi_part.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Step Budget 51511.
Set Lean Transport Pair Cap 49778.
Redirect "litarith_pair_cap_nest_l0_at.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Step Budget 51510.
Redirect "litarith_pair_cap_nest_l0_at_stop.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Unset Lean Transport Step Budget.
Set Lean Transport Pair Cap 49761.
Redirect "litarith_pair_cap_nest_l1_lo.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Set Lean Transport Pair Cap 51479.
Redirect "litarith_pair_cap_nest_lo.log" Succeed Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
Unset Lean Transport Pair Cap.
Redirect "litarith_pair_cap_nest_two.log" Lean Import "../dumps/lean434/litarith.ndjson" 27818 27819.
