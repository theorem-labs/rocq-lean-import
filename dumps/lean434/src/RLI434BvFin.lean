import Init

/- The BitVec pairs of the Fin case (tests/bvfin_transport.v, tests/bvfin_planted.v): Lean's
   `BitVec.ofNat w k % BitVec.ofNat w 32` against `BitVec.ofNat w k`, the pair that the nine
   `Init.Data.String.Decode` theorems (`ByteArray.utf8DecodeChar?.toBitVec_assemble*Unchecked`,
   `String.toBitVec_getElem_utf8EncodeChar_*_of_utf8Size_eq_*`) hold from `UInt32.toBitVec_shiftLeft`,
   `UInt32.toBitVec_shiftRight` and `UInt32.toBitVec_ofNat` (k = 6, 12, 18). The `%` side's `Fin` value is
   `BitVec.toNat (BitVec.ofNat w k) % BitVec.toNat (BitVec.ofNat w 32)`, whose divisor is read through
   `BitVec.toNat`. Rocq's kernel converts the two sides at once at width 12 and far longer than a short entry
   limit from width 16. Each row is one theorem whose proof argument `h` has the `%` side where the
   expected type has the other; `g` ignores its argument, so that Lean accepts a pair the Fin case does not
   prove equal (different values, an open side, an unreadable divisor). -/
namespace RLI434BV

def g (w : Nat) (_ : BitVec w) : Prop := True

/- The width boundary (12 fast, 16 slow for the kernel), its neighbours, and the three shifts at 32. -/
theorem sh_w8_k6 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 6 % BitVec.ofNat 8 32) = x) :
    x >>> BitVec.ofNat 8 6 = x := h
theorem sh_w12_k6 (x : BitVec 12) (h : x >>> (BitVec.ofNat 12 6 % BitVec.ofNat 12 32) = x) :
    x >>> BitVec.ofNat 12 6 = x := h
theorem sh_w15_k6 (x : BitVec 15) (h : x >>> (BitVec.ofNat 15 6 % BitVec.ofNat 15 32) = x) :
    x >>> BitVec.ofNat 15 6 = x := h
theorem sh_w16_k6 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 6 % BitVec.ofNat 16 32) = x) :
    x >>> BitVec.ofNat 16 6 = x := h
theorem sh_w17_k6 (x : BitVec 17) (h : x >>> (BitVec.ofNat 17 6 % BitVec.ofNat 17 32) = x) :
    x >>> BitVec.ofNat 17 6 = x := h
theorem sh_w24_k6 (x : BitVec 24) (h : x >>> (BitVec.ofNat 24 6 % BitVec.ofNat 24 32) = x) :
    x >>> BitVec.ofNat 24 6 = x := h
theorem sh_w32_k6 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 6 % BitVec.ofNat 32 32) = x) :
    x >>> BitVec.ofNat 32 6 = x := h
theorem sh_w32_k12 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 12 % BitVec.ofNat 32 32) = x) :
    x >>> BitVec.ofNat 32 12 = x := h
theorem sh_w32_k18 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 18 % BitVec.ofNat 32 32) = x) :
    x >>> BitVec.ofNat 32 18 = x := h
/- The shift to the left, as `UInt32.toBitVec_shiftLeft` gives it. -/
theorem shl_w32_k12 (x : BitVec 32) (h : x <<< (BitVec.ofNat 32 12 % BitVec.ofNat 32 32) = x) :
    x <<< BitVec.ofNat 32 12 = x := h

