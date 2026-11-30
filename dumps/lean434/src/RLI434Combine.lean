import Init

/- BET-1525 G-no part (b): fixtures of Lean.Omega.Constraint.combine through held decisions (tests/litarith_combine.v,
   README, "Transport of proof arguments across Nat literals"). Each theorem is `lhs = rhs` proved by `@id _ rfl`: the
   transport pass sees `Eq.refl lhs` against `lhs = rhs`. `combine` takes the larger lower bound and the smaller upper
   bound by `Int.instMax` and `Int.instMin`, whose `if a ≤ b` is a `match` on `Decidable` over a chain that waits on a held
   `Int` subtraction when an operand is 65536 or more. `comb_held_p` holds a Nat operation in a bound (the decision's
   proposition holds a term the round would hold); `opt_guard` is an `Option` match over a held decision (the parameter
   guard stays); `min_65535`, `min_65536` and `min_65537` are `min` at the held operation's bound. -/
namespace RLI434CB

open Lean.Omega

theorem comb_min_false : Constraint.combine ⟨some 70000, some 110000⟩ ⟨none, some 80000⟩ = (⟨some 70000, some 80000⟩ : Constraint) := @id _ rfl
theorem comb_min_true : Constraint.combine ⟨some 70000, some 80000⟩ ⟨none, some 110000⟩ = (⟨some 70000, some 80000⟩ : Constraint) := @id _ rfl
theorem comb_max_true : Constraint.combine ⟨some 70000, some 110000⟩ ⟨some 90000, none⟩ = (⟨some 90000, some 110000⟩ : Constraint) := @id _ rfl
theorem comb_both : Constraint.combine ⟨some 70000, some 110000⟩ ⟨some 90000, some 80000⟩ = (⟨some 90000, some 80000⟩ : Constraint) := @id _ rfl
theorem comb_held_p : Constraint.combine ⟨some 70000, some (Int.ofNat (70000 * 2))⟩ ⟨none, some 90000⟩ = (⟨some 70000, some 90000⟩ : Constraint) := @id _ rfl
theorem min_65535 : min (65535 : Int) 65534 = 65534 := @id _ rfl
theorem min_65536 : min (65536 : Int) 65535 = 65535 := @id _ rfl
theorem min_65537 : min (65537 : Int) 65536 = 65536 := @id _ rfl
theorem opt_guard : Option.getD (if (70000 : Int) ≤ 90000 then some (90000 : Int) else none) 70000 = 90000 := @id _ rfl

end RLI434CB
