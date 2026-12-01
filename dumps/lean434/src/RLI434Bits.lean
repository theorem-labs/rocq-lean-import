import Init
import RLI434BitsOr

/- BET-1525: fixtures of literal arithmetic's held `Nat.shiftLeft` and `Nat.lor`, of the Fin value path and of the
   structural bound rule of the Fin case (tests/litarith_bits.v and the tests beside it). Each row passes a proof of
   `Q 65536 a` where `Q 65536 d` is expected; `Q` is an axiom, so the argument passes the gate (the literal 65536) and
   the pair `a` against `d` is looked at. The rows come in three sections, in this order: the ones the importer decides
   within 5 s, the ones that take longer (the kernel computes 16-bit values on the unary `Nat`, or the entry takes
   2 to 18 s with no cast), and the last, the pair cap's own entry. -/
namespace RLI434BT

axiom Q {α : Type} : Nat → α → Prop
axiom axN : Nat

structure W (n : Nat) where
  v : Nat

structure H (w : Nat) where
  v : Fin (2 ^ w * 2 ^ w)

structure V (n : Nat) where
  v : Fin 4294967296

structure T (n : Nat) where
  val : Fin (2 ^ n)

structure T6 where
  val : Fin 64

theorem shl_a65534 (h : Q 65536 (32767 <<< 1)) : Q 65536 65534 := h
theorem shl_a65536 (h : Q 65536 (32768 <<< 1)) : Q 65536 65536 := h
theorem shl_a65538 (h : Q 65536 (32769 <<< 1)) : Q 65536 65538 := h
theorem shl_p15 (h : Q 65536 (1 <<< 15)) : Q 65536 32768 := h
theorem shl_p16 (h : Q 65536 (1 <<< 16)) : Q 65536 65536 := h
theorem shl_p17 (h : Q 65536 (1 <<< 17)) : Q 65536 131072 := h
theorem shl_o65535 (h : Q 65536 (65535 <<< 0)) : Q 65536 65535 := h
theorem shl_o65536 (h : Q 65536 (65536 <<< 0)) : Q 65536 65536 := h
theorem shl_o65537 (h : Q 65536 (65537 <<< 0)) : Q 65536 65537 := h
theorem shl_v65535 (h : Q 65536 (65535 <<< 1)) : Q 65536 131070 := h
theorem shl_small (h : Q 65536 (3 <<< 4)) : Q 65536 48 := h
theorem shl_fun_65536 (h : Q 65536 (Nat.shiftLeft 32768 1)) : Q 65536 65536 := h
theorem shl_cls_65536 (h : Q 65536 (32768 <<< 1)) : Q 65536 65536 := h
theorem shl_t32_m1 (h : Q 65536 (4294967295 <<< 0)) : Q 65536 4294967295 := h
theorem shl_t32_p0 (h : Q 65536 (4294967296 <<< 0)) : Q 65536 4294967296 := h
theorem shl_t32_p1 (h : Q 65536 (4294967297 <<< 0)) : Q 65536 4294967297 := h
theorem shl_t32_one32 (h : Q 65536 (1 <<< 32)) : Q 65536 4294967296 := h
theorem shl_t32_half (h : Q 65536 (2147483648 <<< 1)) : Q 65536 4294967296 := h
theorem shl_t32_hi16 (h : Q 65536 (65535 <<< 16)) : Q 65536 4294901760 := h
theorem shl_t32_hi16b (h : Q 65536 (65533 <<< 16)) : Q 65536 4294770688 := h
theorem shl_t32_one31 (h : Q 65536 (1 <<< 31)) : Q 65536 2147483648 := h
theorem shl_t32_one33 (h : Q 65536 (1 <<< 33)) : Q 65536 8589934592 := h
theorem shl_t32_x32 (h : Q 65536 (65537 <<< 16)) : Q 65536 4295032832 := h
theorem shl_z_0_0 (h : Q 65536 (0 <<< 0)) : Q 65536 0 := h
theorem shl_z_0_65535 (h : Q 65536 (0 <<< 65535)) : Q 65536 0 := h
theorem shl_z_0_65536 (h : Q 65536 (0 <<< 65536)) : Q 65536 0 := h
theorem shl_z_0_2e32 (h : Q 65536 (0 <<< 4294967296)) : Q 65536 0 := h
theorem shl_z_5_0 (h : Q 65536 (5 <<< 0)) : Q 65536 5 := h
theorem shl_w_1_32 (h : Q 65536 (1 <<< 32)) : Q 65536 4294967296 := h
theorem shl_w_1_33 (h : Q 65536 (1 <<< 33)) : Q 65536 8589934592 := h
theorem shl_w_1_64 (h : Q 65536 (1 <<< 64)) : Q 65536 18446744073709551616 := h
theorem shl_w_1_255 (h : Q 65536 (1 <<< 255)) : Q 65536 57896044618658097711785492504343953926634992332820282019728792003956564819968 := h
theorem shl_w_1_1023 (h : Q 65536 (1 <<< 1023)) : Q 65536 89884656743115795386465259539451236680898848947115328636715040578866337902750481566354238661203768010560056939935696678829394884407208311246423715319737062188883946712432742638151109800623047059726541476042502884419075341171231440736956555270413618581675255342293149119973622969239858152417678164812112068608 := h
theorem shl_w_3_64 (h : Q 65536 (3 <<< 64)) : Q 65536 55340232221128654848 := h
theorem shl_r_1_1024 (h : Q 65536 (1 <<< 1024)) : Q 65536 179769313486231590772930519078902473361797697894230657273430081157732675805500963132708477322407536021120113879871393357658789768814416622492847430639474124377767893424865485276302219601246094119453082952085005768838150682342462881473913110540827237163350510684586298239947245938479716304835356329624224137216 := h
theorem shl_r_3_1023 (h : Q 65536 (3 <<< 1023)) : Q 65536 269653970229347386159395778618353710042696546841345985910145121736599013708251444699062715983611304031680170819807090036488184653221624933739271145959211186566651840137298227914453329401869141179179624428127508653257226023513694322210869665811240855745025766026879447359920868907719574457253034494436336205824 := h
theorem or_b_65535_0 (h : Q 65536 (65535 ||| 0)) : Q 65536 65535 := h
theorem or_b_65536_0 (h : Q 65536 (65536 ||| 0)) : Q 65536 65536 := h
theorem or_b_0_65536 (h : Q 65536 (0 ||| 65536)) : Q 65536 65536 := h
theorem or_b_65536_1 (h : Q 65536 (65536 ||| 1)) : Q 65536 65537 := h
theorem or_b_65536_65535 (h : Q 65536 (65536 ||| 65535)) : Q 65536 131071 := h
theorem or_b_131072_65535 (h : Q 65536 (131072 ||| 65535)) : Q 65536 196607 := h
theorem or_b_131072_65536 (h : Q 65536 (131072 ||| 65536)) : Q 65536 196608 := h
theorem or_t32_m1_0 (h : Q 65536 (4294967295 ||| 0)) : Q 65536 4294967295 := h
theorem or_t32_p0_0 (h : Q 65536 (4294967296 ||| 0)) : Q 65536 4294967296 := h
theorem or_t32_p1_0 (h : Q 65536 (4294967297 ||| 0)) : Q 65536 4294967297 := h
theorem or_t32_p0_m1 (h : Q 65536 (4294967296 ||| 4294967295)) : Q 65536 8589934591 := h
theorem or_t32_p0_1 (h : Q 65536 (4294967296 ||| 1)) : Q 65536 4294967297 := h
theorem or_t32_p0_p0 (h : Q 65536 (4294967296 ||| 4294967296)) : Q 65536 4294967296 := h
theorem or_t32_p0_p1 (h : Q 65536 (4294967296 ||| 4294967297)) : Q 65536 4294967297 := h
theorem or_t32_m1_m1 (h : Q 65536 (4294967295 ||| 4294967295)) : Q 65536 4294967295 := h
theorem or_t32_hi_lo (h : Q 65536 (4294901760 ||| 65535)) : Q 65536 4294967295 := h
theorem or_t32_hi_lo2 (h : Q 65536 (4294901760 ||| 65536)) : Q 65536 4294901760 := h
theorem or_z_0_0 (h : Q 65536 (0 ||| 0)) : Q 65536 0 := h
theorem or_z_0_65535 (h : Q 65536 (0 ||| 65535)) : Q 65536 65535 := h
theorem or_z_0_2e32 (h : Q 65536 (0 ||| 4294967296)) : Q 65536 4294967296 := h
theorem or_z_2e32_0 (h : Q 65536 (4294967296 ||| 0)) : Q 65536 4294967296 := h
theorem or_z_0_2e64 (h : Q 65536 (0 ||| 18446744073709551616)) : Q 65536 18446744073709551616 := h
theorem or_w_1s64_255 (h : Q 65536 ((1 <<< 64) ||| 255)) : Q 65536 18446744073709551871 := h
theorem or_w_1s64_1s64 (h : Q 65536 ((1 <<< 64) ||| (1 <<< 64))) : Q 65536 18446744073709551616 := h
theorem or_w_0s64_1s64 (h : Q 65536 ((0 <<< 64) ||| (1 <<< 64))) : Q 65536 18446744073709551616 := h
theorem or_w_1s32_m1 (h : Q 65536 ((1 <<< 32) ||| 4294967295)) : Q 65536 8589934591 := h
theorem or_form_fun (h : Q 65536 (Nat.lor 65536 5)) : Q 65536 65541 := h
theorem or_form_cls (h : Q 65536 (65536 ||| 5)) : Q 65536 65541 := h
theorem or_r_big (h : Q 65536 ((1 <<< 1023) ||| (1 <<< 1023))) : Q 65536 89884656743115795386465259539451236680898848947115328636715040578866337902750481566354238661203768010560056939935696678829394884407208311246423715319737062188883946712432742638151109800623047059726541476042502884419075341171231440736956555270413618581675255342293149119973622969239858152417678164812112068608 := h
theorem or_n_hi_lo (h : Q 65536 ((65535 <<< 16) ||| 45463)) : Q 65536 4294947223 := h
theorem or_n_hi_lo2 (h : Q 65536 ((65533 <<< 16) ||| 20887)) : Q 65536 4294791575 := h
theorem or_n_small (h : Q 65536 ((((1 <<< 8) ||| 2) <<< 16) ||| (((3 <<< 8) ||| 4)))) : Q 65536 16909060 := h
theorem or_in_add (h : Q 65536 ((65536 ||| 5) + 1)) : Q 65536 65542 := h
theorem shl_in_ble (h : Q 65536 (Nat.ble (1 <<< 40) 1099511627776)) : Q 65536 true := h
theorem bv_asm2_s (h : Q 65536 (BitVec.append (1#8) (2#8))) : Q 65536 (258#16) := h
theorem bv_asm4_s (h : Q 65536 (BitVec.append (BitVec.append (1#8) (2#8)) (BitVec.append (3#8) (4#8)))) : Q 65536 (16909060#32) := h
theorem bv_asm4_s_tonat (h : Q 65536 (BitVec.toNat (BitVec.append (BitVec.append (1#8) (2#8)) (BitVec.append (3#8) (4#8))))) : Q 65536 16909060 := h
theorem bv_app_s_16_16 (h : Q 65536 (BitVec.append (258#16) (772#16))) : Q 65536 (16909060#32) := h
theorem cmp_held_left (h : Q 65536 (Nat.beq (65536 - 1) 65535)) : Q 65536 true := h
theorem cmp_pow (h : Q 65536 (Nat.ble (2 ^ 32) 4294967296)) : Q 65536 true := h
def mk_open_shl (n : Nat) : Nat := n <<< 16
theorem open_shl (n : Nat) (h : Q 65536 (mk_open_shl n)) : Q 65536 (n <<< 16) := h
def mk_open_or (n : Nat) : Nat := (n <<< 16) ||| 65535
theorem open_or (n : Nat) (h : Q 65536 (mk_open_or n)) : Q 65536 ((n <<< 16) ||| 65535) := h
def mk_open_cmp (n : Nat) : Bool := Nat.beq n 65536
theorem open_cmp (n : Nat) (h : Q 65536 (mk_open_cmp n)) : Q 65536 (Nat.beq n 65536) := h
def mk_open_half (n : Nat) : Nat := ((65535 <<< 16) ||| n)
theorem open_half (n : Nat) (h : Q 65536 (mk_open_half n)) : Q 65536 ((65535 <<< 16) ||| n) := h
axiom takeShl : Q 65536 131072 → Nat
noncomputable def data_shl (h : Q 65536 (65536 <<< 1)) : Nat := takeShl h
theorem prop_shl (h : Q 65536 (65536 <<< 1)) : Q 65536 131072 := h
axiom takeCmp : Q 65536 false → Nat
noncomputable def data_cmp (h : Q 65536 (Nat.beq 65536 3)) : Nat := takeCmp h
theorem prop_cmp (h : Q 65536 (Nat.beq 65536 3)) : Q 65536 false := h
def data_def_k : Bool := Nat.beq 65536 65536
def data_def_s : Nat := 65536 <<< 1
def data_def_o : Nat := 65536 ||| 5
axiom takeBv : Q 65536 (65538#32) → Nat
noncomputable def data_bv (h : Q 65536 (BitVec.append (1#16) (2#16))) : Nat := takeBv h
theorem prop_bv (h : Q 65536 (BitVec.append (1#16) (2#16))) : Q 65536 (65538#32) := h
noncomputable def mk_unval : Bool := Nat.beq axN 65536
noncomputable def mk_unval' : Bool := Nat.beq axN 65536
theorem cmp_unval (h : Q 65536 mk_unval) : Q 65536 mk_unval' := h
noncomputable def mk_unval_s : Nat := axN <<< 16
noncomputable def mk_unval_s' : Nat := axN <<< 16
theorem shl_unval (h : Q 65536 mk_unval_s) : Q 65536 mk_unval_s' := h
noncomputable def mk_unval_o : Nat := (axN <<< 16) ||| 5
noncomputable def mk_unval_o' : Nat := (axN <<< 16) ||| 5
theorem or_unval (h : Q 65536 mk_unval_o) : Q 65536 mk_unval_o' := h
def mk_cond_beq : Nat := cond (Nat.beq 65536 65536) 1 2
theorem cond_beq_big (h : Q 65536 mk_cond_beq) : Q 65536 1 := h
def mk_rep_cmp : Bool × Bool := (Nat.beq 65536 3, Nat.beq 65536 3)
theorem cmp_rep (h : Q 65536 mk_rep_cmp) : Q 65536 (false, false) := h
def mk_rep_shl : Nat × Nat := (65536 <<< 1, 65536 <<< 1)
theorem shl_rep (h : Q 65536 mk_rep_shl) : Q 65536 (131072, 131072) := h
def mk_rep_or : Nat × Nat := (65536 ||| 5, 65536 ||| 5)
theorem or_rep (h : Q 65536 mk_rep_or) : Q 65536 (65541, 65541) := h
def mk_gcd_65534 : Nat := Nat.gcd 65534 2
theorem gcd_65534 (h : Q 65536 mk_gcd_65534) : Q 65536 2 := h
def mk_gcd_65535 : Nat := Nat.gcd 65535 2
theorem gcd_65535 (h : Q 65536 mk_gcd_65535) : Q 65536 1 := h
def mk_gcd_65536 : Nat := Nat.gcd 65536 2
theorem gcd_65536 (h : Q 65536 mk_gcd_65536) : Q 65536 2 := h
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
def wa_1024 : W (1020 + 4) := ⟨65536 <<< 1⟩
def wd_1024 : W 1024 := ⟨131072⟩
theorem w_1024 (h : Q 65536 wa_1024) : Q 65536 wd_1024 := h
def wa_1025 : W (1021 + 4) := ⟨65536 <<< 1⟩
def wd_1025 : W 1025 := ⟨131072⟩
theorem w_1025 (h : Q 65536 wa_1025) : Q 65536 wd_1025 := h
def wa_4 : W (0 + 4) := ⟨65536 <<< 1⟩
def wd_4 : W 4 := ⟨131072⟩
theorem w_4 (h : Q 65536 wa_4) : Q 65536 wd_4 := h
def fv_a_65536_a : BitVec 32 := BitVec.ofNat 32 (65535 + 1)
def fv_a_65536_d : BitVec 32 := BitVec.ofNat 32 65536
theorem fv_a_65536 (h : Q 65536 fv_a_65536_a) : Q 65536 fv_a_65536_d := h
def fv_d_65536_a : BitVec 32 := BitVec.ofNat 32 65536
def fv_d_65536_d : BitVec 32 := BitVec.ofNat 32 (65535 + 1)
theorem fv_d_65536 (h : Q 65536 fv_d_65536_a) : Q 65536 fv_d_65536_d := h
def fv_b_65536_a : BitVec 32 := BitVec.ofNat 32 (65535 + 1)
def fv_b_65536_d : BitVec 32 := BitVec.ofNat 32 (1 + 65535)
theorem fv_b_65536 (h : Q 65536 fv_b_65536_a) : Q 65536 fv_b_65536_d := h
def fv_a_65537_a : BitVec 32 := BitVec.ofNat 32 (65536 + 1)
def fv_a_65537_d : BitVec 32 := BitVec.ofNat 32 65537
theorem fv_a_65537 (h : Q 65536 fv_a_65537_a) : Q 65536 fv_a_65537_d := h
def fv_d_65537_a : BitVec 32 := BitVec.ofNat 32 65537
def fv_d_65537_d : BitVec 32 := BitVec.ofNat 32 (65536 + 1)
theorem fv_d_65537 (h : Q 65536 fv_d_65537_a) : Q 65536 fv_d_65537_d := h
def fv_b_65537_a : BitVec 32 := BitVec.ofNat 32 (65536 + 1)
def fv_b_65537_d : BitVec 32 := BitVec.ofNat 32 (1 + 65536)
theorem fv_b_65537 (h : Q 65536 fv_b_65537_a) : Q 65536 fv_b_65537_d := h
def fv_mix_a_a : BitVec 32 := BitVec.ofNat 32 ((65536 + 65535) - 65536)
def fv_mix_a_d : BitVec 32 := BitVec.ofNat 32 65535
theorem fv_mix_a (h : Q 65536 fv_mix_a_a) : Q 65536 fv_mix_a_d := h
def fv_mix_d_a : BitVec 32 := BitVec.ofNat 32 65535
def fv_mix_d_d : BitVec 32 := BitVec.ofNat 32 ((65536 + 65535) - 65536)
theorem fv_mix_d (h : Q 65536 fv_mix_d_a) : Q 65536 fv_mix_d_d := h
def fv_2e32m1_a : BitVec 32 := BitVec.ofNat 32 (4294967294 + 1)
def fv_2e32m1_d : BitVec 32 := BitVec.ofNat 32 4294967295
theorem fv_2e32m1 (h : Q 65536 fv_2e32m1_a) : Q 65536 fv_2e32m1_d := h
def fv_wrap_a : BitVec 32 := BitVec.ofNat 32 (4294967295 + 2)
def fv_wrap_d : BitVec 32 := BitVec.ofNat 32 1
theorem fv_wrap (h : Q 65536 fv_wrap_a) : Q 65536 fv_wrap_d := h
def fv_u32_a : UInt32 := UInt32.ofNat (65535 + 1)
def fv_u32_d : UInt32 := UInt32.ofNat 65536
theorem fv_u32 (h : Q 65536 fv_u32_a) : Q 65536 fv_u32_d := h
axiom fv_fin_xa : 65535 + 1 < 2 ^ 32
axiom fv_fin_xd : 65536 < 2 ^ 32
def fv_fin_a : Fin (2 ^ 32) := ⟨65535 + 1, fv_fin_xa⟩
def fv_fin_d : Fin (2 ^ 32) := ⟨65536, fv_fin_xd⟩
theorem fv_fin (h : Q 65536 fv_fin_a) : Q 65536 fv_fin_d := h
def fv_same_a : BitVec 32 := BitVec.ofNat 32 (65535 + 2)
def fv_same_d : BitVec 32 := BitVec.ofNat 32 (65535 + 2)
theorem fv_same (h : Q 65536 fv_same_a) : Q 65536 fv_same_d := h
def fv_diff_a : BitVec 32 := BitVec.ofNat 32 (65536 + 1)
def fv_diff_d : BitVec 32 := BitVec.ofNat 32 65537
def fv_diff_w : BitVec 32 := BitVec.ofNat 32 65538
theorem fv_diff (h : Q 65536 fv_diff_a) : Q 65536 fv_diff_d := h
def fb_form_a : BitVec (16 + 16) := BitVec.ofNat (16 + 16) (65535 + 1)
def fb_form_d : BitVec 32 := BitVec.ofNat 32 65536
theorem fb_form (h : Q 65536 fb_form_a) : Q 65536 fb_form_d := h
def fb_small_a : BitVec (8 + 8) := BitVec.ofNat (8 + 8) (254 + 1)
def fb_small_d : BitVec 16 := BitVec.ofNat 16 255
theorem fb_small (h : Q 65536 fb_small_a) : Q 65536 fb_small_d := h
axiom fb_deep_xa : 65535 + 1 < 2 ^ (16 + 16) * 2 ^ (16 + 16)
axiom fb_deep_xd : 65536 < 2 ^ 32 * 2 ^ 32
def fb_deep_a : H (16 + 16) := ⟨⟨65535 + 1, fb_deep_xa⟩⟩
def fb_deep_d : H 32 := ⟨⟨65536, fb_deep_xd⟩⟩
theorem fb_deep (h : Q 65536 fb_deep_a) : Q 65536 fb_deep_d := h
axiom fb_raw_xa : 65535 + 1 < 2 ^ (16 + 16)
axiom fb_raw_xd : 65536 < 2 ^ 32
def fb_raw_a : Fin (2 ^ (16 + 16)) := ⟨65535 + 1, fb_raw_xa⟩
def fb_raw_d : Fin (2 ^ 32) := ⟨65536, fb_raw_xd⟩
theorem fb_raw_form (h : Q 65536 fb_raw_a) : Q 65536 fb_raw_d := h
axiom fb_rawd_xa : 65535 + 1 < 2 ^ (16 + 16) * 2 ^ (16 + 16)
axiom fb_rawd_xd : 65536 < 2 ^ 32 * 2 ^ 32
def fb_rawd_a : Fin (2 ^ (16 + 16) * 2 ^ (16 + 16)) := ⟨65535 + 1, fb_rawd_xa⟩
def fb_rawd_d : Fin (2 ^ 32 * 2 ^ 32) := ⟨65536, fb_rawd_xd⟩
theorem fb_raw_deep (h : Q 65536 fb_rawd_a) : Q 65536 fb_rawd_d := h
def fwk_64 : Nat := 64
def fwa_64 : Nat := 64
def fwb_64 : Nat := 64
axiom fwxa_64 : 65535 + 1 < 2 ^ fwa_64
axiom fwxd_64 : 65536 < 2 ^ fwb_64
def fw_a_64 : T fwk_64 := ⟨@Fin.mk (2 ^ fwa_64) (65535 + 1) fwxa_64⟩
def fw_d_64 : T fwk_64 := ⟨@Fin.mk (2 ^ fwb_64) 65536 fwxd_64⟩
theorem fw_64 (h : Q 65536 fw_a_64) : Q 65536 fw_d_64 := h
def fwk_1023 : Nat := 1023
def fwa_1023 : Nat := 1023
def fwb_1023 : Nat := 1023
axiom fwxa_1023 : 65535 + 1 < 2 ^ fwa_1023
axiom fwxd_1023 : 65536 < 2 ^ fwb_1023
def fw_a_1023 : T fwk_1023 := ⟨@Fin.mk (2 ^ fwa_1023) (65535 + 1) fwxa_1023⟩
def fw_d_1023 : T fwk_1023 := ⟨@Fin.mk (2 ^ fwb_1023) 65536 fwxd_1023⟩
theorem fw_1023 (h : Q 65536 fw_a_1023) : Q 65536 fw_d_1023 := h
def fwk_1024 : Nat := 1024
def fwa_1024 : Nat := 1024
def fwb_1024 : Nat := 1024
axiom fwxa_1024 : 65535 + 1 < 2 ^ fwa_1024
axiom fwxd_1024 : 65536 < 2 ^ fwb_1024
def fw_a_1024 : T fwk_1024 := ⟨@Fin.mk (2 ^ fwa_1024) (65535 + 1) fwxa_1024⟩
def fw_d_1024 : T fwk_1024 := ⟨@Fin.mk (2 ^ fwb_1024) 65536 fwxd_1024⟩
theorem fw_1024 (h : Q 65536 fw_a_1024) : Q 65536 fw_d_1024 := h
def fwk_1025 : Nat := 1025
def fwa_1025 : Nat := 1025
def fwb_1025 : Nat := 1025
axiom fwxa_1025 : 65535 + 1 < 2 ^ fwa_1025
axiom fwxd_1025 : 65536 < 2 ^ fwb_1025
def fw_a_1025 : T fwk_1025 := ⟨@Fin.mk (2 ^ fwa_1025) (65535 + 1) fwxa_1025⟩
def fw_d_1025 : T fwk_1025 := ⟨@Fin.mk (2 ^ fwb_1025) 65536 fwxd_1025⟩
theorem fw_1025 (h : Q 65536 fw_a_1025) : Q 65536 fw_d_1025 := h
axiom takeSa : Q 65536 131077 -> Nat
noncomputable def data_shl_add (h : Q 65536 ((65536 <<< 1) + 5)) : Nat := takeSa h
theorem prop_shl_add (h : Q 65536 ((65536 <<< 1) + 5)) : Q 65536 131077 := h
axiom fb2l_xa : 4094 + 1 < 4096
axiom fb2l_xd : 4095 < 2 ^ 12
def fb2l_a : BitVec 12 := BitVec.ofFin (⟨4094 + 1, fb2l_xa⟩ : Fin 4096)
def fb2l_d : BitVec 12 := BitVec.ofFin (⟨4095, fb2l_xd⟩ : Fin (2 ^ 12))
theorem fb2_lit (h : Q 65536 fb2l_a) : Q 65536 fb2l_d := h
def slow_mark : Nat := 0
theorem or_b_65536_65536 (h : Q 65536 (65536 ||| 65536)) : Q 65536 65536 := h
theorem or_b_65537_1 (h : Q 65536 (65537 ||| 1)) : Q 65536 65537 := h
theorem or_b_65535_65535 (h : Q 65536 (65535 ||| 65535)) : Q 65536 65535 := h
theorem or_b_32768_32768 (h : Q 65536 (32768 ||| 32768)) : Q 65536 32768 := h
theorem or_n_bytes (h : Q 65536 ((((255 <<< 8) ||| 255) <<< 16) ||| (((177 <<< 8) ||| 151)))) : Q 65536 4294947223 := h
theorem or_n_bytes2 (h : Q 65536 ((((255 <<< 8) ||| 253) <<< 16) ||| (((81 <<< 8) ||| 151)))) : Q 65536 4294791575 := h
theorem or_in_beq (h : Q 65536 (Nat.beq (65536 ||| 5) 65541)) : Q 65536 true := h
theorem bv_asm2_ff (h : Q 65536 (BitVec.append (255#8) (255#8))) : Q 65536 (65535#16) := h
theorem bv_asm2_lo (h : Q 65536 (BitVec.append (177#8) (151#8))) : Q 65536 (45463#16) := h
theorem bv_asm4_a (h : Q 65536 (BitVec.append (BitVec.append (255#8) (255#8)) (BitVec.append (177#8) (151#8)))) : Q 65536 (4294947223#32) := h
theorem bv_asm4_b (h : Q 65536 (BitVec.append (BitVec.append (255#8) (253#8)) (BitVec.append (81#8) (151#8)))) : Q 65536 (4294791575#32) := h
theorem bv_asm4_tonat (h : Q 65536 (BitVec.toNat (BitVec.append (BitVec.append (255#8) (255#8)) (BitVec.append (177#8) (151#8))))) : Q 65536 4294947223 := h
theorem bv_app_16_16 (h : Q 65536 (BitVec.append (65535#16) (45463#16))) : Q 65536 (4294947223#32) := h
theorem bv_app_32_32 (h : Q 65536 (BitVec.append (4294967295#32) (4294967295#32))) : Q 65536 (18446744073709551615#64) := h
theorem bv_app_32_0 (h : Q 65536 (BitVec.append (4294967295#32) (0#32))) : Q 65536 (18446744069414584320#64) := h
theorem bv_app_0_32 (h : Q 65536 (BitVec.append (0#32) (4294967295#32))) : Q 65536 (4294967295#64) := h
theorem bv_app_1_32 (h : Q 65536 (BitVec.append (1#32) (0#32))) : Q 65536 (4294967296#64) := h
theorem bv_app_p1 (h : Q 65536 (BitVec.append (1#32) (1#32))) : Q 65536 (4294967297#64) := h
theorem cmp_bits_op (h : Q 65536 (Nat.beq (1 <<< 20) 1048576)) : Q 65536 true := h
axiom takeOr : Q 65536 65541 → Nat
noncomputable def data_or (h : Q 65536 (65536 ||| 5)) : Nat := takeOr h
theorem prop_or (h : Q 65536 (65536 ||| 5)) : Q 65536 65541 := h
def mk_cond_or : Nat := cond (Nat.beq (65536 ||| 5) 65541) 1 2
theorem cond_or_big (h : Q 65536 mk_cond_or) : Q 65536 1 := h
def fv_a_65535_a : BitVec 32 := BitVec.ofNat 32 (65534 + 1)
def fv_a_65535_d : BitVec 32 := BitVec.ofNat 32 65535
theorem fv_a_65535 (h : Q 65536 fv_a_65535_a) : Q 65536 fv_a_65535_d := h
def fv_d_65535_a : BitVec 32 := BitVec.ofNat 32 65535
def fv_d_65535_d : BitVec 32 := BitVec.ofNat 32 (65534 + 1)
theorem fv_d_65535 (h : Q 65536 fv_d_65535_a) : Q 65536 fv_d_65535_d := h
def fv_b_65535_a : BitVec 32 := BitVec.ofNat 32 (65534 + 1)
def fv_b_65535_d : BitVec 32 := BitVec.ofNat 32 (1 + 65534)
theorem fv_b_65535 (h : Q 65536 fv_b_65535_a) : Q 65536 fv_b_65535_d := h
axiom fb_par_xa : 65535 + 1 < 4294967296
axiom fb_par_xd : 65536 < 4294967296
def fb_par_a : V (2 ^ (16 + 16)) := ⟨⟨65535 + 1, fb_par_xa⟩⟩
def fb_par_d : V (2 ^ 32) := ⟨⟨65536, fb_par_xd⟩⟩
theorem fb_param (h : Q 65536 fb_par_a) : Q 65536 fb_par_d := h
axiom fwp_xa : 62 + 1 < 2 ^ 6
axiom fwp_xd : 63 < 64
def fwp_a : T6 := ⟨@Fin.mk (2 ^ 6) (62 + 1) fwp_xa⟩
def fwp_d : T6 := ⟨@Fin.mk 64 63 fwp_xd⟩
theorem fw_pow6 (h : Q 65536 fwp_a) : Q 65536 fwp_d := h
axiom takeOa : Q 65536 65542 -> Nat
noncomputable def data_or_add (h : Q 65536 ((65536 ||| 5) + 1)) : Nat := takeOa h
theorem prop_or_add (h : Q 65536 ((65536 ||| 5) + 1)) : Q 65536 65542 := h
axiom takeOm : Q 65536 131082 -> Nat
noncomputable def data_or_mul (h : Q 65536 ((65536 ||| 5) * 2)) : Nat := takeOm h
theorem prop_or_mul (h : Q 65536 ((65536 ||| 5) * 2)) : Q 65536 131082 := h
def cap_mark : Nat := 0
def cap_x : BitVec 41 := BitVec.ofNat 41 (65535 + 3)
def cap_y : BitVec 41 := BitVec.ofNat 41 65538
theorem cap_n (h : Q 65536 cap_x) : Q 65536 cap_y := h

end RLI434BT
