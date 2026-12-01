From LeanImport Require Import Lean.

(* A held decision is valued once per outer pair (README, "Transport of proof arguments across Nat literals"):
   dumps/lean434/memo.ndjson, the theorems of dumps/lean434/src/RLI434GB.lean, and dumps/lean434/keys.ndjson, those of
   dumps/lean434/src/RLI434M3.lean, imported under the head's limits, one after the other.
   - Cast, with the lemmas each transported line names: pair_same (1978), two pairs of one entry with the same held
     decision max 70000 90000 (each pair values it again: the pair's list starts empty); pair_big_small (2015) and
     pair_small_big (2021), a pair of four levels of max next to the one-level pair, in both orders; ent_a (2023) and
     ent_b (2025), the same pair in two entries (the second values it again: the list does not live across entries,
     the lemma of the file is shared). The sk_* rows (2208 to 2261) are Nat equalities that reach no pair.
   - The cap of a pair that comes after a declined pair with the same decision: pair_same's second pair needs 31,984
     steps when its first is declined (counters of this file), so at the cap 31983 neither casts and no line is
     written, at 31984 and 31985 the second casts (one argument); pair_small_big's second pair needs 33,404 steps, so at
     the cap 33403 no line, at 33404 and 33405 one argument. A list kept across the pairs of an entry would cast them
     below those caps, from the first pair's valuations. The entry's list starts empty too: ent_b's first pair needs
     34,459 steps after ent_a (each values the same decision), so at the cap 34458 one argument casts at most, at
     34459 and 34460 two; a list that lived across entries would cast both below that cap.
   - The key of the list is the scrutinee and the match's own proposition: m3_sum (keys.ndjson 1863) holds the same
     scrutinee Int.decLe 70000 90000 under a ≤ b and under Int.le a b, convertible but not equal, so both are valued:
     its pair needs 75,077 steps after the lines before it (at the cap 75076 no line, at 75077 and 75078 it casts);
     m3_nest (1913) the same nested, 141,759 steps (141758 / 141759 / 141760). A key of the scrutinee alone would
     cast both below those caps. m3_pair (1850) casts among the lines before m3_sum, its lemmas named after the
     decisions' own.
   - Open places moved three of these caps down (README, "Lean Transport Step Budget"): the test of the entry's type,
     which the first held decision's pair of an entry paid, is paid before that pair since, at the first place the
     walk keeps whole. ent_b's first pair needed 34,492 steps before, m3_sum's 75,108 and m3_nest's 141,790; the
     pairs of pair_same and pair_small_big, which are not their entry's first, do not move.
   Each cap row imports its entry under Succeed after the lines before it, so that each sees the same state (an
   entry's count depends on the lemmas declared before it, memo.ndjson's included); each Pair Cap line carries
   #[warnings="-unknown-option"], as in tests/litarith_budget.v. pair_small_big's rows run at an Entry Timeout of
   60 s: where its two pairs of four levels are declined, the kernel converts their terms itself, and each row's
   import took 9.4, 10.1 and 12.6 s (Time, at the caps 33403, 33404 and 33405, the importer this suite builds; more
   than 10 s at all three without the per-pair list and the literal skip). tests/litarith_memo.expect checks the
   logs. *)
(* r5 log lacks: "litarith_memo.log" line 1978: RLI434GB.pair_same: 4 argument(s) transported (RLI434GB_pair_same__nat_eq_5, RLI434GB_pair_same__nat_eq_7) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_memo_lib.log" Lean Import "../dumps/lean434/memo.ndjson" 1 1978.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 31983.
Redirect "litarith_memo_same_lo.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 1978 1979.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 31984.
Redirect "litarith_memo_same_at.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 1978 1979.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 31985.
Redirect "litarith_memo_same_hi.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 1978 1979.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_memo.log" Lean Import "../dumps/lean434/memo.ndjson" 1978 2021.
Set Lean Entry Timeout 60.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 33403.
Redirect "litarith_memo_small_big_lo.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 2021 2022.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 33404.
Redirect "litarith_memo_small_big_at.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 2021 2022.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 33405.
Redirect "litarith_memo_small_big_hi.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 2021 2022.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Set Lean Entry Timeout 10.
Redirect "litarith_memo_2.log" Lean Import "../dumps/lean434/memo.ndjson" 2021 2025.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 34458.
Redirect "litarith_memo_ent_b_lo.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 2025 2026.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 34459.
Redirect "litarith_memo_ent_b_at.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 2025 2026.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 34460.
Redirect "litarith_memo_ent_b_hi.log" Succeed Lean Import "../dumps/lean434/memo.ndjson" 2025 2026.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_memo_3.log" Lean Import "../dumps/lean434/memo.ndjson" 2025.
Redirect "litarith_memo_keys_lib.log" Lean Import "../dumps/lean434/keys.ndjson" 1 1863.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 75076.
Redirect "litarith_memo_sum_lo.log" Succeed Lean Import "../dumps/lean434/keys.ndjson" 1863 1864.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 75077.
Redirect "litarith_memo_sum_at.log" Succeed Lean Import "../dumps/lean434/keys.ndjson" 1863 1864.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 75078.
Redirect "litarith_memo_sum_hi.log" Succeed Lean Import "../dumps/lean434/keys.ndjson" 1863 1864.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_memo_keys.log" Lean Import "../dumps/lean434/keys.ndjson" 1863 1913.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 141758.
Redirect "litarith_memo_nest_lo.log" Succeed Lean Import "../dumps/lean434/keys.ndjson" 1913 1914.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 141759.
Redirect "litarith_memo_nest_at.log" Succeed Lean Import "../dumps/lean434/keys.ndjson" 1913 1914.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 141760.
Redirect "litarith_memo_nest_hi.log" Succeed Lean Import "../dumps/lean434/keys.ndjson" 1913 1914.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_memo_keys_2.log" Lean Import "../dumps/lean434/keys.ndjson" 1913.

(* r5 error: The reference RLI434GB_pair_same__nat_eq_7 was not found *)
Check RLI434GB_pair_same__nat_eq_7.
