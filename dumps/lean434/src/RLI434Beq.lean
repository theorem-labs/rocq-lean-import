import Init

/- Fixtures of literal arithmetic's Nat.beq / Nat.ble certificate.
   Each theorem passes a proof of `Q 65536 a` where `Q 65536 d` is expected; `Q` is an axiom, so the
   argument passes the gate (literal 65536) and the pair `a` vs `d` is evaluated by literal arithmetic. -/
namespace RLI434B

axiom Q {α : Type} : Nat → α → Prop
axiom axN : Nat

-- planted wrong Nat.beq (for the kernel-refusal row in litarith_beq_planted.ndjson: value replaced by const_false)
def const_false (_ _ : Nat) : Bool := false
def pbeq (a b : Nat) : Bool := Nat.beq a b

-- Boundary rows: operands at 65,535, 65,536 and 65,537 on each side (left / right), true and false,
-- Nat.beq and Nat.ble. At 65,535 on both sides the comparison is computed directly (Nothing_held, no cast);
-- from 65,536 on either side it is held and proved through bool_of_toN (1 cast).
-- Left operand at the boundary (right operand below hold_min):
theorem beq_l_65535_f (h : Q 65536 (Nat.beq 65535 3)) : Q 65536 false := h
theorem beq_l_65536_f (h : Q 65536 (Nat.beq 65536 3)) : Q 65536 false := h
theorem beq_l_65537_f (h : Q 65536 (Nat.beq 65537 3)) : Q 65536 false := h
theorem ble_l_65535_f (h : Q 65536 (Nat.ble 65535 3)) : Q 65536 false := h
theorem ble_l_65536_f (h : Q 65536 (Nat.ble 65536 3)) : Q 65536 false := h
theorem ble_l_65537_f (h : Q 65536 (Nat.ble 65537 3)) : Q 65536 false := h

-- Right operand at the boundary (left operand below hold_min):
theorem beq_r_65535_f (h : Q 65536 (Nat.beq 3 65535)) : Q 65536 false := h
theorem beq_r_65536_f (h : Q 65536 (Nat.beq 3 65536)) : Q 65536 false := h
theorem beq_r_65537_f (h : Q 65536 (Nat.beq 3 65537)) : Q 65536 false := h
theorem ble_r_65535_t (h : Q 65536 (Nat.ble 3 65535)) : Q 65536 true := h
theorem ble_r_65536_t (h : Q 65536 (Nat.ble 3 65536)) : Q 65536 true := h
theorem ble_r_65537_t (h : Q 65536 (Nat.ble 3 65537)) : Q 65536 true := h

-- Equal operands (true) at the boundary:
theorem beq_b_65535_t (h : Q 65536 (Nat.beq 65535 65535)) : Q 65536 true := h
theorem beq_b_65536_t (h : Q 65536 (Nat.beq 65536 65536)) : Q 65536 true := h
theorem beq_b_65537_t (h : Q 65536 (Nat.beq 65537 65537)) : Q 65536 true := h
theorem ble_b_65535_t (h : Q 65536 (Nat.ble 65535 65535)) : Q 65536 true := h
theorem ble_b_65536_t (h : Q 65536 (Nat.ble 65536 65536)) : Q 65536 true := h
theorem ble_b_65537_t (h : Q 65536 (Nat.ble 65537 65537)) : Q 65536 true := h

-- Additional true/false on each side near the boundary:
-- ble left-big true (65535/65536/65537 <= 70000); ble right-big false (70000 <= 65535/65536/65537)
theorem ble_l_65535_t (h : Q 65536 (Nat.ble 65535 70000)) : Q 65536 true := h
theorem ble_l_65536_t (h : Q 65536 (Nat.ble 65536 70000)) : Q 65536 true := h
theorem ble_l_65537_t (h : Q 65536 (Nat.ble 65537 70000)) : Q 65536 true := h
theorem ble_r_65535_f (h : Q 65536 (Nat.ble 70000 65535)) : Q 65536 false := h
theorem ble_r_65536_f (h : Q 65536 (Nat.ble 70000 65536)) : Q 65536 false := h
theorem ble_r_65537_f (h : Q 65536 (Nat.ble 70000 65537)) : Q 65536 false := h

