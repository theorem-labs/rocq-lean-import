import Init

/- BET-1525 G-b (the literal skip in `fill_ops`): pairs at `Int` whose two sides have different heads (`Int.ofNat` of a Nat term, and
   an `OfNat` literal), so that literal arithmetic evaluates them (`ec_hole`) and `fill_ops` walks their normal forms. Each theorem is a
   proposition whose proof argument is an `@id` of `rfl` at a type the pair converts by arithmetic (the shape of `RLI434D.two_args`).
   `sk_odd`: a held `*` and a `+ 1`; the value 140001 is odd, so its literal form has a `Nat.succ` at the top (the skip). `sk_even`: the value
   140000 is even, its form has a `Nat.double` at the top (walked down to the first `Nat.succ`). `sk_succ`, `sk_succ2`: a `Nat.succ` (two of
   them) over a held `*`: a run of `Nat.succ` that is no literal (walked in a loop, its base replaced). `sk_lit_only`: a `Nat.succ` over a
   literal, no operation held. -/
namespace RLI434SK

theorem sk_odd : ∃ x : Int, x = 140001 := ⟨140001, @id (Int.ofNat (70000 * 2 + 1) = 140001) rfl⟩

theorem sk_even : ∃ x : Int, x = 140000 := ⟨140000, @id (Int.ofNat (70000 * 2) = 140000) rfl⟩

theorem sk_succ : ∃ x : Int, x = 140001 := ⟨140001, @id (Int.ofNat (Nat.succ (70000 * 2)) = 140001) rfl⟩

theorem sk_succ2 : ∃ x : Int, x = 140002 := ⟨140002, @id (Int.ofNat (Nat.succ (Nat.succ (70000 * 2))) = 140002) rfl⟩

theorem sk_lit_only : ∃ x : Int, x = 140001 := ⟨140001, @id (Int.ofNat (Nat.succ 140000) = 140001) rfl⟩

end RLI434SK
