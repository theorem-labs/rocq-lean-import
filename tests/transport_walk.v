From LeanImport Require Import Lean.

(* The transport pass's walk of an entry's value takes a literal of the importer's form whole (README, "Transport
   of proof arguments across Nat literals"): a literal holds no transport site, so the walk returns it as it is for
   a step and a lookup, not for its chain of Nat_succ at each place. dumps/lean434/walk.ndjson is exported from
   dumps/lean434/src/RLI434Walk.lean; each theorem proves 2 ^ 40 = 2 ^ 40 from h : 2 ^ 39 + 2 ^ 39 = 2 ^ 40 as
   (fun _ => h) l, so the pass casts the redex along a generated lemma, which the kernel checks through Rocq's
   binary N; left to the kernel, the Nat pair outlasts the 10 s limit below. The list l is in the value only.
   - walk_lits (line 767): l holds 1024 and 4096 in turn, 400 times each, each written OfNat.ofNat Nat n
     (instOfNatNat n): 4,096,000 unary levels as a tree. The walk takes each literal whole: the entry's own part
     needs 31,435 steps, its argument 7,471, and the pair is cast. The src/ of the fix's parent walks every chain at
     every place and stops at the entry's own part (more than 1000000 steps); the kernel's check of Lean's value
     then outlasts the limit.
   - walk_limit (line 796): the same with 160 times each: its own part, the walk's, needs 16,841 steps, its argument
     8,515 (the lemma of walk_lits read from the cache). At 16,840 the pass stops at the entry's own part; at
     16,841 it casts. The own part is two steps more than it was (16,839): the importer asks for two more fixed names
     per entry, for the held Nat.lor (Lean's Nat.two_pow_add_eq_or_of_lt) and for the held Nat.gcd (README), charged to the entry's own part.
   - walk_open (line 1403): l holds x under 600 Nat.succ, a run of Nat_succ that is no literal (its base is the
     entry's variable x), walked in one loop. Its argument needs 8,582 steps (walk_lits's lemma is read from the
     cache, including its carrier and level). At 8,581 the pass stops at the argument; at 8,582, 8,583 and
     the default it casts. A walk that asked whether each suffix is a literal would stop at 8,582.
     At the src/ of the fix's parent walk_lits stops first, so walk_open's argument
     finds no cached lemma and needs more: its red there is walk_lits's, not its own. The argument needed 8,493 steps
     before open places: the part also pays for the test of the entry's type and of whether each side is closed at
     each place where the two types differ in shape (README, "Lean Transport Step Budget"), 23 steps here; the
     entries' own parts, which walk_limit's and walk_evict's rows pin, do not move.
   - walk_rebuild (line 1464, after kf at line 1413): its value is (fun _ : Nat => True.intro) applied to kf 0 h under
     20 Nat.succ, kf's second argument expected at 2 ^ 40 = 2 ^ 40: the cast is in the base of a run of Nat_succ
     that is no literal, so the walk rebuilds the run on the new base; the pair is cast and the kernel accepts
     the value. A walk that dropped the rebuilt run would leave h uncast, and the kernel's conversion of the pair
     outlasts the limit.
   - walk_evict (line 1602): l holds 1000 to 1016 in turn, then 1001 to 1016 twice: 17 literals of 16 levels or
     more, so that the walk drops 1000, the least recently met, from the 16 it keeps, and then finds each of
     1001 to 1016 among them. Its own part, the walk's, needs 21,475 steps, its argument 8,515 (the cached lemma): at
     21,474 the pass stops at the entry's own part, at 21,475 it casts (two steps more than it was, 21,473, for the
     two fixed names of walk_limit). A walk that kept no new literal once 16 are kept, or put the new one in place of the
     most recent, walks 1016 or 1015 again in each round, and stops at 21,475.
   Each limit row runs under Succeed, which undoes the import, so that the next row imports the same entry again.
   tests/transport_walk.expect checks the logs.
   With the rule of dependent places (README, "Transport of proof arguments across Nat literals": each cast first
   reads the places of its holes) the budgets of this file moved, each measured with step counters in this file's
   order: open_part 8,582 from 8,519. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "transport_walk_lib.log" Lean Import "../dumps/lean434/walk.ndjson" 1 767.
Redirect "transport_walk_lits.log" Lean Import "../dumps/lean434/walk.ndjson" 767 768.

Set Lean Transport Step Budget 16840.
Redirect "transport_walk_limit_stop.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 796 797.
Set Lean Transport Step Budget 16841.
Redirect "transport_walk_limit_part.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 796 797.
Set Lean Transport Step Budget 8581.
Redirect "transport_walk_open_stop.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 1403 1404.
Set Lean Transport Step Budget 8582.
Redirect "transport_walk_open_part.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 1403 1404.
Set Lean Transport Step Budget 8583.
Redirect "transport_walk_open_over.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 1403 1404.
Unset Lean Transport Step Budget.
Redirect "transport_walk_open.log" Lean Import "../dumps/lean434/walk.ndjson" 1403 1404.

Redirect "transport_walk_rebuild_lib.log" Lean Import "../dumps/lean434/walk.ndjson" 1404 1464.
Redirect "transport_walk_rebuild.log" Lean Import "../dumps/lean434/walk.ndjson" 1464 1465.

Set Lean Transport Step Budget 21474.
Redirect "transport_walk_evict_stop.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 1602 1603.
Set Lean Transport Step Budget 21475.
Redirect "transport_walk_evict_part.log" Succeed Lean Import "../dumps/lean434/walk.ndjson" 1602 1603.
Unset Lean Transport Step Budget.
Redirect "transport_walk_evict.log" Lean Import "../dumps/lean434/walk.ndjson" 1602 1603.

Check RLI434Wk_walk_lits.
Check RLI434Wk_walk_open.
Check RLI434Wk_walk_rebuild.
Check RLI434Wk_walk_evict.