-- Held operand (value below hold_min, operand is a held operation) on each side:
theorem beq_h_left_t (h : Q 65536 (Nat.beq (65536 - 1) 65535)) : Q 65536 true := h
theorem beq_h_right_t (h : Q 65536 (Nat.beq 65535 (65536 - 1))) : Q 65536 true := h
theorem ble_h_left_f (h : Q 65536 (Nat.ble (65536 - 1) 3)) : Q 65536 false := h
theorem ble_h_right_t (h : Q 65536 (Nat.ble 3 (65536 - 1))) : Q 65536 true := h

-- Held comparison scrutinised by a Bool match (cond, no parameters: waits and resolves in round 2):
def mk_cond_beq : Nat := cond (Nat.beq 65536 65536) 1 2
def mk_cond_ble : Nat := cond (Nat.ble 65536 3) 1 2
theorem cond_beq_big (h : Q 65536 mk_cond_beq) : Q 65536 1 := h
theorem cond_ble_big (h : Q 65536 mk_cond_ble) : Q 65536 2 := h

-- Comparison whose operand waits on a held operation (cond (Nat.beq 65536 65536) 10 20):
def mk_wait_op : Bool := Nat.beq (cond (Nat.beq 65536 65536) 10 20) 10
theorem cmp_wait_op (h : Q 65536 mk_wait_op) : Q 65536 true := h

-- Repeated identical comparison (one representative, abstracted together):
def mk_rep_cmp : Bool × Bool := (Nat.beq 65536 3, Nat.beq 65536 3)
theorem cmp_rep (h : Q 65536 mk_rep_cmp) : Q 65536 (false, false) := h

-- Large operand (> 32 bits, e.g. 2^40, which the kernel cannot compute unary):
theorem beq_huge_t (h : Q 65536 (Nat.beq (2 ^ 40) 1099511627776)) : Q 65536 true := h
theorem ble_huge_f (h : Q 65536 (Nat.ble 1099511627776 (2 ^ 40 - 1))) : Q 65536 false := h

-- Unvalued operand (axiom): third class, no lemma (left to the kernel, which converts reflexively here)
noncomputable def mk_unval : Bool := Nat.beq axN 65536
noncomputable def mk_unval' : Bool := Nat.beq axN 65536
theorem cmp_unval (h : Q 65536 mk_unval) : Q 65536 mk_unval' := h

-- Operand > 1024 bits (no value by reader): third class, no lemma
def mk_1025 : Bool := Nat.beq (2 ^ 1024) 0
def mk_1025' : Bool := Nat.beq (2 ^ 1024) 0
theorem cmp_1025 (h : Q 65536 mk_1025) : Q 65536 mk_1025' := h

-- Inside a gcd (WellFounded.Nat.eager fuel is m + 1, calling Nat.beq (m+1) (m+1)):
-- m = 65534 -> fuel 65535 (below hold_min); m = 65535 -> 65536 (at); m = 65536 -> 65537 (above); 70000 % 4096.
def mk_gcd_65534 : Nat := Nat.gcd 65534 2
def mk_gcd_65535 : Nat := Nat.gcd 65535 2
def mk_gcd_65536 : Nat := Nat.gcd 65536 2
def mk_gcd_big : Nat := Nat.gcd 70000 4096
theorem gcd_65534 (h : Q 65536 mk_gcd_65534) : Q 65536 2 := h
theorem gcd_65535 (h : Q 65536 mk_gcd_65535) : Q 65536 1 := h
theorem gcd_65536 (h : Q 65536 mk_gcd_65536) : Q 65536 2 := h
theorem gcd_big (h : Q 65536 mk_gcd_big) : Q 65536 16 := h

-- Expected-type side (d) holds the comparison, and % / / operands:
theorem beq_rhs_t (h : Q 65536 true) : Q 65536 (Nat.beq 65536 65536) := h
theorem cmp_mod_op (h : Q 65536 (Nat.beq (65536 % 7) 2)) : Q 65536 true := h
theorem cmp_div_op (h : Q 65536 (Nat.ble (65536 / 64) 1024)) : Q 65536 true := h

