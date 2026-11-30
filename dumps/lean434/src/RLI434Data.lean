import Init

/- BET-1525 G-no part (b) revision 3: a closed proof argument inside data (no cast inside a data definition, the architect's
   06:37Z condition 2). `data_ok` and `data_opt` are definitions of data (a `Subtype`, an `Option` of one) whose proof field is
   `@id (min 70000 80000 = 70000) rfl` where `70000 = 70000` is expected: the pair `min 70000 80000` against `70000` needs a held
   decision. `prop_ok` and `prop_pair` are the same pair in a proposition (controls); `two_args` has two such proof arguments in one
   proposition (the taken-id row: the first argument's lemma id is declared before the import, the second argument still casts). -/
namespace RLI434D

def data_ok : {x : Int // x = 70000} := ⟨70000, @id (min (70000 : Int) 80000 = 70000) rfl⟩
def data_opt : Option {x : Int // x = 70000} := some ⟨70000, @id (min (70000 : Int) 80000 = 70000) rfl⟩
theorem prop_ok : min (70000 : Int) 80000 = 70000 := @id _ rfl
theorem prop_pair : ∃ x : Int, x = 70000 := ⟨70000, @id (min (70000 : Int) 80000 = 70000) rfl⟩
theorem two_args : (∃ x : Int, x = 70000) ∧ (∃ y : Int, y = 70000) :=
  ⟨⟨70000, @id (min (70000 : Int) 80000 = 70000) rfl⟩, ⟨70000, @id (min (70000 : Int) 90000 = 70000) rfl⟩⟩

end RLI434D
