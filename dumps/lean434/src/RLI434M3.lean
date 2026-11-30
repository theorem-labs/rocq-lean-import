import Init

/- BET-1525 G-b revision 2: mutant m3 (scrutinee-only key in `find_valued`). Two held decisions with the same
   scrutinee `Int.decLe 70000 90000` and two distinct (convertible, not structurally equal) match parameters:
   `LE.le 70000 90000` (`a ≤ b`) and `Int.le 70000 90000`. -/
namespace RLI434M3

def f (a b : Int) : Int := @ite Int (a ≤ b) (Int.decLe a b) 1 0
def g (a b : Int) : Int := @ite Int (Int.le a b) (Int.decLe a b) 1 0

theorem m3_pair : (f 70000 90000, g 70000 90000) = ((1 : Int), (1 : Int)) := @id _ rfl
theorem m3_sum : f 70000 90000 + g 70000 90000 = 2 := @id _ rfl
theorem m3_direct :
    (@ite Int ((70000 : Int) ≤ 90000) (Int.decLe 70000 90000) 1 0,
     @ite Int (Int.le (70000 : Int) 90000) (Int.decLe 70000 90000) 1 0) = ((1 : Int), (1 : Int)) := @id _ rfl

def f2 (a b : Int) : Int := @ite Int (a ≤ b) (Int.decLe a b) b a
def g2 (a b : Int) : Int := @ite Int (Int.le a b) (Int.decLe a b) b a
theorem m3_nest : f2 (g2 70000 90000) (f2 70000 90000) = 90000 := @id _ rfl

end RLI434M3