-- Open term holding a comparison (never a hole):
def cmp_open_wrap (n : Nat) : Bool := Nat.beq n 65536
theorem cmp_open (n : Nat) (h : Q 65536 (cmp_open_wrap n)) : Q 65536 (Nat.beq n 65536) := h

-- Data definition (no cast inside a data definition; the kernel checks directly):
def data_def : Bool := Nat.beq 10 10
axiom takeFalse : Q 65536 false → Nat
noncomputable def data_arg (h : Q 65536 (Nat.beq 65536 3)) : Nat := takeFalse h
theorem prop_arg (h : Q 65536 (Nat.beq 65536 3)) : Q 65536 false := h

-- Decisions over a closed equation at Nat, each side at 65,535, 65,536 and 65,537, true and false.
-- A true one needs the equation constant; a false one needs the refutation constant.
def dec_nat (a b : Nat) : Nat := if a = b then 65536 - 31 else 65536 - 30
theorem dnat_l_65535_f (h : Q 65536 (dec_nat 65535 3)) : Q 65536 65506 := h
theorem dnat_l_65536_f (h : Q 65536 (dec_nat 65536 3)) : Q 65536 65506 := h
theorem dnat_l_65537_f (h : Q 65536 (dec_nat 65537 3)) : Q 65536 65506 := h
theorem dnat_r_65535_f (h : Q 65536 (dec_nat 3 65535)) : Q 65536 65506 := h
theorem dnat_r_65536_f (h : Q 65536 (dec_nat 3 65536)) : Q 65536 65506 := h
theorem dnat_r_65537_f (h : Q 65536 (dec_nat 3 65537)) : Q 65536 65506 := h
theorem dnat_b_65535_t (h : Q 65536 (dec_nat 65535 65535)) : Q 65536 65505 := h
theorem dnat_b_65536_t (h : Q 65536 (dec_nat 65536 65536)) : Q 65536 65505 := h
theorem dnat_b_65537_t (h : Q 65536 (dec_nat 65537 65537)) : Q 65536 65505 := h
-- Neighbours of one value, so that the refutation separates 65,535 from 65,536 and 65,536 from 65,537:
theorem dnat_near_lo_f (h : Q 65536 (dec_nat 65535 65536)) : Q 65536 65506 := h
theorem dnat_near_hi_f (h : Q 65536 (dec_nat 65537 65536)) : Q 65536 65506 := h
-- The gcd = 0 test of the corpus shape, on a gcd that is not 0:
def dec_gcd (a b : Nat) : Nat := if Nat.gcd a b = 0 then 65536 - 31 else 65536 - 30
theorem dgcd_big_f (h : Q 65536 (dec_gcd 70000 4096)) : Q 65536 65506 := h
theorem dgcd_zero_t (h : Q 65536 (dec_gcd 0 0)) : Q 65536 65505 := h
-- Decisions at Bool and at Int (no refutation constant yet: these rows record what stops them):
def dec_bool (a b : Bool) : Nat := if a = b then 65536 - 31 else 65536 - 30
theorem dbool_f (h : Q 65536 (dec_bool (Nat.beq 65536 3) true)) : Q 65536 65506 := h
theorem dbool_t (h : Q 65536 (dec_bool (Nat.beq 65536 3) false)) : Q 65536 65505 := h
def dec_int (a b : Int) : Nat := if a = b then 65536 - 31 else 65536 - 30
theorem dint_f (h : Q 65536 (dec_int 65536 3)) : Q 65536 65506 := h
theorem dint_t (h : Q 65536 (dec_int 65536 65536)) : Q 65536 65505 := h
-- The opening of the parameter guard (chain_decision): an `Option` match whose scrutinee's evaluation ends in a
-- held decision. `opt_pick n` reduces to `Option.getD` on a match whose test is a `Decidable` equation at Nat.
def opt_pick (n : Nat) : Option Nat := if n = 70000 then some 65536 else none
theorem open_chain (h : Q 65536 ((opt_pick 70000).getD 0)) : Q 65536 65536 := h
theorem open_chain_f (h : Q 65536 ((opt_pick 70001).getD 0)) : Q 65536 0 := h

