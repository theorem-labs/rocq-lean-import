import Init

/- BET-1525: a proof of the statement of Lean's `Nat.two_pow_add_eq_or_of_lt`, which the proof casts of literal
   arithmetic use for a `|||` (README, "Transport of proof arguments across Nat literals"). Lean's own proof reaches
   `Nat.mul_add_div`, whose closure the importer needs 24 minutes and 18 GiB for; this one follows `Nat.bitwise`'s
   equation by induction on the exponent. `dumps/lean434/bits.ndjson` gives `or_thm` the name of Lean's theorem. -/
namespace RLI434BO

theorem bw (f : Bool → Bool → Bool) (n m : Nat) :
    Nat.bitwise f n m =
      if n = 0 then (if f false true then m else 0)
      else if m = 0 then (if f true false then n else 0)
      else if f (decide (n % 2 = 1)) (decide (m % 2 = 1)) then
        Nat.bitwise f (n / 2) (m / 2) + Nat.bitwise f (n / 2) (m / 2) + 1
      else Nat.bitwise f (n / 2) (m / 2) + Nat.bitwise f (n / 2) (m / 2) := by
  first
    | (rw [Nat.bitwise]; done)
    | (rw [Nat.bitwise]; rfl)
    | (unfold Nat.bitwise; rfl)
    | simp [Nat.bitwise]

theorem lz (m : Nat) : Nat.bitwise or 0 m = m := by
  have c0 : ((0 : Nat) = 0) := rfl
  have c1 : (or false true = true) := rfl
  rw [bw, if_pos c0, if_pos c1]

theorem rz (n : Nat) : Nat.bitwise or n 0 = n := by
  by_cases hn : n = 0
  · subst hn; exact lz 0
  · have c0 : ((0 : Nat) = 0) := rfl
    have c1 : (or true false = true) := rfl
    rw [bw, if_neg hn, if_pos c0, if_pos c1]

theorem step (x b : Nat) (hx : x ≠ 0) (hb : b ≠ 0) :
    Nat.bitwise or (2 * x) b = Nat.bitwise or x (b / 2) + Nat.bitwise or x (b / 2) + b % 2 := by
  have h1 : 2 * x ≠ 0 := Nat.mul_ne_zero (by decide) hx
  have e1 : 2 * x / 2 = x := Nat.mul_div_right x (by decide)
  have e2 : 2 * x % 2 = 0 := Nat.mul_mod_right 2 x
  rw [bw, if_neg h1, if_neg hb, e1, e2]
  rcases Nat.mod_two_eq_zero_or_one b with hm | hm
  · have c : ¬ (or (decide (0 = 1)) (decide (0 = 1)) = true) := by decide
    rw [hm, if_neg c]
    exact (Nat.add_zero _).symm
  · have c : (or (decide (0 = 1)) (decide (1 = 1)) = true) := by decide
    rw [hm, if_pos c]

theorem arith (x q r b : Nat) (hd : 2 * q + r = b) : 2 * x + b = x + q + (x + q) + r := by
  subst hd
  rw [Nat.add_add_add_comm x q x q, Nat.two_mul x, Nat.two_mul q, Nat.add_assoc (x + x) (q + q) r]

theorem or_main (i : Nat) : ∀ (b : Nat), b < 2 ^ i → ∀ (a : Nat),
    2 ^ i * a + b = Nat.bitwise or (2 ^ i * a) b := by
  induction i with
  | zero =>
    intro b hb a
    have h0 : b = 0 := by
      rw [Nat.pow_zero] at hb
      exact Nat.eq_zero_of_le_zero (Nat.le_of_lt_succ hb)
    subst h0
    rw [Nat.pow_zero, Nat.one_mul, Nat.add_zero]
    exact (rz a).symm
  | succ i ih =>
    intro b hb a
    have hb2 : b / 2 < 2 ^ i := by
      apply (Nat.div_lt_iff_lt_mul (by decide)).2
      rw [← Nat.pow_succ]
      exact hb
    have ih' := ih (b / 2) hb2 a
    have hc : 2 ^ (i + 1) * a = 2 * (2 ^ i * a) := by
      rw [Nat.pow_succ, Nat.mul_comm (2 ^ i) 2, Nat.mul_assoc]
    rw [hc]
    by_cases hx : 2 ^ i * a = 0
    · rw [hx, Nat.mul_zero, Nat.zero_add]
      exact (lz b).symm
    · by_cases hb0 : b = 0
      · subst hb0
        rw [Nat.add_zero]
        exact (rz _).symm
      · rw [step _ _ hx hb0, ← ih']
        exact arith _ _ _ _ (Nat.div_add_mod b 2)

theorem or_thm (i b : Nat) (b_lt : b < 2 ^ i) (a : Nat) : 2 ^ i * a + b = 2 ^ i * a ||| b :=
  or_main i b b_lt a

example : @or_thm = @Nat.two_pow_add_eq_or_of_lt := rfl

end RLI434BO
