import Init

/- Fixtures of literal arithmetic's `Nat.gcd` (the `Gcd` row: its certificate from Lean's `Nat.gcd_rec`,
   `Nat.gcd_zero_left` and `Nat.gcd_zero_right`) and of the one exception to the hidden-operand rule: a `Nat.gcd`,
   held, waiting or computed below 65,536, whose operands the evaluation computes inside one head step of an
   equation side.
   Each theorem passes a proof of `Q 65536 a` where `Q 65536 d` is expected; `Q` is an axiom, so the argument
   passes the gate (literal 65536) and the pair `a` vs `d` is evaluated by literal arithmetic. -/
namespace RLI434G

set_option maxRecDepth 200000
set_option maxHeartbeats 0

axiom Q {α : Type} : Nat → α → Prop
axiom axN : Nat

-- Planted lemmas (renamed into `Nat` in the planted exports, the library's own renamed away): a zero-left lemma
-- whose zero is not 0 (the kernel refuses its instance), a zero-right lemma whose right side is not the
-- operand (the pass reads it as of an unexpected type), and two `Nat.gcd_rec` lemmas whose shape the pass checks
-- before it builds a certificate: the left side with its operands swapped, and the right side `gcd (n % m) n`,
-- not `gcd (n % m) m`. `weirdZero` is no instance: it is named where it is used.
def weirdZero : OfNat Nat 0 := ⟨5⟩
axiom bad_zero_left (y : Nat) : Nat.gcd (@OfNat.ofNat Nat 0 weirdZero) y = y
axiom bad_zero_right (n : Nat) : Nat.gcd n 0 = 0
axiom bad_gcd_rec_lhs (m n : Nat) : Nat.gcd n m = Nat.gcd (n % m) m
axiom bad_gcd_rec_rhs (m n : Nat) : Nat.gcd m n = Nat.gcd (n % m) n
-- A `Nat.gcd_rec` of the shape of Lean's `Nat.gcd_comm`: each round swaps the operands, so no round decreases
-- and the rounds would never end. The pass refuses it at the gate, by its statement.
axiom bad_gcd_comm (m n : Nat) : Nat.gcd m n = Nat.gcd n m

-- The certificate: a zero on each side (the theorem's instance directly, and cast along a computed zero),
-- one, equal operands, coprime operands, Euclid rounds, both zero (computed directly), large operands.
theorem z_left (h : Q 65536 (Nat.gcd 0 70000)) : Q 65536 70000 := h
theorem z_right (h : Q 65536 (Nat.gcd 70000 0)) : Q 65536 70000 := h
theorem z_cast_l (h : Q 65536 (Nat.gcd (70000 - 70000) 70001)) : Q 65536 70001 := h
theorem z_cast_r (h : Q 65536 (Nat.gcd 70001 (70000 - 70000))) : Q 65536 70001 := h
theorem one_l (h : Q 65536 (Nat.gcd 1 70000)) : Q 65536 1 := h
theorem one_r (h : Q 65536 (Nat.gcd 70000 1)) : Q 65536 1 := h
theorem equal (h : Q 65536 (Nat.gcd 70000 70000)) : Q 65536 70000 := h
theorem coprime (h : Q 65536 (Nat.gcd 70001 70000)) : Q 65536 1 := h
theorem rounds (h : Q 65536 (Nat.gcd 70000 4096)) : Q 65536 16 := h
theorem both_zero (h : Q 65536 (Nat.gcd 0 0)) : Q 65536 0 := h
theorem big_zero_r (h : Q 65536 (Nat.gcd 18446744073709551616 0)) : Q 65536 18446744073709551616 := h
theorem big_zero_l (h : Q 65536 (Nat.gcd 0 18446744073709551616)) : Q 65536 18446744073709551616 := h
theorem big_round (h : Q 65536 (Nat.gcd 1 18446744073709551616)) : Q 65536 1 := h

-- The hold boundary: an operand at 65,535 (computed directly), 65,536 and 65,537 (held), on each side.
theorem b_l_65535 (h : Q 65536 (Nat.gcd 65535 2)) : Q 65536 1 := h
theorem b_l_65536 (h : Q 65536 (Nat.gcd 65536 2)) : Q 65536 2 := h
theorem b_l_65537 (h : Q 65536 (Nat.gcd 65537 2)) : Q 65536 1 := h
theorem b_r_65535 (h : Q 65536 (Nat.gcd 2 65535)) : Q 65536 1 := h
theorem b_r_65536 (h : Q 65536 (Nat.gcd 2 65536)) : Q 65536 2 := h
theorem b_r_65537 (h : Q 65536 (Nat.gcd 2 65537)) : Q 65536 1 := h

-- Operands with no value: an axiom, and a literal of more than 1024 bits (2 ^ 1024).
noncomputable def mk_absent : Nat := Nat.gcd axN 70000
noncomputable def mk_absent' : Nat := Nat.gcd axN 70000
theorem absent (h : Q 65536 mk_absent) : Q 65536 mk_absent' := h
def mk_1025 : Nat := Nat.gcd 179769313486231590772930519078902473361797697894230657273430081157732675805500963132708477322407536021120113879871393357658789768814416622492847430639474124377767893424865485276302219601246094119453082952085005768838150682342462881473913110540827237163350510684586298239947245938479716304835356329624224137216 3
def mk_1025' : Nat := Nat.gcd 179769313486231590772930519078902473361797697894230657273430081157732675805500963132708477322407536021120113879871393357658789768814416622492847430639474124377767893424865485276302219601246094119453082952085005768838150682342462881473913110540827237163350510684586298239947245938479716304835356329624224137216 3
theorem bits_1025 (h : Q 65536 mk_1025) : Q 65536 mk_1025' := h

-- Under a binder and at a type (operands of their own, not `rounds`'s, so that `certify_gcd` runs on them and not
-- on a cached equality), inside and around a `%`.
theorem binder (h : Q 65536 (fun x : Nat => Nat.gcd 70002 4098 + x)) : Q 65536 (fun x : Nat => 6 + x) := h
theorem at_type (h : Q 65536 (@List.nil (Fin (Nat.gcd 81920 6144)))) : Q 65536 (@List.nil (Fin 2048)) := h
theorem mod_in_gcd (h : Q 65536 (Nat.gcd (70000 % 4097) 70000)) : Q 65536 1 := h
theorem gcd_in_mod (h : Q 65536 (Nat.gcd 70000 4096 % 70001)) : Q 65536 16 := h

-- An equation side of a held decision whose root operation evaluates an operand inside one head step.
def dec_nat (a b : Nat) : Nat := if a = b then 65536 - 31 else 65536 - 30
def g0 (x : Nat) : Nat := if x = 5 then 7 else 9
-- Inside the exception: a held `Nat.gcd` (70000 holds it) whose operand `g0 3` is evaluated to 9.
theorem e_gcd (h : Q 65536 (dec_nat (Nat.gcd (g0 3) 70000) 1)) : Q 65536 65505 := h
-- The fold of the corpus' shape (`List.foldr` of `Nat.gcd` over `Int.natAbs`), zero against 2 ^ 64:
def ilgcd (xs : List Int) : Nat := List.foldr (fun x g => Nat.gcd x.natAbs g) 0 xs
def dec_zero (n : Nat) : Nat := if n = 0 then 65536 - 31 else 65536 - 30
theorem e_fold (h : Q 65536 (dec_zero (ilgcd [0, 0, 0, 18446744073709551616]))) : Q 65536 65506 := h
-- The same fold with a product computed directly inside an operand (`-1 * 0`):
theorem e_fold_mul (h : Q 65536 (dec_zero (ilgcd [-1 * 0, 0, 18446744073709551616]))) : Q 65536 65506 := h
-- Two operations in one head step: the held gcd over a `+` computed directly (no certificate), or held.
theorem e_two_direct (h : Q 65536 (dec_nat (Nat.gcd (g0 3 + 1) 70000) 10)) : Q 65536 65505 := h
theorem e_two_held (h : Q 65536 (dec_nat (Nat.gcd (g0 3 + 65536) 70000) 5)) : Q 65536 65505 := h
-- Inside the exception under the approved rule (any `Nat.gcd`, held, waiting or computed directly): a `Nat.gcd`
-- computed directly (its operands and value below 65,536) whose equation is held by the other side (3 against
-- 70000), and a `Nat.gcd` that waits (its operand a `cond` on a held comparison). Each waives the guard, so each
-- side gets a lemma; without the exception (arm `none`) the first is declined.
theorem e_gcd_small (h : Q 65536 (dec_nat (Nat.gcd (g0 3) 6) 70000)) : Q 65536 65506 := h
theorem e_gcd_wait (h : Q 65536 (dec_nat (Nat.gcd (cond (Nat.beq 65536 65536) 10 20) 70000) 10)) : Q 65536 65505 := h
-- a comparison over a held gcd.
def dec_bool (a b : Bool) : Nat := if a = b then 65536 - 31 else 65536 - 30
theorem e_cmp (h : Q 65536 (dec_bool (Nat.beq (Nat.gcd (g0 3) 70000) 1) true)) : Q 65536 65505 := h
-- Outside the exception (the guard declines; no lemma for the side). The nearest cases to the exception are
-- the other operations of the same shape: a held `+`, `/` and `%`, each evaluating `g0 3` inside one head
-- step. A mutant that widens the exception to any operation turns these rows red (they cast).
theorem e_add (h : Q 65536 (dec_nat (g0 3 + 70000) 70009)) : Q 65536 65505 := h
theorem e_div (h : Q 65536 (dec_nat (Nat.div (g0 3) 70000) 0)) : Q 65536 65505 := h
theorem e_mod (h : Q 65536 (dec_nat (Nat.mod (g0 3) 70000) 9)) : Q 65536 65505 := h
-- Two held operations in one head step, in the reverse order of `e_two_held`: the held operation over a held
-- gcd (70000 holds it) that evaluates its operand `g0 3`. The inner gcd is certified, the outer `+`, `/` or `%`
-- is not exempt, so the guard declines each side.
theorem e_add_gcd (h : Q 65536 (dec_nat (Nat.gcd (g0 3) 70000 + 5) 6)) : Q 65536 65505 := h
theorem e_div_gcd (h : Q 65536 (dec_nat (Nat.div (Nat.gcd (g0 3) 70000) 1) 1)) : Q 65536 65505 := h
theorem e_mod_gcd (h : Q 65536 (dec_nat (Nat.mod (Nat.gcd (g0 3) 70000) 2) 1)) : Q 65536 65505 := h

-- Planted exports' targets (a refused instance, a lemma of an unexpected type, two `Nat.gcd_rec` of the wrong
-- shape; the export without a lemma):
theorem p_zero_left (h : Q 65536 (Nat.gcd 0 70000)) : Q 65536 70000 := h
theorem p_zero_right (h : Q 65536 (Nat.gcd 70000 0)) : Q 65536 70000 := h
theorem p_round (h : Q 65536 (Nat.gcd 70000 4096)) : Q 65536 16 := h
end RLI434G
