/- The fixture of tests/fin_transport_fb_whd.v (row M2-budget-nv of the transport tests; mutant M49: a head
   reduction that falls back with no value instead of stopping): RLI434B.bud_fb's shape, a UInt8 value that only a
   head reduction could read, where the reduction gives no value (66 steps, past the cap of 64) and each of its
   levels substitutes the ballast b at two places, so that the reduction's own debit F is much larger than the debit
   R the argument takes after it. -/
import Init

set_option maxRecDepth 4096

namespace RLI434FW

macro "repeatSucc " n:num t:term : term => do
  let mut e := t
  for _ in [:n.getNat] do e ← `(Nat.succ $e)
  return e

def pick (a _ : Nat) : Nat := a

def d0 (_ : Nat) : Nat := 125
def d1 (b : Nat) : Nat := pick (d0 b) b
def d2 (b : Nat) : Nat := pick (d1 b) b
def d3 (b : Nat) : Nat := pick (d2 b) b
def d4 (b : Nat) : Nat := pick (d3 b) b
def d5 (b : Nat) : Nat := pick (d4 b) b
def d6 (b : Nat) : Nat := pick (d5 b) b
def d7 (b : Nat) : Nat := pick (d6 b) b
def d8 (b : Nat) : Nat := pick (d7 b) b
def d9 (b : Nat) : Nat := pick (d8 b) b
def d10 (b : Nat) : Nat := pick (d9 b) b
def d11 (b : Nat) : Nat := pick (d10 b) b
def d12 (b : Nat) : Nat := pick (d11 b) b
def d13 (b : Nat) : Nat := pick (d12 b) b
def d14 (b : Nat) : Nat := pick (d13 b) b
def d15 (b : Nat) : Nat := pick (d14 b) b
def d16 (b : Nat) : Nat := pick (d15 b) b
theorem whd_nv (v : UInt8) (h : v ≤ UInt8.ofNatLT 125 (by decide)) : v ≤ UInt8.ofNat (d16 (repeatSucc 1000 0)) := h

end RLI434FW
