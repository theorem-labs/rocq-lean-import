import Init

/- BET-1525 G-no part (b) revision 2: G-a2's Lean block (ga2-table.md section 3.2: the decide gate, held decisions, lemma
   constants), exported at the port as `RLI434Decision.ndjson` (tests/litarith_decision.v). Each `dec_*` theorem is `lhs = rhs`
   proved by `@id _ rfl`; the `max` rows at 65535, 65536 and 65537 are the held operation's bound (hold_min). -/
namespace RLI434L

def gia : Int := 70000
def gib : Int := 80000
def gna : Nat := 70000
def gnb : Nat := 80000
theorem gate_res (h : true = true) : decide (gia ≤ gib) = true := h
theorem gate_res_sym (h : true = true) : true = decide (gia ≤ gib) := h
theorem gate_dec : gia ≤ gib := by decide
theorem gate_dec_sym : true = decide (gia ≤ gib) := @id (true = decide (gia ≤ gib)) rfl
theorem gate_open (x : Int) (h : decide (x ≤ gib) = true) : decide (x ≤ gib) = true :=
  @id (decide (x ≤ gib) = true) h
theorem gate_noctor (h : decide (gia ≤ gib) = decide (gia ≤ gib)) : decide (gia ≤ gib) = decide (gia ≤ gib) :=
  @id _ h
theorem dec_t1_up : max (70000 : Int) 90000 = 90000 := @id (max (70000 : Int) 90000 = 90000) rfl
theorem dec_t1_down : max (110000 : Int) 80000 = 110000 := @id (max (110000 : Int) 80000 = 110000) rfl
theorem dec_t2_ud : max (max (70000 : Int) 90000) (max 110000 80000) = 110000 := @id _ rfl
theorem dec_t2_rep : max (max (70000 : Int) 90000) (max 70000 90000) = 90000 := @id _ rfl
theorem dec_t3 : max (max (max (70000 : Int) 90000) 110000) (max 80000 70000) = 110000 := @id _ rfl
theorem dec_t4 : max (max (max (max (70000 : Int) 90000) 110000) 80000) 100000 = 110000 := @id _ rfl
theorem dec_n_keys : max (max (70000 : Int) 90000) (max 90000 70000) = 90000 := @id _ rfl
theorem dec_lt_up : (if (70000 : Int) < 90000 then (1 : Int) else 0) = 1 := @id _ rfl
theorem dec_lt_down : (if (90000 : Int) < 70000 then (1 : Int) else 0) = 0 := @id _ rfl
theorem dec_eq_true : (if gia + 10000 = gib then (1 : Int) else 0) = 1 := @id _ rfl
theorem dec_eq_false : (if gia = gib then (1 : Int) else 0) = 0 := @id _ rfl
theorem dec_nat : (if gna ≤ gnb then (1 : Int) else 0) = 1 := @id _ rfl
theorem dec_hold_65535 : max (65534 : Int) 65535 = 65535 := @id _ rfl
theorem dec_hold_65536 : max (65535 : Int) 65536 = 65536 := @id _ rfl
theorem dec_hold_65537 : max (65536 : Int) 65537 = 65537 := @id _ rfl
theorem dec_held : max (Int.ofNat (70000 * 2)) 90000 = 140000 := @id _ rfl
theorem dec_held_if : (if ((70000 * 2 : Nat) : Int) ≤ gib then (1 : Int) else 0) = 0 := @id _ rfl
theorem dec_inst : @ite Int ((140000 : Int) ≤ 90000) (Int.decLe (Int.ofNat (70000 * 2)) 90000) 1 0 = 0 := @id _ rfl
theorem dec_twice : id (max (70000 : Int) 90000, max (70000 : Int) 90000) = ((90000 : Int), (90000 : Int)) :=
  @id _ rfl

end RLI434L
