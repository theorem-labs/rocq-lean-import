From LeanImport Require Import Lean.

(* The head-path replay of a held decision's side (README, "Transport of proof arguments across Nat literals"):
   dumps/lean434/replay.ndjson (src/RLI434Rep.lean).
   - gate_5 (18356): 15 states, below the gate of 16: the ordinary lemma (cast's last lemma _3);
   - gate_6 (18369) and gate_7 (18382): 16 and 17 states: each step its own lemma, the joins, then the cast (_18, _4);
   - gate_53 (18636), gate_54 (18649), gate_55 (18662): 63, 64 and 65 states (replay_max = 64): 63 and 64 replay
     (_44, _4); 65 overflows to the ordinary lemma (_3);
   - look_hit (18672): the side of gate_12 again, in a later entry: the file's lemma is used (cast _3);
   - lb_row (18899): a 50-state path with a replay lower bound of 13,102 steps. After importing 1..18898,
     pair cap 38,328 leaves the replay 13,101 steps. It declines before building an edge and uses the ordinary
     lemma (_4). At 38,329 and 38,330 the allowance reaches the bound. Replay starts, exceeds its allowance,
     and the pair hits its cap without casting.
   - hid_add (18909): g0 3 + 1 (non-% held op with evaluated operand) and hid_mod_l (18924): g0 3 % (Nat.succ^7 0)
     (% with only one evaluated operand): neither behaves as a recorded operand path; both import without a cast;
   - lit_rec_15 (19292), lit_rec_16 (19339), lit_rec_17 (19363): 15, 16 and 17 distinct long unary literals
     (200..216 succs, sharing one memo slot) cycled 4 times: 15 and 16 fit in the 16-entry recent list (235,213 and
     255,507 steps); 17 thrashes (416,711 steps). Step pins on lit_rec_15, lit_rec_16, lit_rec_17 at N - 1 / N / N + 1
     separate 15, 16, 17 and kill no_lit_recent, lit_recent_15, lit_recent_17;
   - opnd_1019 (24536), opnd_1020 (24555): left operand path of 1,023 and 1,024 states: the modulus is carried
     operand by operand (_7); opnd_1021 (24574): 1,025 states, the path overflows: the ordinary lemma (_4);
   - replay_cap: at pair cap 1,000,000 and at pair cap 135,000 (the minimum cap for opnd_1020's ordinary pair in
     this file's lemma context), opnd_1020's replay exceeds its allowance, falls
     back to the ordinary lemma, and still casts (no_replay_bound declines the pair and keeps Lean's term);
   - step pins under Check Charges: gate_3 (57,877), gate_6 (65,819), look_hit (54,415), opnd_0 (88,693),
     lit_rec_15 (235,213), lit_rec_16 (255,507), lit_rec_17 (416,711), wide_branch (13,278) at N - 1 / N / N + 1.
   - warm_false (24665): two rounds use the same false decision, reusing sizes for its proposition and instance;
     the checked import casts it (_3), so its proof must not outgrow its charge;
   - hid_cmp (24681): evaluating g0 3 inside a comparison's head step prevents a lemma for that side: no cast,
     and the entry declares its first lemma (_1 : true = true) only, so RLI434R_hid_cmp__nat_eq_2 does not exist;
   - warm_edges_seed (24741) and warm_edges (24752): distinct written sides share adjacent replay edges; under
     pair cap 445,000 warm_edges still replays (_4): its lower bound counts only what a cached edge still pays;
   - carrier_pair (24787) and carrier_file (24807): equal endpoints at distinct transparent carrier types,
     in one pair and then in a fresh pair; each carrier gets its own lemmas (_4, then _3);
   - wide_branch (27270): refuting equality of two nullary constructors charges the 100 branch binders of the
     unused third constructor too.
   tests/litarith_replay.expect checks the logs.
   With the rule of dependent places (README, "Transport of proof arguments across Nat literals": each cast first
   reads the places of its holes) the budgets of this file moved, each measured with step counters in this file's
   order: wide_at 13,278 from 13,253; look_hit_at 54,415 from 54,355; gate_3_at 57,877 from 57,817; gate_6_at
   65,819 from 65,759; opnd_0_at 88,693 from 88,633; lit15_at 235,213 from 235,173; lit16_at 255,507 from 255,467;
   lit17_at 416,711 from 416,671. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 60.
Redirect "litarith_replay.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Set Lean Transport Check Charges.
Redirect "litarith_replay_check.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 1000000.
Redirect "litarith_replay_cap.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 135000.
Redirect "litarith_replay_cap_fallback.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Set Lean Transport Step Budget 57876.
Redirect "litarith_replay_gate_3_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Set Lean Transport Step Budget 57877.
Redirect "litarith_replay_gate_3_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Set Lean Transport Step Budget 57878.
Redirect "litarith_replay_gate_3_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Set Lean Transport Step Budget 65818.
Redirect "litarith_replay_gate_6_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Set Lean Transport Step Budget 65819.
Redirect "litarith_replay_gate_6_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Set Lean Transport Step Budget 65820.
Redirect "litarith_replay_gate_6_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson".
Unset Lean Transport Step Budget.
(* look_hit step pins in the file's lemma context *)
Redirect "litarith_replay_look_base.log" Lean Import "../dumps/lean434/replay.ndjson" 1 18671.
Set Lean Transport Step Budget 54414.
Redirect "litarith_replay_look_hit_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 18671 18673.
Set Lean Transport Step Budget 54415.
Redirect "litarith_replay_look_hit_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 18671 18673.
Set Lean Transport Step Budget 54416.
Redirect "litarith_replay_look_hit_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 18671 18673.
Unset Lean Transport Step Budget.
(* lb_row: the first pair cap that leaves enough replay allowance for the lower bound, and its neighbours. *)
Redirect "litarith_replay_lb_base.log" Lean Import "../dumps/lean434/replay.ndjson" 18671 18898.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 38328.
Redirect "litarith_replay_lb_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 18898 18900.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 38329.
Redirect "litarith_replay_lb_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 18898 18900.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 38330.
Redirect "litarith_replay_lb_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 18898 18900.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
(* is_literal 16-entry recent list pins: 15 (235,213), 16 (255,507), 17 (416,711) *)
Redirect "litarith_replay_lit_base.log" Lean Import "../dumps/lean434/replay.ndjson" 18898 19291.
Set Lean Transport Step Budget 235212.
Redirect "litarith_replay_lit15_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19291 19293.
Set Lean Transport Step Budget 235213.
Redirect "litarith_replay_lit15_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19291 19293.
Set Lean Transport Step Budget 235214.
Redirect "litarith_replay_lit15_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19291 19293.
Unset Lean Transport Step Budget.
Redirect "litarith_replay_lit15_keep.log" Lean Import "../dumps/lean434/replay.ndjson" 19291 19338.
Set Lean Transport Step Budget 255506.
Redirect "litarith_replay_lit16_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19338 19340.
Set Lean Transport Step Budget 255507.
Redirect "litarith_replay_lit16_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19338 19340.
Set Lean Transport Step Budget 255508.
Redirect "litarith_replay_lit16_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19338 19340.
Unset Lean Transport Step Budget.
Redirect "litarith_replay_lit16_keep.log" Lean Import "../dumps/lean434/replay.ndjson" 19338 19362.
Set Lean Transport Step Budget 416710.
Redirect "litarith_replay_lit17_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19362 19364.
Set Lean Transport Step Budget 416711.
Redirect "litarith_replay_lit17_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19362 19364.
Set Lean Transport Step Budget 416712.
Redirect "litarith_replay_lit17_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19362 19364.
Unset Lean Transport Step Budget.
Redirect "litarith_replay_lit17_keep.log" Lean Import "../dumps/lean434/replay.ndjson" 19362 19384.
Set Lean Transport Step Budget 88692.
Redirect "litarith_replay_opnd_0_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19384 19386.
Set Lean Transport Step Budget 88693.
Redirect "litarith_replay_opnd_0_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19384 19386.
Set Lean Transport Step Budget 88694.
Redirect "litarith_replay_opnd_0_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 19384 19386.
Unset Lean Transport Step Budget.
(* Keep the shared suffix in the lemma cache before re-evaluating a different start term. *)
Redirect "litarith_replay_review_seed.log" Lean Import "../dumps/lean434/replay.ndjson" 19384 24752.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 445000.
Redirect "litarith_replay_warm_edges.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 24752 24753.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_replay_review_keep.log" Lean Import "../dumps/lean434/replay.ndjson" 24752 27270.
Set Lean Transport Step Budget 13277.
Redirect "litarith_replay_wide_lo.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 27270 27271.
Set Lean Transport Step Budget 13278.
Redirect "litarith_replay_wide_at.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 27270 27271.
Set Lean Transport Step Budget 13279.
Redirect "litarith_replay_wide_hi.log" Succeed Lean Import "../dumps/lean434/replay.ndjson" 27270 27271.
Unset Lean Transport Step Budget.
Unset Lean Transport Check Charges.
(* r5 error: The reference RLI434R_gate_6__nat_eq_18 was not found *)
Check RLI434R_gate_6__nat_eq_18.
(* hid_cmp: no lemma for the comparison's side. *)
Fail Check RLI434R_hid_cmp__nat_eq_2.
