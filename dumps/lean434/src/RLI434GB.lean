import Init

/- BET-1525 G-b (decision memo per outer pair, literal skip in `fill_ops`): rows whose pairs share a held decision, and rows
   whose pair holds a Nat literal or a `Nat.succ` run at the walk. Each theorem is a proposition whose proof argument is an
   `@id` of `rfl` at a type the pair converts by arithmetic (the shape of `RLI434D.two_args`).
   `pair_same`: two pairs of one entry, the same held decision `max 70000 90000` in both (the second pair's other term is
   that decision plus one). `pair_big_small`, `pair_small_big`: a pair of four levels of `max` (the largest the decision
   block has) and a pair of its innermost decision, in both orders. `ent_a`, `ent_b`: two entries with the same pair.
   `sk_*`: the literal skip: an odd literal (a `Nat.succ` at the top of its form), an even one (a `Nat.double` at the top),
   a `Nat.succ` over a held operation, two of them, and a `Nat.succ` over a literal with no operation. -/
namespace RLI434GB

theorem pair_same : (∃ x : Int, x = 90000) ∧ (∃ y : Int, y = 90001) :=
  ⟨⟨90000, @id (max (70000 : Int) 90000 = 90000) rfl⟩, ⟨90001, @id (max (70000 : Int) 90000 + 1 = 90001) rfl⟩⟩

theorem pair_big_small : (∃ x : Int, x = 110000) ∧ (∃ y : Int, y = 90000) :=
  ⟨⟨110000, @id (max (max (max (max (70000 : Int) 90000) 110000) 80000) 100000 = 110000) rfl⟩,
   ⟨90000, @id (max (70000 : Int) 90000 = 90000) rfl⟩⟩

theorem pair_small_big : (∃ y : Int, y = 90000) ∧ (∃ x : Int, x = 110000) :=
  ⟨⟨90000, @id (max (70000 : Int) 90000 = 90000) rfl⟩,
   ⟨110000, @id (max (max (max (max (70000 : Int) 90000) 110000) 80000) 100000 = 110000) rfl⟩⟩

theorem ent_a : ∃ x : Int, x = 90000 := ⟨90000, @id (max (70000 : Int) 90000 = 90000) rfl⟩

theorem ent_b : ∃ x : Int, x = 90000 := ⟨90000, @id (max (70000 : Int) 90000 = 90000) rfl⟩

theorem sk_odd : ∃ x : Nat, x = 140001 := ⟨140001, @id (70000 * 2 + 1 = 140001) rfl⟩

theorem sk_even : ∃ x : Nat, x = 140000 := ⟨140000, @id (70000 * 2 = 140000) rfl⟩

theorem sk_succ : ∃ x : Nat, x = 140001 := ⟨140001, @id (Nat.succ (70000 * 2) = 140001) rfl⟩

theorem sk_succ2 : ∃ x : Nat, x = 140002 := ⟨140002, @id (Nat.succ (Nat.succ (70000 * 2)) = 140002) rfl⟩

theorem sk_lit_only : ∃ x : Nat, x = 140001 := ⟨140001, @id (Nat.succ 140000 = 140001) rfl⟩

end RLI434GB
