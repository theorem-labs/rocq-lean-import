From LeanImport Require Import Lean.

(* Open places (README, "Transport of proof arguments across Nat literals", the item on open places): literal arithmetic
   at a place where the two types differ in shape and one side or both hold a variable. dumps/lean434/litarith_open.ndjson
   (dumps/lean434/src/RLI434Open.lean, its row in dumps/lean434/README.md): each theorem passes a proof of Q 65536 a
   where Q 65536 d is expected.
   - The side that holds the variable: o_right (the expected type's, the argument's type a closed Int product),
     o_left (the argument's type's), o_both (both: a sub-term on each side, two pairs, one cast of the argument
     along each side). o_big is the shape of a corpus entry: (8 * 1024) * 1024 against omega's
     LinearCombo.eval (mk 8388608 []) (Coeffs.ofList [x]); without the cast the kernel computes the product on the
     unary Nat (past the 10 s limit at this suite's stack, or a stack overflow), with open places it casts.
   - The type of the sub-term: Int (above), Nat (o_nat), omega's LinearCombo (o_lc: mk 100000 [] - mk 1 [1]), Coeffs
     (o_coeffs: Coeffs.ofList [100 * 1000]) and Constraint (o_cons: mk (some (100 * 1000)) none).
   - One sub-term, several (o_several: two on the argument's side), one at two places of one side (o_shared: one
     hole, one lemma), one on both sides (o_sides: one evaluation, a lemma for each side), a side with none
     (o_none, o_left's argument side).
   - Under a binder: a sub-term that mentions the bound variable is not closed and is left (o_bound); one that does
     not is cast (o_unbound).
   - No lemma: nothing held, every value below 65536 (o_nothing), a stop on an axiom before anything is held
     (o_stuck), a held operation under Nat.beq (o_no, Nat.decEq): the place stays as it is and the kernel converts it.
   - A dependent position (o_dep: DP.mk's first argument, which the type of its second mentions) is not searched:
     abstracting it would leave the motive ill-typed and the value refused.
   - A data definition (o_data, a PLift) gets no open-place cast: the relevant path's rule (is_proposition).
   - A closed sub-term with an operation inside a proof argument (o_prf: pf (100 * 1000)) is not searched: no cast.
   - The expected type's side of o_big (o_bigl): its lemma is proved by eq_sym; the other direction would need the
     kernel to compute (8 * 1024) * 1024.
   - The rule of the two sides: a closed sub-term that occurs on both sides is replaced on both or on neither.
     o_bs_both: 100 * 1000 on both sides, found by both searches: replaced on both (a lemma for each side).
     o_bs_neither: 100 * 1000 on both sides, the expected type's at DP.mk's first argument (a dependent position,
     not searched): replaced on neither, and the kernel converts the two sides as without the pass; o_bs_two: the
     same with the sub-term at two positions of the argument's side. o_u32 (its matcher o_u32.match_1, the shape of
     Lean's UInt32.toNat.inj): 2 ^ 32 at LT.lt's last argument on the argument's side and at Nat_le's (an inductive
     type's argument, not searched) on the expected type's: replaced on neither; replaced on one side only, the
     kernel computes 2 ^ 32 on the unary Nat (past the 10 s limit).
     o_fold (the shape of a corpus entry): a closed product on the argument's side, and the expected side a constant
     whose body is that side, so the product is on the expected side one unfolding down: the rule reads the expected
     side's head unfoldings, finds it and replaces it on neither; replaced on the argument's side only, the kernel
     unfolds the constant and computes the product on the unary Nat (past the 10 s limit).
     o_succ: the other side's occurrence is below Nat.succ, which the search does not walk: found by the rule.
     o_dup, o_own: one side holds the sub-term where the search goes and at a dependent position; the other side's
     search finds it too (o_dup: replaced on both, where found) or that side holds the value (o_own: replaced where
     found). The side that found a sub-term is not read for its other occurrences.
     o_fix: a sub-term that is not replaced covers nothing (the sub-terms are decided until none changes).
     o_fix_rev: o_fix's two sides swapped: the first sub-term is decided again after the second is dropped.
     o_whd_value_63, _64 and _65: the expected side is a chain of 61, 62 or 63 aliases that ends at a constructor
     holding the sub-term's value, 63, 64 or 65 head steps (an unfolding for each alias, then the body's unfolding
     and a beta step): the unfoldings read the 63 and 64 steps, so those rows cast, and at 65 the 64-step bound cuts
     the read short and the sub-term is left (one-sided otherwise). o_whd_same_63, _64 and _65: the same chains
     ending at the product itself: no row casts, and each imports (the kernel compares the product with itself); at
     65 the bound leaves the sub-term alone where the unread body holds it.
     o_lethead: the expected side's head is a let of the value (a local definition) whose body holds the argument
     side's product: the rule unfolds the let in its context, finds the product there and replaces it on neither;
     replaced on the argument's side only, the kernel would unfold the let and compute the product on the unary Nat.
     o_inner: the argument's side is one closed sub-term that holds the expected side's: both are replaced (a side
     is read, and unfolded, with its replacements made).
     o_places: two open places of one argument hold one sub-term, each place decided by itself: the first is cast on
     both sides, the second on neither.
   - A closed function argument that holds an operation (o_notdata: its type is a product, which is no data type): the
     search goes into the lambda's body and casts the sub-term there.
   - The argument's own cast pays for the values it places (tests/litarith_open_check.v checks its charges): o_own_big
     (o_nat's shape), a sub-term whose value, the binary literal of 10 ^ 18, holds more nodes than the sub-term;
     o_own_two, two sub-terms on the argument's side, the first one's value (10 ^ 18's) placed in the motive of the
     second's cast.
   - A lemma of the expected side that is not generated after the argument's own cast is built (o_taken: the id
     RLI434O_o_taken__nat_eq_2 is declared below, before the row's import, so the lemma is refused): the whole
     argument keeps Lean's term, the argument's own cast included. tests/litarith_open_check.v and
     tests/litarith_open_planted.v import the row with the id free: it casts along both lemmas.
   - The limits: o_cap_r's sub-term casts from the cap 20488 on (the search's checks before the pair counted), o_cap_s's
     first from 15721, both from 30096 (the two pairs and the search share one cap: one nest); o_cap_r's argument part is
     50490 steps, so that at the step budget 50490 - 1 the pass stops. Each import of a limit runs under Succeed, so that
     each sees the same state, and each Set follows a cap or budget under which the row reads otherwise.
   - The nests: o_nest's place inside the nest of an Ended closed pair casts from the cap 15636 on; o_nest_two's two
     places in one nest get both lemmas from the cap 35967 on (at 35966 the first place's lemma only: the close of the
     first place deducts its trailing work before the second reads the shared cap).
   - The inputs of this file's limits, each measured at the importer with open places and lets, the rows at N - 1, N
     and N + 1 checking each: LR = 20488, L1 = 15721, L = 30096 and P = 50490 (ladders of Succeed imports of o_cap_r
     and o_cap_s, by 100 or 250 and then by 1), and o_nest's 15636 and o_nest_two's 35967 (ladders by 250 or 500 and
     then by 1, in this file's own context: the cap rows' imports roll back, so their declarations are absent when
     o_nest runs).
   - o_rel_a (an entry with a relevant cast and an open place at the value's own type) takes 5.6 s in the plain
     build, more than a third of 10 s: it is imported alone at 20 s, more than three times that, and the 10 s
     limit is restored after it. o_rel_b (an open place whose sub-term is inside a relevantly cast argument) is a
     row whose assertion is its timeout, at the tests' limit of 10 s: it has no verdict there, and it times out
     there with the importer before open places too; the log after o_rel_a must show that timeout.
   The importer without open places casts none of these places (the control, at this suite's stack: o_big, o_both and
   o_bigl time out at 10 s while the kernel computes their products on the unary Nat). tests/litarith_open.expect
   checks the logs.
   With the rule of dependent places (README, "Transport of proof arguments across Nat literals": each cast first
   reads the places of its holes) the limits of this file moved, each read from a ladder of Succeed imports by 1 in
   this file's order: LR 20,488 from 20,486; L1 15,721 from 15,719; L 30,096 from 30,092; P 50,490 from 50,376;
   o_nest 15,636 from 15,629; o_nest_two 35,967 from 35,953. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.

Redirect "litarith_open.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 1 21511.
Set Lean Transport Pair Cap 20488.
Redirect "litarith_open_cap_r_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21511 21530.
Set Lean Transport Pair Cap 20487.
Redirect "litarith_open_cap_r_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21511 21530.
Set Lean Transport Pair Cap 20489.
Redirect "litarith_open_cap_r_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21511 21530.
Set Lean Transport Pair Cap 30096.
Redirect "litarith_open_cap_s_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21530 21532.
Set Lean Transport Pair Cap 15720.
Redirect "litarith_open_cap_s_l1_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21530 21532.
Set Lean Transport Pair Cap 15721.
Redirect "litarith_open_cap_s_l1_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21530 21532.
Set Lean Transport Pair Cap 30097.
Redirect "litarith_open_cap_s_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21530 21532.
Set Lean Transport Pair Cap 15722.
Redirect "litarith_open_cap_s_l1_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21530 21532.
Set Lean Transport Pair Cap 30095.
Redirect "litarith_open_cap_s_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21530 21532.
Unset Lean Transport Pair Cap.
Redirect "litarith_open_nest_lib.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 21532 21552.
Redirect "litarith_open_nest_two_lib.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 21553 21578.
(* o_nest, least cap 15636. Below it the place gets no lemma. *)
Set Lean Transport Pair Cap 15635.
Redirect "litarith_open_nest_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21552 21553.
Set Lean Transport Pair Cap 15636.
Redirect "litarith_open_nest_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21552 21553.
Set Lean Transport Pair Cap 15637.
Redirect "litarith_open_nest_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21552 21553.
Unset Lean Transport Pair Cap.
(* o_nest_two, least cap 35967. The second-place lemma is absent below the two-place limit. *)
Set Lean Transport Pair Cap 35966.
Redirect "litarith_open_nest_two_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21578 21579.
Set Lean Transport Pair Cap 35967.
Redirect "litarith_open_nest_two_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21578 21579.
Set Lean Transport Pair Cap 35968.
Redirect "litarith_open_nest_two_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21578 21579.
Unset Lean Transport Pair Cap.
Set Lean Transport Step Budget 50490.
Redirect "litarith_open_budget_at.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21511 21530.
Set Lean Transport Step Budget 50489.
Redirect "litarith_open_budget_lo.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21511 21530.
Set Lean Transport Step Budget 50491.
Redirect "litarith_open_budget_hi.log" Succeed Lean Import "../dumps/lean434/litarith_open.ndjson" 21511 21530.
Unset Lean Transport Step Budget.
Definition RLI434O_o_taken__nat_eq_2 := tt.
Redirect "litarith_open_tail.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 21578 22666.
Set Lean Entry Timeout 20.
Redirect "litarith_open_rel_a.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22666 22667.
Set Lean Entry Timeout 10.
Redirect "litarith_open_tail2.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22667.

(* o_big's lemma is declared: before open places the row is skipped and the id is not (ci/build-9.2-cut.sh
   --revert-fix). *)
(* r5 error: The reference RLI434O_o_big__nat_eq_2 was not found *)
Check RLI434O_o_big__nat_eq_2.