/- Widths 1 and 0: at width 1 the divisor `32 % 2` is 0 (Lean's `x % 0 = x`); `3 % 2 = 1` by `1 % 2 = 1` is 0.
   At width 0 every value is 0, the divisor too. -/
theorem sh_w1_k6 (x : BitVec 1) (h : x >>> (BitVec.ofNat 1 6 % BitVec.ofNat 1 32) = x) :
    x >>> BitVec.ofNat 1 6 = x := h
theorem sh_w1_d1 (x : BitVec 1) (h : x >>> (BitVec.ofNat 1 3 % BitVec.ofNat 1 1) = x) :
    x >>> BitVec.ofNat 1 0 = x := h
theorem sh_w0_k6 (x : BitVec 0) (h : x >>> (BitVec.ofNat 0 6 % BitVec.ofNat 0 32) = x) :
    x >>> BitVec.ofNat 0 6 = x := h

/- A width that is no literal: a constant, and a variable (an open side). -/
def W : Nat := 32
theorem sh_wdef_k6 (x : BitVec W) (h : x >>> (BitVec.ofNat W 6 % BitVec.ofNat W 32) = x) :
    x >>> BitVec.ofNat W 6 = x := h
theorem open_w (w : Nat) (h : g w (BitVec.ofNat w 6 % BitVec.ofNat w 32)) : g w (BitVec.ofNat w 6) := h
/- An open value, and two closed values that differ. -/
theorem open_k (k : Nat) (h : g 32 (BitVec.ofNat 32 k % BitVec.ofNat 32 32)) : g 32 (BitVec.ofNat 32 k) := h
theorem differ_k6 (h : g 32 (BitVec.ofNat 32 6 % BitVec.ofNat 32 32)) : g 32 (BitVec.ofNat 32 7) := h

/- `BitVec.toNat (BitVec.ofNat w m)` at m = 2 ^ w - 1, 2 ^ w and 2 ^ w + 1, as the divisor (6 % 255 = 6;
   6 % 0 = 6; 6 % 1 = 0) and as the dividend (255 % 32 = 31, 0, 1), at width 8 and at width 16, where
   2 ^ 16 = 65536 is also the Fin case's ceiling. -/
theorem dv8_255 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 6 % BitVec.ofNat 8 255) = x) :
    x >>> BitVec.ofNat 8 6 = x := h
theorem dv8_256 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 6 % BitVec.ofNat 8 256) = x) :
    x >>> BitVec.ofNat 8 6 = x := h
theorem dv8_257 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 6 % BitVec.ofNat 8 257) = x) :
    x >>> BitVec.ofNat 8 0 = x := h
theorem dd8_255 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 255 % BitVec.ofNat 8 32) = x) :
    x >>> BitVec.ofNat 8 31 = x := h
theorem dd8_256 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 256 % BitVec.ofNat 8 32) = x) :
    x >>> BitVec.ofNat 8 0 = x := h
theorem dd8_257 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 257 % BitVec.ofNat 8 32) = x) :
    x >>> BitVec.ofNat 8 1 = x := h
theorem dv16_65535 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 6 % BitVec.ofNat 16 65535) = x) :
    x >>> BitVec.ofNat 16 6 = x := h
theorem dv16_65536 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 6 % BitVec.ofNat 16 65536) = x) :
    x >>> BitVec.ofNat 16 6 = x := h
theorem dv16_65537 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 6 % BitVec.ofNat 16 65537) = x) :
    x >>> BitVec.ofNat 16 0 = x := h
theorem dd16_65535 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 65535 % BitVec.ofNat 16 32) = x) :
    x >>> BitVec.ofNat 16 31 = x := h
theorem dd16_65536 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 65536 % BitVec.ofNat 16 32) = x) :
    x >>> BitVec.ofNat 16 0 = x := h
theorem dd16_65537 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 65537 % BitVec.ofNat 16 32) = x) :
    x >>> BitVec.ofNat 16 1 = x := h

/- Literals of 5000 or more (the importer's binary form) around its first one, and at the Fin case's ceiling
   (the divisor 65536 and the dividend 65536 are not read: no Fin value). -/
theorem lit4999 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 4999 % BitVec.ofNat 32 8192) = x) :
    x >>> BitVec.ofNat 32 4999 = x := h
theorem lit5000 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 5000 % BitVec.ofNat 32 8192) = x) :
    x >>> BitVec.ofNat 32 5000 = x := h
theorem lit5001 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 5001 % BitVec.ofNat 32 8192) = x) :
    x >>> BitVec.ofNat 32 5001 = x := h
theorem lit65535 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 65535 % BitVec.ofNat 32 65536) = x) :
    x >>> BitVec.ofNat 32 65535 = x := h
theorem lit65536 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 65536 % BitVec.ofNat 32 70000) = x) :
    x >>> BitVec.ofNat 32 65536 = x := h