-- A chain the opening admits whose outer lemma the kernel checks on large literals (condition 3). The operands
-- are written as decimal literals (2 ^ 128 and 2 ^ 256): `2 ^ 1024` as a term exceeds Lean's elaboration depth.
def big128 : Nat := 340282366920938463463374607431768211456
def opt_big (n : Nat) : Option Nat := if n = big128 then some 65536 else none
theorem open_big_128 (h : Q 65536 ((opt_big big128).getD 0)) : Q 65536 65536 := h
def big256 : Nat :=
  115792089237316195423570985008687907853269984665640564039457584007913129639936
def opt_huge (n : Nat) : Option Nat := if n = big256 then some 65536 else none
theorem open_big_256 (h : Q 65536 ((opt_huge big256).getD 0)) : Q 65536 65536 := h


-- Planted-refusal target (pbeq renamed to Nat.beq with value const_false in litarith_beq_planted.ndjson):
theorem planted_beq (h : Q 65536 (pbeq 65536 3)) : Q 65536 false := h
end RLI434B

namespace RLI434B

-- Simple cases on closed operations, independent of any export.
theorem beq_bits_1023 (h : Q 65536 (Nat.beq 44942328371557897693232629769725618340449424473557664318357520289433168951375240783177119330601884005280028469967848339414697442203604155623211857659868531094441973356216371319075554900311523529863270738021251442209537670585615720368478277635206809290837627671146574559986811484619929076208839082406056034304 0)) : Q 65536 false := h
theorem ble_bits_1023 (h : Q 65536 (Nat.ble 44942328371557897693232629769725618340449424473557664318357520289433168951375240783177119330601884005280028469967848339414697442203604155623211857659868531094441973356216371319075554900311523529863270738021251442209537670585615720368478277635206809290837627671146574559986811484619929076208839082406056034304 0)) : Q 65536 false := h
theorem beq_bits_1024 (h : Q 65536 (Nat.beq 89884656743115795386465259539451236680898848947115328636715040578866337902750481566354238661203768010560056939935696678829394884407208311246423715319737062188883946712432742638151109800623047059726541476042502884419075341171231440736956555270413618581675255342293149119973622969239858152417678164812112068608 0)) : Q 65536 false := h
theorem ble_bits_1024 (h : Q 65536 (Nat.ble 89884656743115795386465259539451236680898848947115328636715040578866337902750481566354238661203768010560056939935696678829394884407208311246423715319737062188883946712432742638151109800623047059726541476042502884419075341171231440736956555270413618581675255342293149119973622969239858152417678164812112068608 0)) : Q 65536 false := h
theorem beq_bits_1025 (h : Q 65536 (Nat.beq 179769313486231590772930519078902473361797697894230657273430081157732675805500963132708477322407536021120113879871393357658789768814416622492847430639474124377767893424865485276302219601246094119453082952085005768838150682342462881473913110540827237163350510684586298239947245938479716304835356329624224137216 0)) : Q 65536 false := h
theorem ble_bits_1025 (h : Q 65536 (Nat.ble 179769313486231590772930519078902473361797697894230657273430081157732675805500963132708477322407536021120113879871393357658789768814416622492847430639474124377767893424865485276302219601246094119453082952085005768838150682342462881473913110540827237163350510684586298239947245938479716304835356329624224137216 0)) : Q 65536 false := h

def flip (b : Bool) : Bool := match b with | false => true | true => false
def choose (b : Bool) : Option Nat := match b with | false => none | true => some 65536
def bit (a b : Int) : Bool := decide (a = b)
def chain_term_15 : Nat := (choose (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (bit 3 4)))))))))))))))).getD 0
theorem chain_links_15 (h : Q 65536 chain_term_15) : Q 65536 0 := h
def chain_term_16 : Nat := (choose (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (bit 3 4))))))))))))))))).getD 0
theorem chain_links_16 (h : Q 65536 chain_term_16) : Q 65536 65536 := h
def chain_term_17 : Nat := (choose (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (flip (bit 3 4)))))))))))))))))).getD 0
theorem chain_links_17 (h : Q 65536 chain_term_17) : Q 65536 0 := h
def chain_term_t : Nat := (choose (flip (flip (bit 3 3)))).getD 0
-- a held `decide` of value true at the end of a chain (the swapped-value mutant's row)
theorem chain_links_t (h : Q 65536 chain_term_t) : Q 65536 65536 := h
end RLI434B
