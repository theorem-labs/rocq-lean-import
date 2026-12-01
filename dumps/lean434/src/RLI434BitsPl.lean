import Init
import RLI434BitsOr

/- BET-1525: the rows of tests/litarith_bits_planted.v. Four theorems pass a proof of `Q 65536 (f ..)` where its value
   is expected, `f` a wrapper (`pshl`, `por`, `pbeq`, `pble`) of Lean's `Nat.shiftLeft`, `Nat.lor`, `Nat.beq`, `Nat.ble`:
   the export `dumps/lean434/bits_planted.ndjson` gives the wrapper the name of the library function and a wrong value
   (README of that directory). `fv_ok` and `fv_diff` are two pairs of `BitVec 32` terms of one value over 65,536 each; in
   that export the references to `fv_diff_d` and to `fv_diff_w` are exchanged, so that `fv_diff` is a pair of two
   different values. -/
namespace RLI434BP

axiom Q {α : Type} : Nat → α → Prop

def cfirst (a _ : Nat) : Nat := a
def cfalse (_ _ : Nat) : Bool := false
def ctrue (_ _ : Nat) : Bool := true
def pshl (a b : Nat) : Nat := Nat.shiftLeft a b
def por (a b : Nat) : Nat := Nat.lor a b
def pbeq (a b : Nat) : Bool := Nat.beq a b
def pble (a b : Nat) : Bool := Nat.ble a b

theorem planted_shl (h : Q 65536 (pshl 65536 1)) : Q 65536 131072 := h
theorem planted_or (h : Q 65536 (por 65536 5)) : Q 65536 65541 := h
theorem planted_beq (h : Q 65536 (pbeq 65536 3)) : Q 65536 false := h
theorem planted_ble (h : Q 65536 (pble 3 65536)) : Q 65536 true := h

def fv_ok_a : BitVec 32 := BitVec.ofNat 32 (65536 + 1)
def fv_ok_d : BitVec 32 := BitVec.ofNat 32 65537
theorem fv_ok (h : Q 65536 fv_ok_a) : Q 65536 fv_ok_d := h

def fv_diff_a : BitVec 32 := BitVec.ofNat 32 (65536 + 1)
def fv_diff_d : BitVec 32 := BitVec.ofNat 32 65537
def fv_diff_w : BitVec 32 := BitVec.ofNat 32 65538
theorem fv_diff (h : Q 65536 fv_diff_a) : Q 65536 fv_diff_d := h

end RLI434BP