/- The divisor 0 (Lean's `x % 0 = x`), at width 8 and at width 32. -/
theorem dz8 (x : BitVec 8) (h : x >>> (BitVec.ofNat 8 6 % BitVec.ofNat 8 0) = x) :
    x >>> BitVec.ofNat 8 6 = x := h
theorem dz32 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 6 % BitVec.ofNat 32 0) = x) :
    x >>> BitVec.ofNat 32 6 = x := h

/- A nested `%`: (70 % 32) % 4 = 2. -/
theorem nest32 (x : BitVec 32)
    (h : x >>> ((BitVec.ofNat 32 70 % BitVec.ofNat 32 32) % BitVec.ofNat 32 4) = x) :
    x >>> BitVec.ofNat 32 2 = x := h

/- A divisor whose head reduction stops at an axiom: no Fin value. -/
axiom ax : Nat
theorem ax_div (h : g 32 (BitVec.ofNat 32 6 % BitVec.ofNat 32 ax)) : g 32 (BitVec.ofNat 32 6) := h

/- The pair at a relevant position (the instance of `ite`, in a theorem's value), alone and beside the same
   pair in a proof argument. -/
theorem rel32 (x : BitVec 32) : True :=
  (fun (_ : Nat) => True.intro)
    (@ite Nat (x.toNat ≤ (BitVec.ofNat 32 6).toNat)
      (Nat.decLe x.toNat (BitVec.ofNat 32 6 % BitVec.ofNat 32 32).toNat) 1 2)
theorem relsp32 (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 6 % BitVec.ofNat 32 32) = x) :
    x >>> BitVec.ofNat 32 6 = x :=
  (fun (_ : Nat) => h)
    (@ite Nat (x.toNat ≤ (BitVec.ofNat 32 6).toNat)
      (Nat.decLe x.toNat (BitVec.ofNat 32 6 % BitVec.ofNat 32 32).toNat) 1 2)

/- Twelve pairs in twelve proof arguments of one entry (k = 1 to 12), each its own lemma: the entry's total
   binds before any argument's part. -/
theorem tot12 (x : BitVec 32)
    (h1 : x >>> (BitVec.ofNat 32 1 % BitVec.ofNat 32 32) = x)
    (h2 : x >>> (BitVec.ofNat 32 2 % BitVec.ofNat 32 32) = x)
    (h3 : x >>> (BitVec.ofNat 32 3 % BitVec.ofNat 32 32) = x)
    (h4 : x >>> (BitVec.ofNat 32 4 % BitVec.ofNat 32 32) = x)
    (h5 : x >>> (BitVec.ofNat 32 5 % BitVec.ofNat 32 32) = x)
    (h6 : x >>> (BitVec.ofNat 32 6 % BitVec.ofNat 32 32) = x)
    (h7 : x >>> (BitVec.ofNat 32 7 % BitVec.ofNat 32 32) = x)
    (h8 : x >>> (BitVec.ofNat 32 8 % BitVec.ofNat 32 32) = x)
    (h9 : x >>> (BitVec.ofNat 32 9 % BitVec.ofNat 32 32) = x)
    (h10 : x >>> (BitVec.ofNat 32 10 % BitVec.ofNat 32 32) = x)
    (h11 : x >>> (BitVec.ofNat 32 11 % BitVec.ofNat 32 32) = x)
    (h12 : x >>> (BitVec.ofNat 32 12 % BitVec.ofNat 32 32) = x) :
    x >>> BitVec.ofNat 32 1 = x ∧ x >>> BitVec.ofNat 32 2 = x ∧ x >>> BitVec.ofNat 32 3 = x ∧
    x >>> BitVec.ofNat 32 4 = x ∧ x >>> BitVec.ofNat 32 5 = x ∧ x >>> BitVec.ofNat 32 6 = x ∧
    x >>> BitVec.ofNat 32 7 = x ∧ x >>> BitVec.ofNat 32 8 = x ∧ x >>> BitVec.ofNat 32 9 = x ∧
    x >>> BitVec.ofNat 32 10 = x ∧ x >>> BitVec.ofNat 32 11 = x ∧ x >>> BitVec.ofNat 32 12 = x :=
  ⟨h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12⟩

/- For tests/bvfin_planted.v (bvfin_planted.ndjson names `pmod` `Nat.mod`, with the value `fun _ _ => 0`): a
   divisor that the Fin case reads through `pmod` (33 % 32 = 1, so the value is 6 % 1 = 0) and the kernel
   computes as 0 (so 6 % 0 = 6): the Fin lemma is refused; and the pair of `sh_w32_k6` beside `pmod 7 3`
   against 1, which the pass leaves to the kernel: the cast is refused. -/
def pmod (x y : Nat) : Nat := x % y
theorem plant_div (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 6 % BitVec.ofNat 32 (pmod 33 32)) = x) :
    x >>> BitVec.ofNat 32 0 = x := h
theorem plant_cong (x : BitVec 32) (h : x >>> (BitVec.ofNat 32 6 % BitVec.ofNat 32 32) = x ∧ pmod 7 3 = 1) :
    x >>> BitVec.ofNat 32 6 = x ∧ 1 = 1 := h
def after : Nat := 3

/- The divisor 0 at widths 12 to 24 (dz8 and dz32 above): the Fin case reads no value (a divisor is positive), so
   literal arithmetic proves the pair at `BitVec w`, whose lemma's check by the kernel grows with `2 ^ w` and, at a
   low stack, overflows it (tests/bvfin_overflow.v). -/
theorem ovf_dz_w12 (x : BitVec 12) (h : x >>> (BitVec.ofNat 12 6 % BitVec.ofNat 12 0) = x) :
    x >>> BitVec.ofNat 12 6 = x := h
theorem ovf_dz_w14 (x : BitVec 14) (h : x >>> (BitVec.ofNat 14 6 % BitVec.ofNat 14 0) = x) :
    x >>> BitVec.ofNat 14 6 = x := h
theorem ovf_dz_w16 (x : BitVec 16) (h : x >>> (BitVec.ofNat 16 6 % BitVec.ofNat 16 0) = x) :
    x >>> BitVec.ofNat 16 6 = x := h
theorem ovf_dz_w18 (x : BitVec 18) (h : x >>> (BitVec.ofNat 18 6 % BitVec.ofNat 18 0) = x) :
    x >>> BitVec.ofNat 18 6 = x := h
theorem ovf_dz_w20 (x : BitVec 20) (h : x >>> (BitVec.ofNat 20 6 % BitVec.ofNat 20 0) = x) :
    x >>> BitVec.ofNat 20 6 = x := h
theorem ovf_dz_w24 (x : BitVec 24) (h : x >>> (BitVec.ofNat 24 6 % BitVec.ofNat 24 0) = x) :
    x >>> BitVec.ofNat 24 6 = x := h

/- tests/fin_transport_shape.v's mod_novalue, whose divisor `sub1 1000` the Fin case now reads (999, below 65536),
   with a divisor it reads no value of: `sub1 70001` is 70000, from 65536 on. -/
def sub1 (x : Nat) : Nat := x - 1
theorem mod_novalue_big (v : UInt32) (h : v ≤ UInt32.ofNatLT 127 (by decide)) :
    v ≤ id (UInt32.ofNatLT (127 % sub1 70001) (by decide)) := h
def after2 : Nat := 4

/- The bare pair, as the probe measured it (the kernel converts it in 0.014 s at width 12 and in 90 s at width 16):
   `Eq.refl X : X = X` where `X = Y` is expected, at widths 12, 15, 16 and 17. In the rows above, under
   `x >>> _ = x`, the kernel's conversion of Lean's term outlasts the limit from width 8. -/
theorem bare_w12 : True :=
  (fun (_ : BitVec.ofNat 12 6 % BitVec.ofNat 12 32 = BitVec.ofNat 12 6) => True.intro) rfl
theorem bare_w15 : True :=
  (fun (_ : BitVec.ofNat 15 6 % BitVec.ofNat 15 32 = BitVec.ofNat 15 6) => True.intro) rfl
theorem bare_w16 : True :=
  (fun (_ : BitVec.ofNat 16 6 % BitVec.ofNat 16 32 = BitVec.ofNat 16 6) => True.intro) rfl
theorem bare_w17 : True :=
  (fun (_ : BitVec.ofNat 17 6 % BitVec.ofNat 17 32 = BitVec.ofNat 17 6) => True.intro) rfl
def after3 : Nat := 5

end RLI434BV
