(* Transport of SProp arguments across closed Nat terms of equal value (see the .mli and README, "Transport
   of proof arguments across Nat literals"). The values this module computes with OCaml's Z are not trusted:
   they only find the places to transport. Each place gets a lemma [x = y], and the kernel checks it; a wrong
   value gives a lemma the kernel refuses, which leaves its whole argument to Lean's term. For two Nat terms
   the proof goes through Rocq's binary [N] (the lemmas after [toN] in src/Lean.v); for the two values of a
   [Fin] (the Fin case, [fin_hole]) it goes through the unary literal of their value ([fin_eq_proof]), with
   which the kernel converts each of them on the unary [Nat], so the value and every operand but a divisor are
   below [fin_ceiling]; for two closed terms of a data type with different heads (literal arithmetic,
   [ec_hole]) it is the evaluation of both sides in rounds, each Nat operation of [hold_min] or more held and
   given its value by a lemma of its own ([ec_eq_proof]), the lemma [a = d] stated at their type.

   The pass is optional work: every step of it is charged to a budget before the step or allocation it pays
   for (the charged term layer, LeanChargedTerm), but for one: the export's constants of a Lean name, which the
   importer lists ([consts]), are charged by the length of the list once it is returned, since that length is
   not known before; for each entry [setup] runs once for the SProp pass, and once each for the detector and the
   relevant pass when they run, and asks for 47 fixed names, 59 when literal arithmetic's lemmas are registered
   ([l_refs]; 66 once the export declares Lean's [Nat.gcd], [setup_l]), but always 47 for the detector, which runs
   without literal arithmetic. The pass asks Rocq for no
   unbounded reduction or retyping. It reads types and exposes products and sorts by its own charged head
   reduction (unfolding of a transparent constant, beta, zeta, cast, projection of a constructor:
   LeanChargedTerm's [whd]); a type it cannot read that way is no type, and the argument gets no cast. When it
   stops, Lean's own value goes to the kernel, which checks it as without the pass.

   In the value of an entry whose type is a proposition, a relevant argument whose declared domain is an
   inductive type (or one applied) and whose type differs from that domain only at Fin places of closed values
   is cast too, by [rel_transport] (src/Lean.v), along the Fin case's lemma ([transport_rel_in]). That work never
   touches the SProp pass's budget, memos, lemma cache or log: while the SProp pass walks the value, a detector
   with a ledger of its own looks for one argument that passes the relevant path's gate ([rel_gate], [detect_rel]);
   only after it found one, and only when the SProp pass neither stopped nor failed, a second pass walks Lean's
   value again on a third ledger with both kinds of casts ([relevant_pass]). A place the detector finds is no
   promise of a cast: the second pass may get no lemma for it, stop or fail. Its value counts only when it casts a
   relevant argument and keeps each cast place of the SProp pass; its lemmas go to a cache of their own
   ([rel_lemma_cache]). *)

open Names

module C = LeanChargedTerm

type context = {
  consts : string list -> Constant.t list;
  declare : Id.t -> Constr.types -> Constr.t -> GlobRef.t;
  log : Pp.t -> unit;
}

type sprop_value = { sprop_value : Constr.t; sprop_count : int; sprop_lemmas : Id.t list }

type transported = {
  value : Constr.t;
  count : int;
  lemmas : Id.t list;
  relevant : int;
  relevant_lemmas : Id.t list;
  saved : sprop_value option;
}

(* The smallest value worth a lemma: the kernel compares smaller ones unit by unit quickly enough. *)
let transport_min = Z.of_int 4096

(* The Fin case covers Fin values below this one: its lemma goes through the unary literal of the value, with
   which the kernel converts each of the two values by computing it ([t % 2 ^ 32], [x &&& y]) on the unary [Nat],
   in time and stack that grow with each number it computes. *)
let fin_ceiling = Z.of_int 65536

(* The parameters and the bounds of two Fin chains that are not the same term are compared by value below this
   one, every operand, a divisor included, too ([param_value]): the kernel converts them on the unary [Nat] in
   the cast (tests/fin_transport_bitwise.v casts at the parameters 1023 and 1024, w_1023 and w_1024, and not at
   1025, w_1025). A number, not a count of bits. *)
let param_ceiling = Z.of_int 1025

(* The largest value, in bits, the finder computes: a certificate checks binary arithmetic on it. *)
let max_bits = 1024

(* A certificate of a literal below this value is [Logic.eq_refl]: the kernel computes [toN] of it. *)
let small_literal = Z.of_int 8192

(* An integer option of the name [key] that refuses 0 and the negative values ("<key> must be a positive number of
   <unit>, not N."), held in [r] ([None] when unset); the importer declares Lean Entry Timeout and Lean Entry Memory
   Limit by it too. *)
let declare_positive_int_option ~key ~unit r =
  Goptions.declare_int_option
    {
      optdepr = None;
      optstage = Interp;
      optkey = key;
      optread = (fun () -> !r);
      optwrite =
        (fun x ->
          (match x with
          | Some n when n <= 0 ->
            CErrors.user_err
              Pp.(
                str (String.concat " " key) ++ str " must be a positive number of " ++ str unit ++ str ", not " ++ int n
                ++ str ".")
          | None | Some _ -> ());
          r := x);
    }

(* The budget charges the work of one part of an entry: the entry's own scans and walks are one part, and each
   argument the pass looks at is another. A reused certificate costs its full number of steps again: the kernel
   checks the expanded proof tree. All the parts of one entry together get [total_factor] times the budget.
   [Set Lean Transport Step Budget N.] sets it, 0 and the negative values refused; unset, it is [default_budget]. The
   needs the default was measured against, and what a limit that is reached costs: README, "Lean Transport Step
   Budget". It is above [default_pair_cap] by more than an argument does beside its pair, so that a pair over the cap
   is declined and its part does not stop the pass ([C.tick] tests the part first). *)
let default_budget = 40_000_000

let total_factor = 10

let budget_option = ref None

let () = declare_positive_int_option ~key:[ "Lean"; "Transport"; "Step"; "Budget" ] ~unit:"steps" budget_option

let budget () = Option.default default_budget !budget_option

(* The steps of all the parts of one entry together. *)
let total_budget () =
  let n = budget () in
  if n > max_int / total_factor then max_int else total_factor * n

(* What the pass uses from src/Lean.v and Corelib. *)
type refs = {
  nt_nat : inductive;
  nt_double : Constant.t;
  nt_eq : inductive;
  nt_fin : inductive;  (** src/Lean.v's [Fin], the type Lean's [Fin] is predeclared to *)
  nt_n : Constr.t;
  nt_n0 : Constr.t;
  nt_npos : Constr.t;
  nt_pos : Constr.t;  (** Rocq's [positive] *)
  nt_xh : Constr.t;
  nt_xo : Constr.t;
  nt_xi : Constr.t;
  nt_refl : Constr.t;
  nt_succ_step : Constr.t;
  nt_double_step : Constr.t;
  nt_unfold_step : Constr.t;
  nt_op_step : Constr.t;
  nt_nat_eq : Constr.t;
  nt_transport : Constr.t;
  nt_rel : Constant.t option;
      (** [rel_transport@{u}], the cast at a relevant position; [None] when src/Lean.v does not register it as a
          constant, and then no relevant argument gets a cast *)
}

let lib_ref s = match Rocqlib.lib_ref_opt s with Some r -> r | None -> raise Not_found
let lib_term s = Constr.mkRef (lib_ref s, UVars.Instance.empty)

(* The registered constant [s] (a universe-polymorphic lemma, applied at an instance of its own). *)
let lib_const s = match lib_ref s with GlobRef.ConstRef k -> k | _ -> raise Not_found

(* [None] when one of them is not registered (a src/Lean.v without the transport lemmas). *)
let refs () =
  try
    match (lib_ref "lean.Nat", lib_ref "lean.Nat_double", lib_ref "lean.Eq", lib_ref "lean.Fin") with
    | GlobRef.IndRef nt_nat, GlobRef.ConstRef nt_double, GlobRef.IndRef nt_eq, GlobRef.IndRef nt_fin ->
      Some
        {
          nt_nat;
          nt_double;
          nt_eq;
          nt_fin;
          nt_n = lib_term "num.N.type";
          nt_n0 = lib_term "num.N.N0";
          nt_npos = lib_term "num.N.Npos";
          nt_pos = lib_term "num.pos.type";
          nt_xh = lib_term "num.pos.xH";
          nt_xo = lib_term "num.pos.xO";
          nt_xi = lib_term "num.pos.xI";
          nt_refl = lib_term "core.eq.refl";
          nt_succ_step = lib_term "lean.toN_succ_step";
          nt_double_step = lib_term "lean.toN_double_step";
          nt_unfold_step = lib_term "lean.toN_unfold_step";
          nt_op_step = lib_term "lean.toN_op_step";
          nt_nat_eq = lib_term "lean.Nat_eq_of_toN";
          nt_transport = lib_term "lean.sprop_transport";
          nt_rel =
            (match Rocqlib.lib_ref_opt "lean.rel_transport" with Some (GlobRef.ConstRef k) -> Some k | _ -> None);
        }
    | _ -> None
  with Not_found -> None

(* The instance of one universe [l]: src/Lean.v's [eq@{l}], and [sprop_transport_any@{l}] of literal arithmetic. *)
let inst1 l = UVars.Instance.of_array ([||], [| l |])

(* The universe instance of src/Lean.v's [eq] at Nat: that of the lemmas' statements and of their [eq_refl]. *)
let eq_inst = inst1 Univ.Level.set

(* What literal arithmetic ([ec_hole]) uses from src/Lean.v and Corelib, read apart from [refs ()]: [None] when
   one of them is not registered (a src/Lean.v without its lemmas), and then only literal arithmetic is off: the
   Nat and Fin cases run as without it. The [N] function and the [toN] lemma of its [Sub], [Shl] and [Lor] rows
   ([lean.N.sub], [lean.toN_sub], ...), the rows of [ev_op_specs], are checked here ([registered]). The [Gcd] row
   is not one of them: it has a certificate of its own, whose uses of src/Lean.v are checked where it uses them,
   and what its [n_fun] and [to_n_lemma] name is read by nothing. *)
type l_refs = {
  lr_transport_any : Constant.t;  (** [sprop_transport_any@{u}]: the cast at a type of any universe *)
  lr_nat_le : inductive;  (** src/Lean.v's [Nat_le], Lean's [Nat.le] predeclared *)
  lr_le_of_toN : Constr.t;
  lr_of_eq : Constr.t;
  lr_pred : Constr.t;  (** [toN_pred] *)
  lr_bool : Constr.t;  (** Corelib's [bool], of the [N.leb] checks *)
  lr_true : Constr.t;
  lr_of_add_eq : Constr.t;  (** [toN_of_add_eq], of a held [%] ([certify_mod]) *)
  lr_fun : Constr.t;  (** [toN_fun] *)
  lr_beq_toN : Constant.t;  (** [beq_toN@{u}], of a held [Nat.beq] ([compare_lemma]) *)
  lr_ble_toN : Constant.t;  (** [ble_toN@{u}], of a held [Nat.ble] *)
  lr_bool_of_toN : Constant.t;  (** [bool_of_toN@{u}] *)
  lr_eqb : Constr.t;  (** Rocq's [N.eqb] *)
  lr_leb : Constr.t;  (** Rocq's [N.leb] *)
}

(* [sprop_transport_any] at the universe [l]. *)
let transport_any lr l = Constr.mkConstU (lr.lr_transport_any, inst1 l)

let nat_type nt = Constr.mkIndU (nt.nt_nat, UVars.Instance.empty)
let nat_zero nt = Constr.mkConstructU ((nt.nt_nat, 1), UVars.Instance.empty)
let nat_succ nt t = Constr.mkApp (Constr.mkConstructU ((nt.nt_nat, 2), UVars.Instance.empty), [| t |])
let refl_nat nt t = Constr.mkApp (nt.nt_refl, [| nat_type nt; t |])
let refl_n nt w = Constr.mkApp (nt.nt_refl, [| nt.nt_n; w |])
let lam1 nt body = Constr.mkLambda (Context.nameR (Id.of_string "n"), nat_type nt, body)

(* [x = y] at Nat: src/Lean.v's [eq] at [eq_inst]. *)
let eq_nat nt x y = Constr.mkApp (Constr.mkIndU (nt.nt_eq, eq_inst), [| nat_type nt; x; y |])

let lam2 nt body =
  Constr.mkLambda
    ( Context.nameR (Id.of_string "a"),
      nat_type nt,
      Constr.mkLambda (Context.nameR (Id.of_string "b"), nat_type nt, body) )

(* The binary literal of [v] (Rocq's [N]), at most [max_bits] bits long. *)
let n_literal nt v =
  let rec pos v =
    if Z.equal v Z.one then nt.nt_xh
    else Constr.mkApp ((if Z.testbit v 0 then nt.nt_xi else nt.nt_xo), [| pos (Z.shift_right v 1) |])
  in
  if Z.equal v Z.zero then nt.nt_n0 else Constr.mkApp (nt.nt_npos, [| pos v |])

(* The nodes of [n_literal nt v]: one for [N0]; else two for [Npos]'s application, one for [xH] and two for each bit
   below the highest. *)
let n_literal_nodes v = if Z.equal v Z.zero then 1 else (2 * Z.numbits v) + 1

(* The tree size of [c] paid before a place of it is built, and returned: a certificate counts it in its proof's
   tree size ([certify]). A size above [max_int] stops the pass, as [C.pay] does. *)
let paid_tree ch depth c =
  match C.size ch depth c with
  | Some n ->
    C.tick ch n;
    n
  | None -> raise C.Out_of_budget

(* The nodes of the binary literal of [v] charged before a place of it is built, and returned. *)
let paid_lit ch v =
  let n = n_literal_nodes v in
  C.tick ch n;
  n

(* A place a builder pays before it builds it: a term, by its tree size ([paid_tree]), or the binary literal of a
   value, by its nodes ([paid_lit]). *)
type place = Tree of Constr.t | Lit of Z.t

(* The places [ps], each paid with a charge of its own, from the last to the first, and the sum of their sizes.
   The order is the one the step pins were measured in: a payment's walk ([C.size]) writes the size memo, whose
   slots a later walk reads. *)
let rec paid_places ch depth = function
  | [] -> 0
  | p :: ps ->
    let rest = paid_places ch depth ps in
    rest + (match p with Tree c -> paid_tree ch depth c | Lit v -> paid_lit ch v)

(* [n] fixed steps charged and returned: a builder that also counts them in a certificate's size counts this same
   number. *)
let paid_n ch n =
  C.tick ch n;
  n

(* The check of the charges ([Set Lean Transport Check Charges]): each checked proof builder's tree against the steps
   it charged. *)
module Check = LeanChargeCheck

(* Lean's [a / b] ([a / 0] is 0), [a % b] ([a % 0] is [a]) and [a - b] (truncated at 0). *)
let nat_div a b = if Z.equal b Z.zero then Z.zero else Z.div a b

let nat_mod a b = if Z.equal b Z.zero then a else Z.rem a b

let nat_sub a b = Z.max Z.zero (Z.sub a b)

(* The importer's literals (lean.ml's [nat_int]): below [max_nat_int] [Nat_succ] applied [v] times to [Nat_zero];
   from it on [large_literal], [Nat_succ] applied [r] times to the binary form of [v - r] built with [Nat_double],
   [r] in 1..[lit_segment] chosen so that [v - r] is congruent to [lit_segment / 2] modulo [lit_segment]. In each
   block [b + 1] through [b + lit_segment], large literals use the same binary form of [b]. If [j] and [j - 1] are
   large literals in the same block, the predecessor of the literal [j] is the literal [j - 1], term for term. At
   the lower boundary the predecessor of the literal [b + 1] is the binary form of [b], not the literal [b].

   This matters to the kernel's conversion. Matching a literal against [Nat_succ] yields its predecessor; when that
   is a closed term, two of them are compared structurally ([fast_test]). When it comes from reducing [Nat_double],
   it is a closure of [double]'s fixpoint, and two such closures are compared one [Nat_succ] at a time, each a
   non-tail call: the depth is the value. When conversion strips [k] successors off the literal [j] and meets the
   literal [j - k] in the same block ([k < r]), the two terms match structurally. Crossing the block boundary can
   still force a unary walk: [Nat.pred] of the literal 134217733 reaches the bare binary form of 134217732, not the
   literal 134217732.

   [lit_segment] is small because the cost of some conversions grows quickly with the number [r] of leading
   [Nat_succ]: importing dumps/lean434/linear.ndjson (fixedVar = 100000000) takes 3.7 s with [r] = 8 and 10.9 s with
   [r] = 16, and one entry runs past 60 s with [r] = 32 or with the plain binary form. The evaluation of literal
   arithmetic writes the literals it computes in this form too ([nat_lit]), so that the kernel compares them term
   for term with the importer's. *)
let max_nat_int = Z.of_int 5000

let lit_segment = 8

(* The [r] of [v]: its leading [Nat_succ] applications. *)
let lit_succs v = 1 + Z.to_int (Z.rem (Z.sub (Z.pred v) (Z.of_int (lit_segment / 2))) (Z.of_int lit_segment))

let large_literal nat double v =
  let zero = Constr.mkConstructU ((nat, 1), UVars.Instance.empty) in
  let succ = Constr.mkConstructU ((nat, 2), UVars.Instance.empty) in
  let rec bin z =
    if Z.equal z Z.zero then zero
    else
      let d = Constr.mkApp (double, [| bin (Z.shift_right z 1) |]) in
      if Z.testbit z 0 then Constr.mkApp (succ, [| d |]) else d
  in
  let rec succs k c = if k = 0 then c else succs (k - 1) (Constr.mkApp (succ, [| c |])) in
  let r = lit_succs v in
  succs r (bin (Z.sub v (Z.of_int r)))

let bounded v = if Z.numbits v <= max_bits then Some v else None

let z_pow b e =
  if Z.gt e (Z.of_int max_bits) then None
  else if Z.leq b Z.one then Some (if Z.equal e Z.zero then Z.one else b)
  else if Z.numbits b * Z.to_int e > 2 * max_bits then None
  else bounded (Z.pow b (Z.to_int e))

(* An operand or value from this one on makes the evaluation hold an operation: the kernel computes one below it
   on the unary [Nat] in about 0.5 s at most ([Nat.sub 32 65536] took 0.516 s). A stated bound, not a debit. *)
let hold_min = Z.of_int 65536

(* Whether the values are below [hold_min]: the evaluation computes an operation of such operands and value
   ([hold_op], [compare_arm]), and holds no other ([canon_held], [held_ops]). *)
let below_hold vs = List.for_all (fun v -> Z.lt v hold_min) vs

(* Lean's [a <<< b]: [None] for a shift of more than [max_bits] of a first operand that is not 0. *)
let z_shl a b =
  if Z.equal a Z.zero then Some Z.zero
  else if Z.gt b (Z.of_int max_bits) then None
  else bounded (Z.shift_left a (Z.to_int b))

(* Whether [a ||| b] is [2 ^ i * q ||| b] with [b < 2 ^ i] ([i] the bits of [b]), as Lean's
   [Nat.two_pow_add_eq_or_of_lt] states it ([certify_or]): [a] is 0 or has at least [i] trailing zeros. *)
let or_split a b = Z.equal a Z.zero || Z.trailing_zeros a >= Z.numbits b

(* Lean's [a ||| b] where the evaluation keeps its value: a value below [hold_min] (the evaluation computes it, and
   so does the kernel), or a split [or_split] certifies; [None] otherwise. *)
let z_lor a b =
  let v = Z.logor a b in
  if Z.lt v hold_min || or_split a b then Some v else None

(* The shape of a term, the constants named by their Lean names: Lean's [Nat], any term, or one of the
   constants applied to arguments of those shapes. *)
type 'k pat = Nat_type | Any | Inst of 'k * 'k pat list

type nat_op = Add | Mul | Pow | Sub | Shl | Lor | Gcd

(* The export's names of one operation: its function, its class function, and Nat's instance of the class
   function as Lean's library builds it; Lean names in a spec, the export's constants of each in a row
   ([resolve_names]). *)
type 'k op_names = { funs : 'k; classes : 'k; inst_pat : 'k pat }

(* One row per operation: its names, the value, Rocq's [N] function and the [toN] lemma of src/Lean.v with its
   arguments after the export's function [g]: the lemma of the operation it is defined from ([prev]), for [Sub]
   the export's [Nat.pred] with its lemma [toN_pred] ([pred], literal arithmetic's [lstate]), and its defining
   equations, each closed by [Logic.eq_refl] on open terms (as Lean's [Nat.pow_succ := rfl]). [Lor] has no such
   lemma (Lean's [Nat.lor] recurses on well-founded recursion, whose equations are no [Logic.eq_refl]): its
   certificate is [certify_or], and its [n_fun] and [to_n_lemma] name what that uses of src/Lean.v. [Gcd] has none
   either (Lean's [Nat.gcd] recurses on well-founded recursion too): its certificate is [certify_gcd], and its
   [n_fun] and [to_n_lemma] name what that certificate uses of src/Lean.v, which [registered] does not read,
   because the [Gcd] row is no member of [ev_op_specs]. *)
type op_spec = {
  op : nat_op;
  names : string list op_names;
  z : Z.t -> Z.t -> Z.t option;
  n_fun : string;
  to_n_lemma : string;
  prev : nat_op option;
  lemma_args :
    refs -> prev:(Constr.t * Constr.t) option -> pred:(Constr.t * Constr.t) option -> Constr.t -> Constr.t array option;
}

let r1 = Constr.mkRel 1
let r2 = Constr.mkRel 2
let app f a = Constr.mkApp (f, a)

let op_specs =
  [
    {
      op = Add;
      names =
        {
          funs = [ "Nat"; "add" ];
          classes = [ "HAdd"; "hAdd" ];
          inst_pat = Inst ([ "instHAdd" ], [ Nat_type; Inst ([ "instAddNat" ], []) ]);
        };
      z = (fun a b -> bounded (Z.add a b));
      n_fun = "lean.N.add";
      to_n_lemma = "lean.toN_add";
      prev = None;
      lemma_args =
        (fun nt ~prev:_ ~pred:_ add ->
          (* add n 0 = n, add n (S m) = S (add n m) *)
          Some [| add; lam1 nt (refl_nat nt r1); lam2 nt (refl_nat nt (nat_succ nt (app add [| r2; r1 |]))) |]);
    };
    {
      op = Mul;
      names =
        {
          funs = [ "Nat"; "mul" ];
          classes = [ "HMul"; "hMul" ];
          inst_pat = Inst ([ "instHMul" ], [ Nat_type; Inst ([ "instMulNat" ], []) ]);
        };
      z = (fun a b -> bounded (Z.mul a b));
      n_fun = "lean.N.mul";
      to_n_lemma = "lean.toN_mul";
      prev = Some Add;
      lemma_args =
        (fun nt ~prev ~pred:_ mul ->
          (* mul n 0 = 0, mul n (S m) = add (mul n m) n *)
          Option.map
            (fun (add, hadd) ->
              [| add; mul; hadd; lam1 nt (refl_nat nt (nat_zero nt));
                 lam2 nt (refl_nat nt (app add [| app mul [| r2; r1 |]; r2 |])) |])
            prev);
    };
    {
      op = Pow;
      names =
        {
          funs = [ "Nat"; "pow" ];
          classes = [ "HPow"; "hPow" ];
          inst_pat =
            Inst
              ( [ "instHPow" ],
                [ Nat_type; Nat_type; Inst ([ "instPowNat" ], [ Nat_type; Inst ([ "instNatPowNat" ], []) ]) ] );
        };
      z = z_pow;
      n_fun = "lean.N.pow";
      to_n_lemma = "lean.toN_pow";
      prev = Some Mul;
      lemma_args =
        (fun nt ~prev ~pred:_ pow ->
          (* pow b 0 = 1, pow b (S e) = mul (pow b e) b *)
          Option.map
            (fun (mul, hmul) ->
              [| mul; pow; hmul; lam1 nt (refl_nat nt (nat_succ nt (nat_zero nt)));
                 lam2 nt (refl_nat nt (app mul [| app pow [| r2; r1 |]; r2 |])) |])
            prev);
    };
  ]

let class_inst inst op_inst = Inst ([ inst ], [ Nat_type; Inst (op_inst, []) ])

(* The names of Lean's [-], [/], [<<<] and [|||]: rows of the Fin case ([fin_op_specs]) and of the evaluator's
   reader of literal arithmetic (the [Sub], [Shl] and [Lor] rows and the [Div] form), which read the same constants
   ([setup_l] finds the rows of these very names). *)
let sub_names = { funs = [ "Nat"; "sub" ]; classes = [ "HSub"; "hSub" ]; inst_pat = class_inst "instHSub" [ "instSubNat" ] }

let div_names =
  { funs = [ "Nat"; "div" ]; classes = [ "HDiv"; "hDiv" ]; inst_pat = class_inst "instHDiv" [ "Nat"; "instDiv" ] }

let shl_names =
  {
    funs = [ "Nat"; "shiftLeft" ];
    classes = [ "HShiftLeft"; "hShiftLeft" ];
    inst_pat = class_inst "instHShiftLeftOfShiftLeft" [ "Nat"; "instShiftLeft" ];
  }

let lor_names =
  { funs = [ "Nat"; "lor" ]; classes = [ "HOr"; "hOr" ]; inst_pat = class_inst "instHOrOfOrOp" [ "Nat"; "instOrOp" ] }

(* The row that only the evaluator's reader of literal arithmetic reads ([ev_op_specs]): Lean's [-], whose lemma
   needs the export's [Nat.pred] with its lemma [toN_pred] besides its defining equations. *)
let sub_spec =
  {
    op = Sub;
    names = sub_names;
    z = (fun a b -> Some (nat_sub a b));
    n_fun = "lean.N.sub";
    to_n_lemma = "lean.toN_sub";
    prev = None;
    lemma_args =
      (fun nt ~prev:_ ~pred sub ->
        (* pred 0 = 0, pred (S n) = n; sub n 0 = n, sub n (S m) = pred (sub n m) *)
        Option.map
          (fun (pred, hpred) ->
            [| pred; hpred; sub; lam1 nt (refl_nat nt r1);
               lam2 nt (refl_nat nt (app pred [| app sub [| r2; r1 |] |])) |])
          pred);
  }

(* Lean's [<<<], recursing on its second argument: [sl n 0 = n], [sl n (m + 1) = sl (2 * n) m], its [2 * n] the
   export's [Nat.mul] at the unary literal [2] ([toN_shiftLeft]). *)
let shl_spec =
  {
    op = Shl;
    names = shl_names;
    z = z_shl;
    n_fun = "lean.N.shiftl";
    to_n_lemma = "lean.toN_shiftLeft";
    prev = Some Mul;
    lemma_args =
      (fun nt ~prev ~pred:_ sl ->
        (* sl n 0 = n, sl n (S m) = sl (mul 2 n) m *)
        Option.map
          (fun (mul, hmul) ->
            let two = nat_succ nt (nat_succ nt (nat_zero nt)) in
            [| mul; sl; hmul; lam1 nt (refl_nat nt r1); lam2 nt (refl_nat nt (app sl [| app mul [| two; r2 |]; r1 |])) |])
          prev);
  }

(* Lean's [|||]: no lemma of its own ([certify_or]); its certificate ends in [toN_of_eq] and computes [N.add]. *)
let lor_spec =
  {
    op = Lor;
    names = lor_names;
    z = z_lor;
    n_fun = "lean.N.add";
    to_n_lemma = "lean.toN_of_eq";
    prev = None;
    lemma_args = (fun _ ~prev:_ ~pred:_ _ -> None);
  }

(* Lean's [Nat.gcd]: a function with no class function, read as an application to two operands only. No lemma of
   its own ([certify_gcd]): its certificate ends in [toN_of_eq], from Lean's [Nat.gcd_rec], [Nat.gcd_zero_left] and
   [Nat.gcd_zero_right], and the [%] of a Euclid round computes [N.sub] ([certify_mod]). Its constants and those
   theorems are the export's, read by name ([setup_l]), not through a row of the Fin case, which reads no
   [Nat.gcd]; the row is off in an entry whose export declares [Nat.gcd] and not each of those three theorems,
   [Nat.mod_add_div] and [Nat.div_eq_of_lt_le] with the statement Lean gives it ([gcd_gate]). It is no
   member of [ev_op_specs], so [registered] reads neither of its names: they say what the certificate uses of
   src/Lean.v, and no [lemma_of] or [fun_args] reads them, because [certify_steps] answers [Gcd] itself. *)
let gcd_names = { funs = [ "Nat"; "gcd" ]; classes = []; inst_pat = Any }

let gcd_spec =
  {
    op = Gcd;
    names = gcd_names;
    z = (fun a b -> Some (Z.gcd a b));
    n_fun = "lean.N.sub";
    to_n_lemma = "lean.toN_of_eq";
    prev = None;
    lemma_args = (fun _ ~prev:_ ~pred:_ _ -> None);
  }

(* The rows that only the evaluator of literal arithmetic reads, in this order: [Sub], and the bitwise [Shl] and
   [Lor], which it holds only in an entry whose declared type is a proposition ([bits_on]). The [Gcd] row comes
   after them in an entry whose export declares each lemma it relies on with Lean's statement ([gcd_gate]). *)
let ev_op_specs = [ sub_spec; shl_spec; lor_spec ]

let is_bit_op = function Shl | Lor -> true | Add | Mul | Pow | Sub | Gcd -> false

(* Whether src/Lean.v registers the [N] function and the [toN] lemma of each row. *)
let registered specs = List.for_all (fun spec -> Rocqlib.has_ref spec.n_fun && Rocqlib.has_ref spec.to_n_lemma) specs

let l_refs () =
  try
    match (lib_ref "lean.sprop_transport_any", lib_ref "lean.Nat_le") with
    | GlobRef.ConstRef lr_transport_any, GlobRef.IndRef lr_nat_le when registered ev_op_specs ->
      Some
        {
          lr_transport_any;
          lr_nat_le;
          lr_le_of_toN = lib_term "lean.Nat_le_of_toN";
          lr_of_eq = lib_term "lean.toN_of_eq";
          lr_pred = lib_term "lean.toN_pred";
          lr_bool = lib_term "core.bool.type";
          lr_true = lib_term "core.bool.true";
          lr_of_add_eq = lib_term "lean.toN_of_add_eq";
          lr_fun = lib_term "lean.toN_fun";
          lr_beq_toN = lib_const "lean.beq_toN";
          lr_ble_toN = lib_const "lean.ble_toN";
          lr_bool_of_toN = lib_const "lean.bool_of_toN";
          lr_eqb = lib_term "lean.N.eqb";
          lr_leb = lib_term "lean.N.leb";
        }
    | _ -> None
  with Not_found -> None

(* A row at one entry: its constants in the export. *)
type op_row = { spec : op_spec; op_consts : Constant.t list op_names }

(* The Nat operations the Fin case reads besides [%] and the forms of [nat_form]: their names and the value,
   [None] where the value is not computed (a shift left by more than 16 of a first operand that is not 0). Each
   operand is a reader's value, below [fin_ceiling], so each result is below 2 ^ 32 ([shiftLeft] below
   2 ^ 16 * 2 ^ 16) and each shift OCaml's [Z] makes is small; the bound of [shiftLeft] and the cap of
   [shiftRight] at 17 change no value a reader keeps: a positive operand shifted left by 17 or more is at least
   131072, and a value below 2 ^ 16 shifted right by 16 or more is 0. *)
type fin_op_spec = { fin_names : string list op_names; fin_z : Z.t -> Z.t -> Z.t option }

(* The names of [%], which the Fin case reads ([mod_operands]). *)
let mod_names =
  { funs = [ "Nat"; "mod" ]; classes = [ "HMod"; "hMod" ]; inst_pat = class_inst "instHMod" [ "Nat"; "instMod" ] }

let fin_op_specs =
  let shift_left a b =
    if Z.equal a Z.zero then Some Z.zero
    else if Z.leq b (Z.of_int 16) then Some (Z.shift_left a (Z.to_int b))
    else None
  in
  let row funs classes inst_pat fin_z = { fin_names = { funs; classes; inst_pat }; fin_z } in
  [
    row [ "Nat"; "land" ] [ "HAnd"; "hAnd" ]
      (class_inst "instHAndOfAndOp" [ "Nat"; "instAndOp" ])
      (fun a b -> Some (Z.logand a b));
    { fin_names = lor_names; fin_z = (fun a b -> Some (Z.logor a b)) };
    row [ "Nat"; "xor" ] [ "HXor"; "hXor" ]
      (class_inst "instHXorOfXorOp" [ "Nat"; "instXorOp" ])
      (fun a b -> Some (Z.logxor a b));
    { fin_names = shl_names; fin_z = shift_left };
    row [ "Nat"; "shiftRight" ] [ "HShiftRight"; "hShiftRight" ]
      (class_inst "instHShiftRightOfShiftRight" [ "Nat"; "instShiftRight" ])
      (fun a b -> Some (Z.shift_right a (Z.to_int (Z.min b (Z.of_int 17)))));
    { fin_names = sub_names; fin_z = (fun a b -> Some (nat_sub a b)) };
    { fin_names = div_names; fin_z = (fun a b -> Some (nat_div a b)) };
  ]

(* A row of [fin_op_specs] at one entry: its constants in the export. *)
type fin_op_row = { fin_spec : fin_op_spec; fin_op_consts : Constant.t list op_names }

(* Lean's [Nat.gcd_rec], [Nat.gcd_zero_left] and [Nat.gcd_zero_right] in the export, each of the statement Lean gives
   it ([gcd_gate]), which the certificate of the [Gcd] row instantiates ([certify_gcd]). *)
type gcd_thms = { gcd_rec : Constant.t; gcd_zero_left : Constant.t; gcd_zero_right : Constant.t }

(* Lean's [/] and [%] at one entry, which a reader of literal arithmetic reads as the forms [Div] and [Rem]: the
   constants of [/] (the Fin case's [div] row's; those of [%] are [st.mod_op]), Lean's [Nat.div_eq_of_lt_le] and
   [Nat.mod_add_div] and literal arithmetic's references, which their certificates use ([certify_div],
   [certify_mod]); Lean's [Nat.two_pow_add_eq_or_of_lt], which the certificate of the [Lor] row uses
   ([certify_or]); and the theorems of the [Gcd] row ([gcd_thms]), [None] when the entry has no such row. *)
type div_reader = {
  div_op : Constant.t list op_names;
  div_thms : Constant.t list;
  div_lr : l_refs;
  mod_thms : Constant.t list;
  or_thms : Constant.t list;
  gcd_thms : gcd_thms option;
}

(* The forms of a closed Nat term: a literal of the importer's form ([Zero], [Succ], [Double], see
   [large_literal]), a term that unfolds to another ([Unfold]: a constant of type Nat, or
   [OfNat.ofNat Nat n (instOfNatNat m)] to [m]), an operation of a row as the term applies it ([Op (row, h, args)]:
   the export's function [h] applied to two operands, or the class function [h] applied to its Nat instance's
   arguments and two operands, the operands last), and, for a reader of Lean's [/] only, a division
   ([Div (dv, args)], the same two shapes), certified through Lean's [Nat.div_eq_of_lt_le], and a remainder
   ([Rem (dv, args)], the same two shapes), certified through Lean's [Nat.mod_add_div]. The ordinary reader reads
   no [%] ([mod_operands] is the Fin case's own). *)
type nat_form =
  | Zero
  | Succ of Constr.t
  | Double of Constr.t
  | Unfold of Constr.t
  | Op of op_row * Constr.t * Constr.t array
  | Div of div_reader * Constr.t array
  | Rem of div_reader * Constr.t array

(* The two operands of an operation's arguments (the last two), and its form [f], [f a b] the operation: the
   function, or the class function applied to its type arguments and instance (built uncharged). *)
let operands args =
  let n = Array.length args in
  (args.(n - 2), args.(n - 1))

let op_fun h args = if Array.length args = 6 then Constr.mkApp (h, Array.sub args 0 4) else h

(* A reader of Nat values and certificates ([value], [certify]): the rows it reads, Lean's [/] when it reads a
   division, and its memos per term and per constant. The ordinary reader ([st.nat]: the Nat holes, the Fin case,
   the entry's gates) reads the rows of [op_specs]; the evaluator's reader of literal arithmetic ([ev_reader]) those,
   then the rows of [ev_op_specs] ([Sub], [Shl], [Lor]), then the [Gcd] row where it is on, in that order, and Lean's
   [/]. A value is kept with whether it was read through a [%] ([value_rem]). *)
type nat_reader = {
  form_rows : op_row list;
  div : div_reader option;
  values : (Z.t option * bool) C.memo;
  const_values : (Constant.t, Z.t option * bool) C.table;
  certs : (Z.t * Constr.t * int) option C.memo;
  const_certs : (Constant.t, (Z.t * Constr.t * int) option) C.table;
}

let nat_reader form_rows div =
  {
    form_rows;
    div;
    values = C.memo ();
    const_values = C.constant_table ();
    certs = C.memo ();
    const_certs = C.constant_table ();
  }

(* A reader of the Fin case ([fin_read]): the values it keeps are below [ceiling]; the divisor of a [%] is read
   by [value], with no ceiling, when [divisor_by_value] (the Fin values: the kernel compares a divisor that is
   one of [value]'s forms and does not compute it), and when [value] reads none of it ([BitVec.toNat 32
   (BitVec.ofNat 32 32)], the remainder of a [BitVec]) by the reader itself, below [ceiling] (the kernel then
   computes it); else by the reader itself (the parameters); its memo per term and per constant. *)
type reader = {
  ceiling : Z.t;
  divisor_by_value : bool;
  rmemo : Z.t option C.memo;
  rconsts : (Constant.t, Z.t option) C.table;
}

(* A held decision an outer pair valued ([decision_value]): its scrutinee [ds] and proposition [dp], its constructor
   [dctor], and the proof [dproof] of [dctor = ds] at [ddty] (Lean's [Decidable dp], level [dlevel]): the lemma's
   constant ([val_lemma]), or the proof itself when no constant is given ([dconst] false). *)
type valued_dec = {
  ds : Constr.t;
  dp : Constr.t;
  dctor : Constr.t;
  dproof : Constr.t;
  dconst : bool;
  ddty : Constr.t;
  dlevel : Univ.Level.t;
}

(* What an entry's export gives of Lean's [Nat.gcd] ([setup_l]): none; the row, with the export's [Nat.gcd]
   functions; or [Nat.gcd] with no row, because the export declares it and the gate refuses a lemma the row relies
   on ([gcd_gate]), with the Lean names the export declares no constant of ([missing]), those whose constant states
   another statement than Lean's, each with Lean's as the line prints it ([misstated]), and whether the entry's line
   about them is written ([gcd_off_note]). *)
type gcd_mode =
  | Gcd_absent
  | Gcd_on of Constant.t list
  | Gcd_off of {
      funs : Constant.t list;
      missing : string list;
      misstated : (string * string) list;
      mutable logged : bool;
    }

(* Literal arithmetic's view of the export at one entry ([setup_l], when [l_refs ()] is [Some]). *)
type lstate = {
  lr : l_refs;
  ev_reader : nat_reader;  (** the evaluator's reader *)
  divs : Constant.t list op_names;  (** Lean's [/] (the Fin case's [div] row's constants) *)
  held : Constant.t list;
      (** the functions it holds: Lean's [Nat.add], [mul], [pow], [sub], [div], [mod], and [gcd] when the entry has
          the [Gcd] row *)
  bits : Constant.t list;
      (** the functions it holds only in an entry whose declared type is a proposition ([bits_on]): Lean's
          [Nat.shiftLeft] and [Nat.lor] *)
  beqs : Constant.t list;  (** Lean's [Nat.beq]: computed on two literals below [hold_min], else held ([compare_arm]) *)
  bles : Constant.t list;  (** Lean's [Nat.ble]: the same *)
  decides : Constant.t list;  (** Lean's [Decidable.decide] *)
  decide_thms : Constant.t list;  (** Lean's [decide_eq_true] *)
  dvds : Constant.t list;  (** Lean's [Dvd.dvd] *)
  instdvds : Constant.t list;  (** Lean's [Nat.instDvd] *)
  bool : (inductive * Univ.Level.t) option;  (** Lean's [Bool] and its level, from [Decidable.decide]'s type *)
  nonneg : inductive option;  (** Lean's [Int.NonNeg], from the body of [Int.le] *)
  decidable : (inductive * UVars.Instance.t) option;  (** Lean's [Decidable], from [Decidable.decide]'s type *)
  lfalse : inductive option;  (** Lean's [False], from [Not] in the type of [Decidable.isFalse] *)
  pred : (Constr.t * Constr.t) option;  (** the export's [Nat.pred] without universes and its [toN_pred] proof *)
  ctors : (constructor, int * bool array) C.table;  (** [ctor_info], per constructor *)
  mutable valued : valued_dec list;
      (** the held decisions the current outer pair valued, the last first ([find_valued]); empty at each pair's
          start ([ec_hole]) *)
  mutable eq_values : (Constr.t * Univ.Level.t * Constr.t * (Constr.t * Constr.t)) list;
      (** the current pair's values [v] and lemma constants [c] for [w = v] at the requested carrier and level,
          last first ([equation_value]); empty at each pair's start, with [valued] *)
  op_classes : Constant.t list;
      (** open places: the class functions of Lean's [+], [*], [^], [-], [/] and [%] ([has_op], which also reads
          [held], so it sees Lean's [Nat.gcd] where the [Gcd] row is on: that function has no class function) *)
  gcd : gcd_mode;
      (** what the entry's export gives of Lean's [Nat.gcd]: [Gcd_absent] where it declares none; [Gcd_on funs]
          where the gate passes each lemma the row relies on ([gcd_gate]), and [funs] are its [Nat.gcd] functions
          (they are among [held]), the one function whose guard is waived whether the round holds it, computes it,
          or leaves it waiting, so that the evaluation may evaluate its operands inside a head step of a written
          side's path and still give the side a lemma (the one exception of the hidden-operand guard, [hold_op],
          [note_hidden]); [Gcd_off] where it declares
          [Nat.gcd] and the gate refuses one of those lemmas, so that the entry has no [Gcd] row and the evaluation
          unfolds it ([gcd_off_note] writes its line once per state) *)
}

(* The place of a cast the walk placed: the ordinal of the application in the walk's order, applications
   numbered when their arguments are transported (after the subterms they hold), and the argument's index; or
   the whole value ([transport_result]). A let is numbered with the applications, when its value is transported
   (after its value and its type are walked), and its value is its argument 0 (a let, [transport_let]). Both passes
   walk Lean's value through the same nodes in the same order, so one place has one key in both. *)
type site = Arg of int * int | Result

(* One cast the pass placed: its place, whether it is a relevant cast, and the lemmas it uses. *)
type cast_cell = { site : site; relevant_cast : bool; cell_lemmas : Id.t list }

(* Dependent places of a global ([head_mentions]): [dh_own], of the products of its declared type; [dh_more], of
   that type read through to [n] arguments where an application has more arguments than those products, per [n]. *)
type dep_head = { dh_own : int list array; mutable dh_more : (int * int list array) list }

(* The pass at one entry: the budget of its parts and the memos of the charged term layer ([ch]), the entry's
   view of the export, which [setup] reads once, and the memos and results of the pass. *)
type state = {
  ctx : context;
  refs : refs;
  ch : C.t;
  entry : Id.t;
  rows : op_row list;
  l : lstate option;  (** literal arithmetic's view of the export; [None] when it is off ([l_refs]) *)
  of_nat : Constant.t list;
  inst_of_nat : Constant.t list;
  triggers : (Constant.t, unit) C.table;  (** the constants that may make an entry need the pass *)
  mod_op : Constant.t list op_names;  (** the export's [%]: [Nat.mod], [HMod.hMod] and Nat's instance of it *)
  unary_succ : bool;  (** [Nat_succ]'s declared type is one relevant Nat argument to Nat *)
  unary_double : bool;  (** the same for [Nat_double] *)
  mutable lemma_ops : (nat_op * (Constr.t * Constr.t) option) list;  (** [lemma_of], at most one per row *)
  records : (inductive, bool) C.table;  (** [one_field_record], per inductive type *)
  fin_consts : (Constant.t, bool) C.table;  (** [fin_typed_const], per constant *)
  data_records : (inductive, bool) C.table;  (** [data_record], per inductive type *)
  data_consts : (Constant.t, bool) C.table;  (** [data_typed_const], per constant *)
  fin_ops : fin_op_row list;  (** the rows of [fin_op_specs] at this entry *)
  nat : nat_reader;  (** the ordinary reader *)
  fin_reader : reader;  (** [fin_value] *)
  param_reader : reader;  (** [param_value] *)
  nat_lits : (Z.t, Constr.t) C.table;  (** the literals [nat_lit] built, by value: one term per value and entry *)
  lit_memo : bool C.memo;  (** [is_literal], at the root of the term asked about *)
  walk_memo : bool C.memo;  (** [walk_literal]'s answers, at the root of the term asked about *)
  walk_lits : Constr.t array;  (** the literals [transport_walk] met last, the last met first ([walk_literal]) *)
  mutable walk_lits_n : int;  (** how many of [walk_lits] hold a literal *)
  lit_lits : Constr.t array;  (** the long literals [is_literal] met last, the last met first *)
  mutable lit_lits_n : int;  (** how many of [lit_lits] hold a literal *)
  mutable next : int;  (** the number of the next lemma this entry generates *)
  mutable count : int;  (** arguments transported *)
  mutable lemmas : Id.t list;  (** the lemmas they use, last first *)
  lemma_ids : (Id.t, unit) C.table;  (** the same, as a set *)
  mutable apps : int;  (** the applications and lets whose arguments or value the walk has transported ([site]) *)
  mutable cells : cast_cell list;
      (** the casts placed, last first, while a detector looks or after it found a place (uncharged, the lemmas
          not kept) and in the relevant pass (one step each when written) *)
  mutable rel_mode : rel_mode;
  prop_entry : bool Lazy.t;
      (** whether the entry's declared type is a proposition, [is_proposition] at depth 0 as the relevant path asks it
          ([start_detection]), read on this state's ledger at the first place one of its rules applies: a held
          decision, bit operation, comparison, closed-equation proof or refutation, or a place the walk keeps whole
          (an open place, [nat_diff]) ([bits_on]) *)
  open_consts : (Constant.t, bool array) C.table;  (** open places: [open_positions], per constant *)
  open_ctors : (constructor, bool array) C.table;  (** open places: [open_positions], per constructor *)
  dep_heads : (GlobRef.t, dep_head) C.table;  (** dependent places: [head_mentions], per global *)
}

(* What the walk does at a relevant argument whose declared domain is [ind_headed] ([transport_args]): nothing
   ([Rel_off]: the SProp pass with no detector, or with a detector that stopped at a limit of its own or a
   failure); ask the relevant path's gate on the detector's state [d], whose ledger and memos are its own, so that
   the SProp pass's charges, memos and result are those it has without the relevant path ([Rel_detect d],
   [detect_rel]); nothing more once the detector found an argument ([Rel_found]); cast it ([Rel_cast], the
   relevant pass, [transport_rel_arg]). *)
and rel_mode = Rel_off | Rel_detect of state | Rel_found | Rel_cast

(* Whether [st] is the relevant pass ([Rel_cast]): only that pass finds Rel holes ([nat_diff]), casts them
   ([cast_holes]), declares its lemmas into [rel_lemma_cache] ([eq_lemma_at]) and keeps them in its trace, not in
   [st.lemmas] ([transport_arg_in]). *)
let in_relevant_pass st = match st.rel_mode with Rel_cast -> true | Rel_off | Rel_detect _ | Rel_found -> false

(* The proposition-entry gate shared by held bit operations, held comparisons and closed-equation decisions.
   Proof arguments inside a data definition do not make its declared type a proposition. Force the gate only
   where one of its rules applies. *)
let bits_on st = Lazy.force st.prop_entry

let mem_const st c l =
  List.exists
    (fun c' ->
      C.tick st.ch 1;
      Constant.CanOrd.equal c c')
    l

let is_nat_ind nt c = match Constr.kind c with Constr.Ind (ind, _) -> Ind.CanOrd.equal ind nt.nt_nat | _ -> false
(* The export's [Nat.gcd] functions that the entry holds ([Gcd_on]), and those it unfolds with no row
   ([Gcd_off]); each is empty in the other states, so that a reader of either pays one step for each constant it
   reads and none where there is none ([mem_const]). *)
let gcd_held ls = match ls.gcd with Gcd_on funs -> funs | Gcd_absent | Gcd_off _ -> []
let gcd_unfolded ls = match ls.gcd with Gcd_off r -> r.funs | Gcd_absent | Gcd_on _ -> []

let is_eq_ind nt c = match Constr.kind c with Constr.Ind (ind, _) -> Ind.CanOrd.equal ind nt.nt_eq | _ -> false

let head_is_ind c = Constr.isInd (fst (Constr.decompose_app c))

(* Whether [c] is [Nat_succ]. *)
let is_nat_succ nt c =
  match Constr.kind c with Constr.Construct ((ind, 2), _) -> Ind.CanOrd.equal ind nt.nt_nat | _ -> false

(* Whether [h] is [Nat_double]. *)
let is_double_head nt h =
  match Constr.kind h with Constr.Const (k, _) -> Constant.CanOrd.equal k nt.nt_double | _ -> false

(* Whether the declaration has no universe of its own; [mono_const] reads it (one step). *)
let mono cb = UVars.AbstractContext.is_empty (Declareops.constant_polymorphic_context cb)

let mono_const ch k = match C.const_decl ch k with Some cb -> mono cb | None -> false

(* The patterns are the fixed rows above; a list of constants they name is the export's and is charged in
   [mem_const]. *)
let rec pat_matches st p c =
  match p with
  | Nat_type -> is_nat_ind st.refs c
  | Any -> true
  | Inst (ks, ps) -> (
    let h, args = Constr.decompose_app c in
    let rec all i = function [] -> true | p :: ps -> pat_matches st p args.(i) && all (i + 1) ps in
    match Constr.kind h with
    | Constr.Const (k, _) -> Array.length args = List.length ps && mem_const st k ks && all 0 ps
    | _ -> false)

(* Whether [k] applied to [args] is the operation of [ops]: its function applied to two arguments, or its class
   function at Nat's instance applied to six; each comparison charged. Its operands are the last two arguments. *)
let is_op st ops k args =
  let nt = st.refs in
  match Array.length args with
  | 2 -> mem_const st k ops.funs
  | 6 ->
    mem_const st k ops.classes && is_nat_ind nt args.(0) && is_nat_ind nt args.(1) && is_nat_ind nt args.(2)
    && pat_matches st ops.inst_pat args.(3)
  | _ -> false

(* The one recognizer of the Nat forms, by the reader [r] (the rows it reads, and Lean's [/] when it reads one):
   every guard is here. A constant of type Nat unfolds to its value, read by the charged body reader of
   LeanChargedTerm. *)
let nat_form st r depth c =
  let nt = st.refs in
  let h, args = Constr.decompose_app c in
  let nargs = Array.length args in
  match Constr.kind h with
  | Constr.Construct ((ind, 1), _) when nargs = 0 && Ind.CanOrd.equal ind nt.nt_nat -> Some Zero
  | Constr.Construct _ when nargs = 1 && is_nat_succ nt h -> Some (Succ args.(0))
  | Constr.Const _ when nargs = 1 && is_double_head nt h -> Some (Double args.(0))
  | Constr.Const (k, u) when nargs = 0 -> (
    match C.const_decl st.ch k with
    | Some cb when is_nat_ind nt cb.Declarations.const_type ->
      Option.map (fun b -> Unfold b) (C.def_body st.ch depth u cb)
    | Some _ | None -> None)
  | Constr.Const (k, _)
    when nargs = 3 && mem_const st k st.of_nat && is_nat_ind nt args.(0)
         && pat_matches st (Inst (st.inst_of_nat, [ Any ])) args.(2) ->
    Some (Unfold (snd (Constr.decompose_app args.(2))).(0))
  | Constr.Const (k, _) when nargs = 6 || nargs = 2 -> (
    match List.find_opt (fun row -> is_op st row.op_consts k args) r.form_rows with
    | Some row -> Some (Op (row, h, args))
    | None -> (
      match r.div with
      | Some dv when is_op st dv.div_op k args -> Some (Div (dv, args))
      | Some dv when is_op st st.mod_op k args -> Some (Rem (dv, args))
      | Some _ | None -> None))
  | _ -> None

(* The memo of [c]: its constant's table when it is a constant without universe instance, which never evicts
   (its miss needs no slot), else its own slot. *)
let memo_find st phys consts c =
  match Constr.kind c with
  | Constr.Const (k, u) when UVars.Instance.is_empty u -> (
    match C.table_find st.ch consts k with Some v -> C.Hit v | None -> C.Miss 0)
  | _ -> C.memo_find st.ch phys c

let memo_add st phys consts c slot v =
  match Constr.kind c with
  | Constr.Const (k, u) when UVars.Instance.is_empty u -> C.table_add st.ch consts k v
  | _ -> C.memo_set st.ch phys slot c v

(* The term under a run of [Nat_succ] applications, and [j] plus the length of the run: one step each, as
   [compute] charges a node, in a loop. *)
let rec succ_run st c j =
  match Constr.kind c with
  | Constr.App (h, [| x |]) when is_nat_succ st.refs h ->
    C.tick st.ch 1;
    succ_run st x (j + 1)
  | _ -> (c, j)

(* The value of the closed Nat term [c] by the reader [r], and whether it was read through a [%] (a [Rem] form, at
   [c] or below it), the nesting checked before the memo is read. A term is computed again only when its slot of
   the reader's memo holds another term; a constant without universe instance is kept in a table, which never
   evicts, so it is computed once per entry and reader. *)
let rec value_rem st r depth c =
  C.check_depth depth;
  match memo_find st r.values r.const_values c with
  | C.Hit v -> v
  | C.Miss slot ->
    let v = compute st r depth c in
    memo_add st r.values r.const_values c slot v;
    v

and compute st r depth c =
  C.tick st.ch 1;
  match nat_form st r depth c with
  | None -> (None, false)
  | Some f -> (
    let value = value_rem st r (depth + 1) in
    (* the operation [z] on the operands [a] and [b], [a] read before [b]: the order decides which suffixes the memo
       evicts (a long literal's suffixes share its slots), and the step pins are measured with it *)
    let binary z args =
      let a, b = operands args in
      let va, ra = value a in
      let vb, rb = value b in
      ((match (va, vb) with Some x, Some y -> z x y | _ -> None), ra || rb)
    in
    match f with
    | Zero -> (Some Z.zero, false)
    | Succ m ->
      (* [c] is [Nat_succ] applied [j] times to [b]; its value is the largest of the run, the one bounded *)
      let b, j = succ_run st m 1 in
      let v, rm = value b in
      (Option.bind v (fun v -> bounded (Z.add v (Z.of_int j))), rm)
    | Double m ->
      let v, rm = value m in
      (Option.bind v (fun v -> bounded (Z.shift_left v 1)), rm)
    | Unfold b -> value b
    | Op (row, _, args) -> binary row.spec.z args
    | Div (_, args) -> binary (fun x y -> Some (nat_div x y)) args
    | Rem (_, args) -> (fst (binary (fun x y -> Some (nat_mod x y)) args), true))

(* The value of [c] by the reader [r] ([value_rem]). *)
let value st r depth c = fst (value_rem st r depth c)

(* The value of [c] by the reader [r] when it is read through no [%], else [None] ([value_rem]): an operation over a
   [%] that the evaluation did not hold is not held either ([canon_held], [held_value]). *)
let value_no_rem st r depth c = match value_rem st r depth c with v, false -> v | _, true -> None

(* The walk down [c] when it is a literal of the importer's form, read from the term itself ([literal_levels],
   [lit_cert]): at each [Nat_succ] or [Nat_double] application [n], one step besides [nat_form]'s, then [f acc n
   succ] ([succ] whether it is a [Nat_succ]), the nesting checked at each node; [Some (z, acc)] at its [Nat_zero]
   [z], [None] at any other node. *)
let literal_fold st depth f acc c =
  let rec walk depth acc c =
    C.check_depth depth;
    match nat_form st st.nat depth c with
    | Some Zero -> Some (c, acc)
    | Some ((Succ m | Double m) as form) ->
      C.tick st.ch 1;
      walk (depth + 1) (f acc c (match form with Succ _ -> true | _ -> false)) m
    | Some (Unfold _ | Op _ | Div _ | Rem _) | None -> None
  in
  walk depth acc c

(* The number of [Nat_succ] and [Nat_double] applications of [c] when it is a literal of the importer's form
   ([literal_fold]), and -1 when it is none. *)
let literal_levels st depth c =
  match literal_fold st depth (fun n _ _ -> n + 1) 0 c with Some (_, n) -> n | None -> -1

(* The most literals [is_literal] and [walk_literal] each keep, and the fewest levels of a literal they keep. *)
let walk_lits_max = 16

(* Whether [c] is a literal of the importer's form, read first from the literals of [walk_lits_max] levels or more
   met last ([lits], the last met first, [n] of them held, [set_n] updating that count), one step for each it
   compares (by physical identity), then by [literal_levels]. Every unary literal of 10 or more has the same slot of
   a memo (its hash reads at most ten [Nat_succ] of the term), so two long literals read in turn evict each other
   there. A literal found in [lits] moves first; one of [walk_lits_max] levels or more that [literal_levels] finds
   goes first, the last dropped when [walk_lits_max] are kept, so that keeping it costs no more than its walk did:
   a step for it and for each literal moved one place behind it. *)
let recent_or_levels st depth lits n set_n c =
  (* [c] first, the [i] literals before it moved one place *)
  let first i =
    C.tick st.ch (i + 1);
    Array.blit lits 0 lits 1 i;
    lits.(0) <- c
  in
  let rec recent i =
    if i = n then false
    else begin
      C.tick st.ch 1;
      if lits.(i) == c then begin
        first i;
        true
      end
      else recent (i + 1)
    end
  in
  recent 0
  || begin
       let levels = literal_levels st depth c in
       if levels >= walk_lits_max then begin
         let kept = min n (walk_lits_max - 1) in
         first kept;
         set_n (kept + 1)
       end;
       levels >= 0
     end

(* Whether [c] is a literal of the importer's form ([literal_levels]), the answer kept at the root of the term asked
   about in the entry's memo, so that a literal read again (as every operand of a held operation is, several times
   in a pair) costs a memo step, whatever its length; the suffixes of a long literal are never put in the memo,
   where they would share one slot and evict one another. At a miss the long literals met last are read first
   ([recent_or_levels], [lit_lits]), so that two long literals read in turn are not walked again each time. *)
let is_literal st depth c =
  C.check_depth depth;
  match C.memo_find st.ch st.lit_memo c with
  | C.Hit b -> b
  | C.Miss slot ->
    let b = recent_or_levels st depth st.lit_lits st.lit_lits_n (fun k -> st.lit_lits_n <- k) c in
    C.memo_set st.ch st.lit_memo slot c b;
    b

(* Whether [c], an application of [Nat_succ] or [Nat_double] that [transport_walk] meets, is a literal of the
   importer's form: as [is_literal], with a memo and recent literals of the walk's own ([walk_memo],
   [walk_lits]), so that the walk leaves every memo that literal arithmetic and the arguments' parts read as it
   was (and their charges with it). The memo's slot keeps the answer either way. *)
let walk_literal st depth c =
  C.check_depth depth;
  match C.memo_find st.ch st.walk_memo c with
  | C.Hit b -> b
  | C.Miss slot ->
    let b = recent_or_levels st depth st.walk_lits st.walk_lits_n (fun k -> st.walk_lits_n <- k) c in
    C.memo_set st.ch st.walk_memo slot c b;
    b

(* [h] (the head of a [Nat_succ] application) applied [j] times to [b], each application charged. *)
let rebuild_succ st h j b =
  let rec go k acc = if k = 0 then acc else go (k - 1) (C.app_ch st.ch h [| acc |]) in
  go j b

(* [c] = [h x], [h] [Nat_succ] and [x] no literal: the run of [Nat_succ] from [c] walked in one loop
   ([succ_run]), its base [f] of its depth (the run's last [Nat_succ]'s), the nesting checked first, and the run
   rebuilt on [f]'s result only when that is another term. *)
let map_succ_run st depth c h x f =
  let b, j = succ_run st x 1 in
  C.check_depth (depth + j);
  let b' = f (depth + j) b in
  if b' == b then c else rebuild_succ st h j b'

(* The literal [c] unfolds to, if it is one: the kernel converts two terms of the same literal without
   arithmetic. *)
let rec literal_of st depth c =
  C.check_depth depth;
  if is_literal st depth c then Some c
  else
    match nat_form st st.nat depth c with
    | Some (Unfold b) ->
      C.tick st.ch 1;
      literal_of st (depth + 1) b
    | Some (Zero | Succ _ | Double _ | Op _ | Div _ | Rem _) | None -> None

(* The row of the operation [op] at the entry: every row of [op_specs] is one ([setup]). *)
let find_row st op = List.find (fun row -> row.spec.op = op) st.rows

(* The export's function of [row] without universes, as a term, and its [toN] lemma, kept per operation. *)
let rec lemma_of st row =
  match List.assoc_opt row.spec.op st.lemma_ops with
  | Some l -> l
  | None ->
    let g =
      List.find_map
        (fun c -> if mono_const st.ch c then Some (Constr.mkConstU (c, UVars.Instance.empty)) else None)
        row.op_consts.funs
    in
    let pred = match st.l with Some ls -> ls.pred | None -> None in
    let l =
      Option.bind g (fun g ->
          let prev = Option.bind row.spec.prev (fun op -> lemma_of st (find_row st op)) in
          Option.map
            (fun args -> (g, app (lib_term row.spec.to_n_lemma) args))
            (row.spec.lemma_args st.refs ~prev ~pred g))
    in
    st.lemma_ops <- (row.spec.op, l) :: st.lemma_ops;
    l

(* The literal of [v] in the importer's form ([large_literal] from [max_nat_int] on), so that the kernel compares
   it term for term with the importer's literals and with the predecessors it reduces them to. Its nodes are
   charged before they are built; [v] has at most [max_bits] bits. The entry's table keeps each literal built by its
   value: a literal asked for again costs a lookup and is the same term, so that the evaluation's memos (by physical
   identity) and [is_literal]'s answer for it are read again, instead of a fresh term of thousands of nodes being
   built and walked at each use. *)
let nat_lit st v =
  match C.table_find st.ch st.nat_lits v with
  | Some t -> t
  | None ->
    let nt = st.refs in
    let t =
      if Z.lt v max_nat_int then begin
        C.tick st.ch (Z.to_int v + 1);
        let succ = Constr.mkConstructU ((nt.nt_nat, 2), UVars.Instance.empty) in
        let rec succs k c = if k = 0 then c else succs (k - 1) (Constr.mkApp (succ, [| c |])) in
        succs (Z.to_int v) (nat_zero nt)
      end
      else begin
        C.tick st.ch (lit_succs v + (2 * Z.numbits v));
        large_literal nt.nt_nat (Constr.mkConstU (nt.nt_double, UVars.Instance.empty)) v
      end
    in
    C.table_add st.ch st.nat_lits v t;
    t

(* The declared type of the constant [k] (a theorem of Lean's library, without universes), its first binders
   instantiated by [args], then its next [n] hypotheses (independent ones) and its conclusion; [None] when it has
   not that shape. Its declaration read once, each binder and substitution charged. *)
let theorem_parts st depth k args n =
  match C.const_decl st.ch k with
  | Some cb when mono cb ->
    let rec inst ty = function
      | [] -> Some ty
      | a :: rest -> (
        C.tick st.ch 1;
        match Constr.kind ty with Constr.Prod (_, _, b) -> inst (C.subst1_ch st.ch depth a b) rest | _ -> None)
    in
    let rec hyps ty n acc =
      if n = 0 then Some (List.rev acc, ty)
      else begin
        C.tick st.ch 1;
        match Constr.kind ty with
        | Constr.Prod (_, h, b) when C.closed st.ch depth b ->
          hyps (C.subst1_ch st.ch depth Constr.mkProp b) (n - 1) (h :: acc)
        | _ -> None
      end
    in
    Option.bind (inst cb.Declarations.const_type args) (fun ty -> hyps ty n [])
  | Some _ | None -> None

(* The two sides of Lean's [LE.le Nat _ x y] or [LT.lt Nat _ x y]. *)
let rel_sides c =
  let _, args = Constr.decompose_app c in
  if Array.length args = 4 then Some (args.(2), args.(3)) else None

(* [e : P c] turned into a proof of [P t], [motive] = [P], where [c] (the form a Lean theorem states) and [t]
   (the form the pass reads, [Nat.div a b] for [HDiv.hDiv Nat Nat Nat _ a b]) apply their heads to the same
   last two arguments [a], [b]: [e] is cast along [bridge a b], [bridge] =
   [fun x y => (eq_refl (t x y) : c x y = t x y)]. The kernel checks that cast once on the two variables, where
   both sides stop at a match on a variable, and never compares [c] with [t] at literals: there it unfolds
   [Nat.div] first and computes on the unary [Nat] (the lemma [2^26 - 1 = Nat.div (2^32 - 1) 64] took more than
   120 s in its declaration). The proof, with the tree size of what it places besides [e] (paid before it builds:
   [motive], [c], [t], the abstracted [c] once and [t] twice, each at most the term's own tree, the last two
   arguments, and its fixed nodes; [e] is paid where it was built); [e] itself and 0 when [c] and [t] are the same
   term; [None] when the two terms do not have that shape. Each comparison, lift and copy charged. *)
let bridge st depth c t motive e =
  if C.equal st.ch depth c t then Some (e, 0)
  else
    let nt = st.refs in
    let hc, ac = Constr.decompose_app c and ht, at = Constr.decompose_app t in
    let nc = Array.length ac and n_t = Array.length at in
    if
      nc < 2 || n_t < 2
      || not (C.equal st.ch depth ac.(nc - 2) at.(n_t - 2) && C.equal st.ch depth ac.(nc - 1) at.(n_t - 1))
    then None
    else begin
      let mark = Check.mark st.ch in
      let fixed = paid_n st.ch (nc + n_t + 14) in
      let placed =
        fixed
        + paid_places st.ch depth
            [ Tree motive; Tree c; Tree t; Tree c; Tree t; Tree t; Tree ac.(nc - 2); Tree ac.(nc - 1) ]
      in
      let abs h args n =
        Constr.mkApp
          ( C.lift_ch st.ch depth 2 h,
            Array.append (Array.map (C.lift_ch st.ch depth 2) (Array.sub args 0 (n - 2))) [| r2; r1 |] )
      in
      let cx = abs hc ac nc and tx = abs ht at n_t in
      let nat = nat_type nt in
      let refl = Constr.mkConstructU ((nt.nt_eq, 1), eq_inst) in
      let body = Constr.mkCast (app refl [| nat; tx |], Constr.DEFAULTcast, eq_nat nt cx tx) in
      let lam n b = Constr.mkLambda (Context.nameR (Id.of_string n), nat, b) in
      Some
        ( Check.check_built "bridge" ~given:[ e ] (Check.charged_since st.ch mark)
            (app nt.nt_transport [| motive; c; t; app (lam "x" (lam "y" body)) [| ac.(nc - 2); ac.(nc - 1) |]; e |]),
          placed )
    end

(* [Nat_le_of_toN x y nx ny px py (eq_refl true)]: [x <= y] from the binary literals [nx], [ny] of their values and
   the certificates [px], [py], the kernel comparing the two literals with [N.leb]. *)
let le_of_toN st lr x y nx ny px py =
  app lr.lr_le_of_toN [| x; y; nx; ny; px; py; app st.refs.nt_refl [| lr.lr_bool; lr.lr_true |] |]

(* The nodes [le_of_toN] makes of its own: its application and [Nat_le_of_toN], and [eq_refl true]'s application,
   [eq_refl], [bool] and [true]. *)
let le_of_toN_nodes = 6

(* The nodes of its own of [fun_args]' [Hfg], at most: its two lambdas and their binder types, [refl_nat]'s
   application, [eq_refl] and [Nat], the application of [f] to the two variables (no node of its own when [f] is
   itself an application, the class function at its type arguments and instance) and the two variables. *)
let hfg_nodes = 10

(* The arguments [g], [h], [Hfg] and [Hg] that src/Lean.v's [toN_op_step] and [toN_fun] take after an operation's
   form [f] of the row [row] ([certify_steps]' [Op] step, [certify_mod]'s [+]): the export's function [g] and its
   [toN] lemma [hg] ([lemma_of]'s, which the caller reads first), the row's [N] function, and
   [Hfg = fun a b => eq_refl (f a b)], [f] lifted under its two binders, charged. *)
let fun_args st depth row f (g, hg) =
  let nt = st.refs in
  (g, lib_term row.spec.n_fun, lam2 nt (refl_nat nt (app (C.lift_ch st.ch depth 2 f) [| r2; r1 |])), hg)

(* The parts of Lean's [Nat.div_eq_of_lt_le k b a] ([thm]) that [certify_div] proves: the left side of its
   hypothesis [k * b ≤ a], the right side of [a < (k + 1) * b] and the form of [a / b] its conclusion states. *)
let div_statement st depth thm k a b =
  match theorem_parts st depth thm [ k; b; a ] 2 with
  | Some ([ lo_ty; hi_ty ], concl) -> (
    match (rel_sides lo_ty, rel_sides hi_ty, snd (Constr.decompose_app concl)) with
    | Some (x_lo, _), Some (_, z_hi), [| _; c; _ |] -> Some (x_lo, z_hi, c)
    | _ -> None)
  | Some _ | None -> None

(* The parts of Lean's [Nat.mod_add_div a b : a % b + b * (a / b) = a] ([thm]) that [certify_mod] proves: its [+] as
   the theorem applies it (the class function at its type arguments and instance, built charged), the right operand
   [s] = [b * (a / b)] and the form of [a % b] it states. *)
let mod_statement st depth thm a b =
  match theorem_parts st depth thm [ a; b ] 0 with
  | Some ([], concl) -> (
    match snd (Constr.decompose_app concl) with
    | [| _; lhs; _ |] ->
      let h, largs = Constr.decompose_app lhs in
      if Array.length largs <> 6 then None else Some (C.app_ch st.ch h (C.sub_ch st.ch largs 0 4), largs.(5), largs.(4))
    | _ -> None)
  | Some _ | None -> None

(* The parts of Lean's [Nat.two_pow_add_eq_or_of_lt i b hlt q : 2 ^ i * q + b = 2 ^ i * q ||| b] ([thm]) that
   [certify_or] proves, at [i], [b] and [q]: the right side [2 ^ i] of its hypothesis [b < 2 ^ i], its left side
   [s], its [|||] as it applies it (the class function at its type arguments and instance, built charged) and the
   first operand [p] = [2 ^ i * q] of that [|||]. Each binder and substitution charged. *)
let or_statement st depth thm i b q =
  match theorem_parts st depth thm [ i; b ] 1 with
  | Some ([ lt_ty ], rest) -> (
    C.tick st.ch 1;
    match (Constr.kind rest, rel_sides lt_ty) with
    | Constr.Prod (_, _, body), Some (_, z_hi) -> (
      match snd (Constr.decompose_app (C.subst1_ch st.ch depth q body)) with
      | [| _; lhs; rhs |] ->
        let h, rargs = Constr.decompose_app rhs in
        if Array.length rargs <> 6 then None
        else Some (z_hi, lhs, C.app_ch st.ch h (C.sub_ch st.ch rargs 0 4), rargs.(4))
      | _ -> None)
    | _ -> None)
  | Some _ | None -> None

(* The two arguments of [c] when it is the function [h] ([Nat.gcd], the head of the term a certificate is for)
   applied to two arguments. The head is compared charged ([C.equal]). *)
let gcd_app st depth h c =
  let ch, cargs = Constr.decompose_app c in
  if Array.length cargs = 2 && C.equal st.ch depth ch h then Some (cargs.(0), cargs.(1)) else None

(* The two sides of Lean's [Nat.gcd x y = z] ([thm] instantiated at [args], no hypothesis, [theorem_parts]): the two
   arguments of the [Nat.gcd] [h] on its left and the right side [z]. *)
let gcd_statement st depth thm args h =
  match theorem_parts st depth thm args 0 with
  | Some ([], concl) -> (
    match snd (Constr.decompose_app concl) with
    | [| _; lhs; rhs |] -> Option.map (fun (x, y) -> (x, y, rhs)) (gcd_app st depth h lhs)
    | _ -> None)
  | Some _ | None -> None

(* A table keyed by a value: [lit_cert]'s bindings of positive literals. *)
module Z_table = Hashtbl.Make (struct
  type t = Z.t

  let equal = Z.equal
  let hash = Z.hash
end)

(* [lit_cert]'s walk up a literal, after each of its nodes: the binding of the last term bound (the node's own, the
   one below for the literal's top, which no step names), the node's value, the binding of the positive literal of
   that value ([None] for 0), the steps so far, the last first (each its lemma and the bindings of the term below,
   of that term's value's literal and of its own value's), and their tree size with the starting [refl_n]'s. *)
type lit_walk = {
  lw_x : int;
  lw_u : Z.t;
  lw_p : int option;
  lw_steps : (Constr.t * int * int option * int option) list;
  lw_size : int;
}

(* The certificate [Logic.eq (toN t) w] of a literal [t] of the importer's form ([is_literal]) of value [v],
   [w] the binary literal of [v], as one term whose tree is linear in [t]'s nodes. [t]'s nodes are read from the
   term itself ([literal_fold]: [nat_form] charges nothing on such a literal), so that the certificate states [t] as
   it is, whatever its form ([Nat_succ] applied [r] times to a binary form, README "Natural number literals"):
   [Nat_zero] and then each [Nat_succ] or [Nat_double] below the top, with its own head, is let-bound once on the
   one below, and every positive literal the steps need is let-bound once on a smaller one ([xH], or [xO] or [xI]
   on its half); the chain of steps ([toN_succ_step], [toN_double_step], from [eq_refl N0] at [Nat_zero]) names
   them by de Bruijn index, so that no step places the rest of the literal; the top's own step states it. The walk
   down [t] is charged a step per node. The certificate's tree size is counted while the values of its bindings
   are built (a node or two each on an earlier binding), and charged before its steps and its chain of bindings
   are built; it is returned as its size. [None] when [t] is no such chain down to [Nat_zero] or its value is not
   [v]. *)
let lit_cert st depth t v =
  let nt = st.refs in
  let mark = Check.mark st.ch in
  match literal_fold st depth (fun acc c succ -> (fst (Constr.decompose_app c), succ) :: acc) [] t with
  | None -> None
  | Some (zero, ops) ->
    (* the tree size of a leaf: the node with its universe data *)
    let leaf c = 1 + C.universe_data c in
    let nat = nat_type nt in
    let s_nat = leaf nat and s_pos = leaf nt.nt_pos and s_npos = leaf nt.nt_npos and s_n0 = leaf nt.nt_n0 in
    let s_refl = leaf nt.nt_refl and s_n = leaf nt.nt_n in
    (* the bindings, the last (the innermost) first, the tree size of their values and types summed in [size]; a
       binding is named by its place, the first 1 *)
    let binds = ref [] and k = ref 0 and size = ref 0 in
    let bind name ty s_ty c s_c =
      binds := (name, ty, c) :: !binds;
      size := !size + 1 + s_c + s_ty;
      incr k;
      !k
    in
    let rel_at kk j = Constr.mkRel (kk - j + 1) in
    let pos = Z_table.create 64 in
    (* the binding of the positive literal of [u] > 0 *)
    let rec ensure_pos u =
      match Z_table.find_opt pos u with
      | Some j -> j
      | None ->
        let j =
          if Z.equal u Z.one then bind "p" nt.nt_pos s_pos nt.nt_xh (leaf nt.nt_xh)
          else
            let h = if Z.testbit u 0 then nt.nt_xi else nt.nt_xo in
            let i = ensure_pos (Z.shift_right u 1) in
            bind "p" nt.nt_pos s_pos (app h [| rel_at !k i |]) (2 + leaf h)
        in
        Z_table.add pos u j;
        j
    in
    let w_of u = if Z.sign u = 0 then None else Some (ensure_pos u) in
    let s_w = function None -> s_n0 | Some _ -> 2 + s_npos in
    (* the step at the node of head [h] after the walk [acc]: its term bound, but at the top *)
    let step top acc (h, succ) =
      let u = if succ then Z.succ acc.lw_u else Z.shift_left acc.lw_u 1 in
      let p = w_of u in
      let x = if top then acc.lw_x else bind "x" nat s_nat (app h [| rel_at !k acc.lw_x |]) (2 + leaf h) in
      let lemma = if succ then nt.nt_succ_step else nt.nt_double_step in
      {
        lw_x = x;
        lw_u = u;
        lw_p = p;
        lw_steps = (lemma, acc.lw_x, acc.lw_p, p) :: acc.lw_steps;
        lw_size = acc.lw_size + 3 + leaf lemma + s_w acc.lw_p + (2 * s_w p) + s_refl + s_n;
      }
    in
    (* [ops] from the node above [Nat_zero] to the top *)
    let rec up acc = function [] -> acc | [ op ] -> step true acc op | op :: ops -> up (step false acc op) ops in
    let walk =
      up
        {
          lw_x = bind "x" nat s_nat zero (leaf zero);
          lw_u = Z.zero;
          lw_p = None;
          lw_steps = [];
          lw_size = 1 + s_refl + s_n + s_n0;
        }
        ops
    in
    if not (Z.equal walk.lw_u v) then None
    else begin
      let n = !size + walk.lw_size in
      C.tick st.ch n;
      let kk = !k in
      let w = function None -> nt.nt_n0 | Some j -> app nt.nt_npos [| rel_at kk j |] in
      let proof =
        List.fold_left
          (fun prf (lemma, xm, pm, pw) -> app lemma [| rel_at kk xm; w pm; w pw; prf; refl_n nt (w pw) |])
          (refl_n nt nt.nt_n0) (List.rev walk.lw_steps)
      in
      Some
        ( Check.check_cert st.ch "lit_cert" mark n
            (List.fold_left
               (fun body (name, ty, c) -> Constr.mkLetIn (Context.nameR (Id.of_string name), c, ty, body))
               proof !binds),
          n )
    end

(* [refl_n w] where it is placed, [w] the binary literal of [v]: its application, [eq_refl] and [N] charged, [w] by
   its nodes; its tree size returned. *)
let refl_size st v =
  let fixed = paid_n st.ch 3 in
  fixed + paid_lit st.ch v

(* The certificate [refl_n w] of a term of value [v] whose [toN] the kernel computes (a literal below
   [small_literal], or [Nat_zero]), [w] the binary literal of [v]: checked, with its value and size. *)
let refl_cert st v w =
  let mark = Check.mark st.ch in
  let s = refl_size st v in
  Some (v, Check.check_cert st.ch "refl_cert" mark s (refl_n st.refs w), s)

(* The value [v] of [t] by the reader [r], a proof of [Logic.eq (toN t) w] for [w] the binary literal of [v], and
   the size of that proof; [None] when [t] has no value or an operation it needs has no [toN] lemma. Every step
   states its own term, so that the kernel only compares a term with itself, and checks each binary operation on
   literals. A proof built once is used again, its size counted again. The nesting is checked before the memo
   is read. [known] is [t]'s value when the caller has it: a literal's successor, double or unfolded term
   gets it from its parent's (v - 1, v / 2, v), so that a chain is valued once, from its top; computed again at
   each node, its suffixes, which evict one another from the reader's memo, would cost about [n * n] steps for
   a chain of [n] nodes. *)
let rec certify ?known st r depth t =
  C.check_depth depth;
  match memo_find st r.certs r.const_certs t with
  | C.Hit res ->
    (match res with Some (_, _, size) -> C.tick st.ch size | None -> ());
    res
  | C.Miss slot ->
    let res = certify_node ?known st r depth t in
    memo_add st r.certs r.const_certs t slot res;
    res

(* [certify] of a term its memo does not hold: of a literal of the importer's form, [refl_cert] below
   [small_literal] and [lit_cert] (one certificate linear in its nodes) from it on; else [certify_steps]. *)
and certify_node ?known st r depth t =
  match (match known with Some v -> Some v | None -> value st r depth t) with
  | None -> None
  | Some v -> (
    C.tick st.ch 1;
    let w = n_literal st.refs v in
    if not (is_literal st depth t) then certify_steps st r depth t v w
    else if Z.lt v small_literal then refl_cert st v w
    else match lit_cert st depth t v with Some (p, n) -> Some (v, p, n) | None -> certify_steps st r depth t v w)

(* The certificate of [t], of value [v] and binary literal [w], by the step of its form ([nat_form]) on the
   certificates of the terms it is made of. Each step pays the terms and literals it places, at each place, and the
   nodes it builds; its size is its proof's tree size, which a reuse of the proof pays again ([certify]'s memo
   hit). *)
and certify_steps st r depth t v w =
  let nt = st.refs in
  let sub m = certify st r (depth + 1) m in
  let step lemma m vm =
    Option.map
      (fun (vm, pm, sm) ->
        (* the application and the lemma; [m], [vm]'s literal, [w], and [refl_n w] *)
        let mark = Check.mark st.ch in
        let fixed = paid_n st.ch 2 in
        let refl = refl_size st v in
        let s = sm + fixed + paid_places st.ch depth [ Tree m; Lit vm; Lit v ] + refl in
        ( v,
          Check.check_cert st.ch "certify_steps" ~given:[ pm ] mark s
            (app lemma [| m; n_literal nt vm; w; pm; refl_n nt w |]),
          s ))
      (certify ~known:vm st r (depth + 1) m)
  in
  match nat_form st r depth t with
  | Some Zero -> refl_cert st v w
  | Some (Succ m) -> step nt.nt_succ_step m (Z.pred v)
  | Some (Double m) -> step nt.nt_double_step m (Z.shift_right v 1)
  | Some (Unfold b) ->
    Option.map
      (fun (_, pb, sb) ->
        (* the application and the lemma; [t], [b], [w]; [refl_nat t]: its application, [eq_refl], [Nat], [t] *)
        let mark = Check.mark st.ch in
        let fixed = paid_n st.ch 5 in
        let s = sb + fixed + paid_places st.ch depth [ Tree t; Tree b; Lit v; Tree t ] in
        ( v,
          Check.check_cert st.ch "certify_steps" ~given:[ pb ] mark s
            (app nt.nt_unfold_step [| t; b; w; refl_nat nt t; pb |]),
          s ))
      (certify ~known:v st r (depth + 1) b)
  | Some (Op (row, _, _)) when is_bit_op row.spec.op && not (bits_on st) -> None
  | Some (Op (row, _, args)) when row.spec.op = Lor -> (
    match r.div with
    | Some dv ->
      let a, b = operands args in
      certify_or st r dv depth t v a b
    | None -> None)
  | Some (Op (row, h, args)) when row.spec.op = Gcd -> (
    match r.div with
    | Some ({ gcd_thms = Some gt; _ } as dv) ->
      let a, b = operands args in
      certify_gcd st r dv gt depth t v h a b
    | Some _ | None -> None)
  | Some (Op (row, h, args)) -> (
    let f = op_fun h args and a, b = operands args in
    match (lemma_of st row, sub a, sub b) with
    | Some l, Some (va, pa, sa), Some (vb, pb, sb) ->
      (* the application, [op_step], [g] and [hn], and [hfg]'s own nodes ([hfg_nodes]); [f] twice (an argument and
         in [hfg]), [hg], [a], [b], the literals of [va], [vb] and [v], and [refl_n w] *)
      let mark = Check.mark st.ch in
      let fixed = paid_n st.ch (4 + hfg_nodes) in
      let g, hn, hfg, hg = fun_args st depth row f l in
      let refl = refl_size st v in
      let s =
        sa + sb + fixed
        + paid_places st.ch depth [ Tree f; Tree f; Tree hg; Tree a; Tree b; Lit va; Lit vb; Lit v ]
        + refl
      in
      Some
        ( v,
          Check.check_cert st.ch "certify_steps" ~given:[ pa; pb ] mark s
            (app nt.nt_op_step [| f; g; hn; hfg; hg; a; b; n_literal nt va; n_literal nt vb; w; pa; pb; refl_n nt w |]),
          s )
    | _ -> None)
  | Some (Div (dv, args)) ->
    let a, b = operands args in
    certify_div st r dv depth t v a b
  | Some (Rem (dv, args)) ->
    let a, b = operands args in
    certify_mod st r dv depth t v a b
  | None -> None

(* [t] = [a / b] of value [v] = [q], [b] positive: Lean's [Nat.div_eq_of_lt_le q b a lo hi : a / b = q] with
   [lo : q * b ≤ a] and [hi : a < (q + 1) * b] proved by [Nat_le_of_toN] from the binary values, which the
   kernel compares with [N.leb]; then [toN_of_eq]. Each binary literal it builds is charged by its nodes before it
   is built. [None] when the theorem is not declared, or not of that shape. *)
and certify_div st r dv depth t v a b =
  let sub = certify st r (depth + 1) in
  match (dv.div_thms, sub a, sub b) with
  | thm :: _, Some (va, pa, sa), Some (vb, _, _) when Z.sign vb > 0 -> (
    let k = nat_lit st v in
    match div_statement st depth thm k a b with
    | None -> None
    | Some (x_lo, z_hi, c) -> (
      match (sub x_lo, sub k, sub z_hi) with
      | Some (vx, px, sx), Some (_, pk, sk), Some (vz, pz, sz) -> (
        (* Every place below paid before it is built: the terms by their tree sizes, the binary literals by their
           nodes, the nodes this function builds by a fixed count; the size returned is at least the proof's tree
           size. [pa] is placed twice, in [lo] and in [pa1]: its size is paid again at [pa1]'s place and counted
           twice. *)
        let nt = st.refs and lr = dv.div_lr in
        let mark = Check.mark st.ch in
        (* the motive (7 nodes with [eq]'s universe, and [k]); [lo] ([le_of_toN]'s, [x_lo], [a], two literals); [pa1]
           (5, [a], [va]'s literal, [va + 1]'s twice, and [pa] again); [hi] ([le_of_toN]'s and [nat_succ]'s 2, [a],
           [z_hi], two literals); [e] (2, [k], [b], [a]); the result (2, [t], [k], [v]'s literal): 30 nodes; and 3
           more that pay for no node, kept because the step pins were measured with them *)
        let fixed = paid_n st.ch (7 + le_of_toN_nodes + 5 + (le_of_toN_nodes + 2) + 2 + 2 + 3) in
        let again = paid_n st.ch sa in
        let placed =
          fixed + again
          + paid_places st.ch depth
              [ Tree k; Tree x_lo; Tree a; Lit vx; Lit va; Tree a; Lit va; Lit (Z.succ va); Lit (Z.succ va); Tree a;
                Tree z_hi; Lit (Z.succ va); Lit vz; Tree k; Tree b; Tree a; Tree t; Tree k; Lit v ]
        in
        let motive = Constr.mkLambda (Context.nameR (Id.of_string "z"), nat_type nt, eq_nat nt r1 k) in
        let nvx = n_literal nt vx and nva = n_literal nt va and nva1 = n_literal nt (Z.succ va)
        and nvz = n_literal nt vz in
        let lo = le_of_toN st lr x_lo a nvx nva px pa in
        let pa1 = app nt.nt_succ_step [| a; nva; nva1; pa; refl_n nt nva1 |] in
        let hi = le_of_toN st lr (nat_succ nt a) z_hi nva1 nvz pa1 pz in
        let e = app (Constr.mkConstU (thm, UVars.Instance.empty)) [| k; b; a; lo; hi |] in
        match bridge st depth c t motive e with
        | Some (e, sbr) ->
          let s = sa + sx + sk + sz + placed + sbr in
          Some
            ( v,
              Check.check_cert st.ch "certify_div" ~given:[ pa; px; pk; pz ] mark s
                (app lr.lr_of_eq [| t; k; n_literal nt v; e; pk |]),
              s )
        | None -> None)
      | _ -> None))
  | _ -> None

(* [t] = [a % b] of value [v] = [r], [b] positive: Lean's [Nat.mod_add_div a b : a % b + b * (a / b) = a] ([thm]),
   the value [vs] of [s] = [b * (a / b)] certified (its quotient [q] through [certify_div], so [q * b ≤ a <
   (q + 1) * b]), then [toN_of_add_eq] with the theorem's [+] ([toN_fun] to the export's [Nat.add] and its
   [toN_add], [fun_args]): [r = a - s], the kernel computing [N.sub] on the binary literals; the theorem's [a % b]
   read as [t] along [bridge]. Each binary literal it builds is charged by its nodes before it is built. [None] when
   the theorem is not declared or not of that shape ([mod_statement]), when the export's [Nat.add] has no [toN]
   lemma ([lemma_of]), and when [b] is 0 or [a], [b] or [s] has no certificate. *)
and certify_mod st r dv depth t v a b =
  let sub = certify st r (depth + 1) in
  let add = let row = find_row st Add in Option.map (fun l -> (row, l)) (lemma_of st row) in
  match (dv.mod_thms, add, sub a, sub b) with
  | thm :: _, Some (row, ((_, hg) as l)), Some (va, pa, sa), Some (vb, _, _) when Z.sign vb > 0 -> (
    match mod_statement st depth thm a b with
    | None -> None
    | Some (f_add, s, c) -> (
      match sub s with
      | None -> None
      | Some (vs, ps, ss) -> (
        let nt = st.refs and lr = dv.div_lr in
        let mark = Check.mark st.ch in
        (* [hfg] ([hfg_nodes], counting the application node [f_add] does not add: 9 built; and [f_add]); [hadd] (4:
           its application, [toN_fun], [g] and [hn]; [f_add], [hg]); [e] (2, [a], [b]); the motive (7, [f_add] applied
           to [Rel 1] and [s] being one application; [f_add], [s], [a]); the result (2, [f_add], [t], [s], [a], three
           literals, [refl_n] (3 and [v]'s literal)): 28 nodes counted, 27 built; and 6 more that pay for no node,
           kept because the step pins were measured with them *)
        let fixed = paid_n st.ch (hfg_nodes + 4 + 2 + 7 + 2 + 3 + 6) in
        let placed =
          fixed
          + paid_places st.ch depth
              [ Tree f_add; Tree f_add; Tree hg; Tree a; Tree b; Tree f_add; Tree s; Tree a; Tree f_add; Tree t;
                Tree s; Tree a; Lit vs; Lit va; Lit v; Lit v ]
        in
        let g, hn, hfg, hg = fun_args st depth row f_add l in
        let hadd = app lr.lr_fun [| f_add; g; hn; hfg; hg |] in
        let e = app (Constr.mkConstU (thm, UVars.Instance.empty)) [| a; b |] in
        let motive =
          Constr.mkLambda (Context.nameR (Id.of_string "z"), nat_type nt, eq_nat nt (app f_add [| r1; s |]) a)
        in
        match bridge st depth c t motive e with
        | None -> None
        | Some (e, sbr) ->
          let nv = n_literal nt v in
          let size = sa + ss + placed + sbr in
          Some
            ( v,
              Check.check_cert st.ch "certify_mod" ~given:[ pa; ps ] mark size
                (app lr.lr_of_add_eq
                   [| f_add; hadd; t; s; a; n_literal nt vs; n_literal nt va; nv; ps; pa; e; refl_n nt nv |]),
              size ))))
  | _ -> None

(* [t] = [a ||| b] of value [v], a split ([or_split]: [b < 2 ^ i] for [i] the bits of [b]'s value [vb], and [a]'s
   value [va] = [2 ^ i * q]): Lean's [Nat.two_pow_add_eq_or_of_lt i b hlt q : s = p ||| b] ([s] = [p + b], [p] =
   [2 ^ i * q]) with [hlt : b < 2 ^ i] proved by [Nat_le_of_toN] from the binary values, which the kernel compares
   with [N.leb]; [p = a] by [Nat_eq_of_toN] from their certificates, and [sprop_transport] along it to [s = a ||| b];
   the theorem's [|||] read as [t] along [bridge]; that equation turned ([sprop_transport] from [eq_refl s]); then
   [toN_of_eq] with the certificate of [s], the kernel computing [N.add] in it. [i] and [q] are literals of the
   importer's form ([nat_lit]). Each binary literal it builds is charged by its nodes before it is built. [None]
   when the theorem is not declared or not of that shape ([or_statement]), when [a ||| b] is no split, and when
   [a], [b], [2 ^ i], [p] or [s] has no certificate or another value than the split gives. *)
and certify_or st r dv depth t v a b =
  let sub = certify st r (depth + 1) in
  match (dv.or_thms, sub a, sub b) with
  | thm :: _, Some (va, pa, sa), Some (vb, pb, sb) when or_split va vb -> (
    let bits = Z.numbits vb in
    let ki = nat_lit st (Z.of_int bits) and kq = nat_lit st (Z.shift_right va bits) in
    match or_statement st depth thm ki b kq with
    | None -> None
    | Some (z_hi, s, f_or, p) -> (
      match (sub z_hi, sub p, sub s) with
      | Some (vz, pz, sz), Some (vp, pp, sp), Some (vs, ps, ss) when Z.equal vp va && Z.equal vs v -> (
        let nt = st.refs and lr = dv.div_lr in
        let mark = Check.mark st.ch in
        (* [pb1] (5: its application, [toN_succ_step] and [refl_n]'s 3; [b], [vb]'s literal, [vb + 1]'s twice);
           [hlt] ([le_of_toN]'s and [nat_succ]'s 2; [b], [2 ^ i], two literals); [e] (2; [i], [b], [q]); [epa] (2;
           [p], [a], [va]'s literal); its motive (7 with [eq]'s level and the variable; [s], the [|||], [b]); [ea]
           (2; [p], [a]); the turn (2, its motive's 7 and [eq_refl s]'s 4; [s] in the motive, [s], [t], [s] in
           [eq_refl]); the result (2; [t], [s], [v]'s literal): 41 nodes *)
        let fixed = paid_n st.ch (5 + le_of_toN_nodes + 2 + 2 + 2 + 7 + 2 + 2 + 7 + 4 + 2) in
        let placed =
          fixed
          + paid_places st.ch depth
              [ Tree b; Lit vb; Lit (Z.succ vb); Lit (Z.succ vb); Tree b; Tree z_hi; Lit (Z.succ vb); Lit vz; Tree ki;
                Tree b; Tree kq; Tree p; Tree a; Lit va; Tree s; Tree f_or; Tree b; Tree p; Tree a; Tree s; Tree s;
                Tree t; Tree s; Tree t; Tree s; Lit v ]
        in
        let nat = nat_type nt in
        let refl = Constr.mkConstructU ((nt.nt_eq, 1), eq_inst) in
        let lam body = Constr.mkLambda (Context.nameR (Id.of_string "z"), nat, body) in
        let nvb1 = n_literal nt (Z.succ vb) in
        let pb1 = app nt.nt_succ_step [| b; n_literal nt vb; nvb1; pb; refl_n nt nvb1 |] in
        let hlt = le_of_toN st lr (nat_succ nt b) z_hi nvb1 (n_literal nt vz) pb1 pz in
        let e = app (Constr.mkConstU (thm, UVars.Instance.empty)) [| ki; b; hlt; kq |] in
        let epa = app nt.nt_nat_eq [| p; a; n_literal nt va; pp; pa |] in
        let ea = app nt.nt_transport [| lam (eq_nat nt s (app f_or [| r1; b |])); p; a; epa; e |] in
        match bridge st depth (app f_or [| a; b |]) t (lam (eq_nat nt s r1)) ea with
        | None -> None
        | Some (et, sbr) ->
          let turned = app nt.nt_transport [| lam (eq_nat nt r1 s); s; t; et; app refl [| nat; s |] |] in
          let size = sa + sb + sz + sp + ss + placed + sbr in
          Some
            ( v,
              Check.check_cert st.ch "certify_or" ~given:[ pa; pb; pz; pp; ps ] mark size
                (app lr.lr_of_eq [| t; s; n_literal nt v; turned; ps |]),
              size ))
      | _ -> None))
  | _ -> None

(* [t] = [Nat.gcd a b] of value [v], [h] the export's function, by the theorems of the [Gcd] row ([gt]): an operand
   of value 0 ends the chain ([certify_gcd_zero]), and two positive operands take one Euclid round
   ([certify_gcd_round]); each ends in [toN_of_eq]. [None] when an operand has no value or a certificate it needs
   is none. *)
and certify_gcd st r dv gt depth t v h a b =
  match (value st r (depth + 1) a, value st r (depth + 1) b) with
  | Some va, Some vb ->
    if Z.sign va = 0 || Z.sign vb = 0 then
      certify_gcd_zero st r dv gt depth t v h ~left:(Z.sign va = 0) a b
    else certify_gcd_round st r dv gt depth t v h ~va a b
  | _ -> None

(* [t] = [Nat.gcd a b], the zero side [a] ([left]: Lean's [Nat.gcd_zero_left b : gcd 0 b = b]) or [b]
   ([Nat.gcd_zero_right a : gcd a 0 = a]), the other side [o] of value [v]: [toN_of_eq t o w E (certificate of o)],
   [E] the theorem's instance at [o], [None] when that instance is not [gcd z0 o = o] (or [gcd o z0 = o]), its
   operand and its right side compared charged ([C.equal]), and [None] too when the theorem's own zero [z0] is of
   no value 0: the gate refuses a theorem declared under the name with another zero first ([gcd_gate]: the row is
   then off, and its line says why), so this guard fires for no export the gate passed; it stays as the last line,
   each form certifying [z0], so that such a theorem is never left to the kernel, which would decide it by
   unfolding [Nat.gcd], the work this row exists to avoid. When the zero side is [Nat_zero] itself, the kernel
   converts the theorem's [OfNat.ofNat Nat 0 _] to it when it checks [E]'s type; else [E] is cast along [z0 = zero]
   ([Nat_eq_of_toN], [z0] the theorem's own zero, both certified of value 0), the motive [fun z => gcd z o = o] (or
   [gcd o z = o]), so that the kernel never converts an operation of the zero side. Every place paid before it is
   built; the nodes of its own: 4 for the direct form (the applications of [toN_of_eq] and of the theorem, with
   their constants), 16 for the cast (those, the applications of [sprop_transport] and [Nat_eq_of_toN] with their
   constants, and the motive's 8: its lambda, binder type, [eq]'s application, [eq] and its level, [Nat], the
   application of [gcd] and the variable). *)
and certify_gcd_zero st r dv gt depth t v h ~left a b =
  let nt = st.refs and lr = dv.div_lr in
  let sub = certify st r (depth + 1) in
  let zero, other, thm = if left then (a, b, gt.gcd_zero_left) else (b, a, gt.gcd_zero_right) in
  match (sub other, gcd_statement st depth thm [ other ] h) with
  | Some (vo, po, so), Some (l0, l1, rhs)
    when Z.equal vo v && C.equal st.ch depth (if left then l1 else l0) other && C.equal st.ch depth rhs other -> (
    let z0 = if left then l0 else l1 in
    let thm_at () = app (Constr.mkConstU (thm, UVars.Instance.empty)) [| other |] in
    match (nat_form st r depth zero, sub z0) with
    | Some Zero, Some (vz0, _, _) when Z.sign vz0 = 0 ->
      let mark = Check.mark st.ch in
      let fixed = paid_n st.ch 4 in
      let s = so + fixed + paid_places st.ch depth [ Tree t; Tree other; Lit v; Tree other ] in
      let e = thm_at () in
      Some
        ( v,
          Check.check_cert st.ch "certify_gcd" ~given:[ po ] mark s
            (app lr.lr_of_eq [| t; other; n_literal nt v; e; po |]),
          s )
    | _ -> (
      match (sub zero, sub z0) with
      | Some (vz, pz, sz), Some (vz0, pz0, sz0) when Z.sign vz = 0 && Z.sign vz0 = 0 ->
        let mark = Check.mark st.ch in
        let fixed = paid_n st.ch 16 in
        let s =
          so + sz + sz0 + fixed
          + paid_places st.ch depth
              [ Tree t; Tree other; Lit v; Tree z0; Tree zero; Tree h; Tree other; Tree other; Tree z0; Tree zero;
                Lit Z.zero; Tree other ]
        in
        let e = thm_at () in
        let epa = app nt.nt_nat_eq [| z0; zero; n_literal nt Z.zero; pz0; pz |] in
        let gcd_at z = app h (if left then [| z; other |] else [| other; z |]) in
        let motive = Constr.mkLambda (Context.nameR (Id.of_string "z"), nat_type nt, eq_nat nt (gcd_at r1) other) in
        let cast = app nt.nt_transport [| motive; z0; zero; epa; e |] in
        Some
          ( v,
            Check.check_cert st.ch "certify_gcd" ~given:[ po; pz; pz0 ] mark s
              (app lr.lr_of_eq [| t; other; n_literal nt v; cast; po |]),
            s )
      | _ -> None))
  | _ -> None

(* [t] = [Nat.gcd a b], both operands positive of values [va] and [vb], [m] the [b % a] of Lean's
   [Nat.gcd_rec a b : gcd a b = gcd (b % a) a] ([gcd_statement]): [m] certified ([certify_mod]) of value [vm],
   which must be below [va], since the round of Lean's theorem is [b % a < a] and the rounds of a theorem declared
   under that name must end. The gate refuses a theorem of another statement first ([gcd_gate]: the row is then off,
   and its line says why), so this guard fires for no export the gate passed; it stays as the last line: a theorem
   that does not decrease (the statement of [Nat.gcd_comm], for one) answers [None] here, where it would otherwise
   turn rounds until the pass reaches [C.max_depth] and stop the whole entry. Then [m = rlit] ([Nat_eq_of_toN],
   [rlit] the importer's literal of [vm]), the theorem cast along it ([sprop_transport], the motive
   [fun z => t = gcd z a]) to [t = gcd rlit a], so that the terms of the next round do not grow, and [toN_of_eq]
   with the certificate of [gcd rlit a] (the same function, one round on). 16 nodes of its own: the applications of
   [toN_of_eq], [sprop_transport], [Nat_eq_of_toN] and the theorem with their constants (8), and the motive's 8. *)
and certify_gcd_round st r dv gt depth t v h ~va a b =
  let nt = st.refs and lr = dv.div_lr in
  match gcd_statement st depth gt.gcd_rec [ a; b ] h with
  | Some (l0, l1, rhs) when C.equal st.ch depth l0 a && C.equal st.ch depth l1 b -> (
    match gcd_app st depth h rhs with
    | Some (m, a') when C.equal st.ch depth a' a -> (
      match certify st r (depth + 1) m with
      | Some (vm, pm, sm) when Z.lt vm va -> (
        let rlit = nat_lit st vm in
        match certify ~known:vm st r (depth + 1) rlit with
        | Some (_, prl, srl) -> (
          let t' = C.app_ch st.ch h [| rlit; a |] in
          match certify st r (depth + 1) t' with
          | Some (vn, pn, sn) when Z.equal vn v ->
            let mark = Check.mark st.ch in
            let fixed = paid_n st.ch 16 in
            let s =
              sm + srl + sn + fixed
              + paid_places st.ch depth
                  [ Tree a; Tree b; Tree m; Tree rlit; Lit vm; Tree t; Tree h; Tree a; Tree m; Tree rlit; Tree t;
                    Tree t'; Lit v ]
            in
            let e1 = app (Constr.mkConstU (gt.gcd_rec, UVars.Instance.empty)) [| a; b |] in
            let eq_m = app nt.nt_nat_eq [| m; rlit; n_literal nt vm; pm; prl |] in
            let motive =
              Constr.mkLambda (Context.nameR (Id.of_string "z"), nat_type nt, eq_nat nt t (app h [| r1; a |]))
            in
            let cast = app nt.nt_transport [| motive; m; rlit; eq_m; e1 |] in
            Some
              ( v,
                Check.check_cert st.ch "certify_gcd" ~given:[ pm; prl; pn ] mark s
                  (app lr.lr_of_eq [| t; t'; n_literal nt v; cast; pn |]),
                s )
          | Some _ | None -> None)
        | None -> None)
      | Some _ | None -> None)
    | Some _ | None -> None)
  | Some _ | None -> None

(* The generated lemmas keyed by their exact equality statements. The cache lasts as long as the Rocq file
   (document) that runs the imports. *)
type equality_cache = ((Constr.t * Univ.Level.t * Constr.t * Constr.t) * Constant.t) list ref

let lemma_cache : equality_cache = Summary.ref ~name:"lean-nat-eq-lemmas" []

(* The lemmas the relevant pass declares ([relevant_pass]), kept apart: that pass reads [lemma_cache] first and
   this one second, and writes this one only, so that [lemma_cache] holds the cells it holds without relevant casts
   and a later entry's SProp pass costs and names what it would without them. Like [lemma_cache], a [Summary.ref]:
   when an entry is refused, its cells go with the constants the entry declared. *)
let rel_lemma_cache : equality_cache = Summary.ref ~name:"lean-rel-eq-lemmas" []

(* The start of a line about the generated lemma [id : x = y], ["the generated lemma <id> : <x> = <y>"], with the
   statement only when it is small enough to print; and whether it holds the statement. *)
let lemma_line id x y =
  let lemma = Pp.(str "the generated lemma " ++ Id.print id) in
  if C.printable [ x; y ] then
    let env = Global.env () in
    let pr = Printer.pr_constr_env env (Evd.from_env env) in
    (Pp.(lemma ++ str " : " ++ pr x ++ str " = " ++ pr y), true)
  else (lemma, false)

(* The line about a generated lemma [id : x = y] the kernel refuses with [e]: the statement only when it is
   small enough to print, and the kernel's error only when the proof is too. *)
let refused_lemma_msg id x y proof e =
  match lemma_line id x y with
  | lemma, true ->
    Pp.(
      lemma ++ str " is refused by the kernel"
      ++ (if C.printable [ proof ] then str ": " ++ CErrors.print e
          else str " (its proof has more than " ++ int C.print_bound ++ str " nodes: the kernel's error is not printed)"))
  | lemma, false ->
    Pp.(
      lemma ++ str " is refused by the kernel (its statement has more than " ++ int C.print_bound
      ++ str " nodes and is not printed)")

(* The kernel refused a lemma the pass generated: the argument whose transport generated it (its hole's lemma, or
   a sub-lemma generated while its holes are found) keeps Lean's term ([transport_arg_in]). No refusal is
   remembered: a later argument generates its lemmas again. *)
exception Refused

(* The statement [x = y] at [ty] of level [level] of a generated lemma (src/Lean.v's [eq@{level}]). *)
let lemma_statement nt ty level x y = app (Constr.mkIndU (nt.nt_eq, inst1 level)) [| ty; x; y |]

(* The statement [x = y] at Nat of a lemma ([nat_lemma], and a Nat or a Fin hole's lemma, [hole_lemma]): its own
   four nodes ([eq]'s application, [eq] at its level, [Nat]) charged and, with the option on, checked as [builder]'s
   ([Check.check_built]); [lemma_terms_ok] pays [x] and [y]. *)
let nat_statement st builder x y =
  let mark = Check.mark st.ch in
  C.tick st.ch 4;
  if Check.enabled () then
    ignore
      (Check.check_built builder ~given:[ x; y ] (Check.charged_since st.ch mark)
         (lemma_statement st.refs (nat_type st.refs) Univ.Level.set x y))

(* The line about a generated lemma [id : x = y] whose Rocq id is already declared in the module: the statement
   only when it is small enough to print. *)
let taken_lemma_msg id x y =
  Pp.(fst (lemma_line id x y) ++ str " is refused: its Rocq id is already declared in this module")

(* Declare [proof] as the lemma [x = y] at the type [ty] of level [level] (src/Lean.v's [eq@{level}]), named
   [<entry>__nat_eq_<k>] for the SProp pass and [<entry>__rel_eq_<k>] for the relevant pass ([LeanName.lemma_id],
   README, "Rocq ids", item 5), [k] counted by that pass's own state, and keep it in [cache] for a later place with
   the same statement: the SProp pass's lemmas in [lemma_cache], the relevant pass's in [rel_lemma_cache]. No name
   of one pass is a name of the other, so the SProp pass's names and steps are those it has without relevant
   casts. A lemma whose id is already declared in the module (the check charged one step), that the kernel refuses,
   or whose check by the kernel overflows the stack, is logged, and [Refused] raised: the import never renames. *)
let declare_lemma st pass cache ty level x y proof =
  let nt = st.refs in
  let lemma_ty = lemma_statement nt ty level x y in
  st.next <- st.next + 1;
  let id = LeanName.lemma_id st.entry pass st.next in
  C.tick st.ch 1;
  if Global.exists_objlabel id then begin
    st.ctx.log (taken_lemma_msg id x y);
    raise Refused
  end;
  match st.ctx.declare id lemma_ty proof with
  | GlobRef.ConstRef c ->
    cache := ((ty, level, x, y), c) :: !cache;
    c
  | GlobRef.VarRef _ | GlobRef.IndRef _ | GlobRef.ConstructRef _ -> assert false
  | exception e when CErrors.noncritical e ->
    st.ctx.log (refused_lemma_msg id x y proof e);
    raise Refused
  | exception Stack_overflow ->
    (* the kernel's check overflows the stack (literal arithmetic's lemma at [BitVec 32] for [BitVec.ofNat 32 k %
       BitVec.ofNat 32 32] did, before the Fin case read that pair): a refusal, so that the argument keeps Lean's
       term (condition (e)) and the entry goes on; the line says why, whatever the lemma's size *)
    st.ctx.log
      Pp.(str "the generated lemma " ++ Id.print id ++ str " is refused by the kernel: its check overflows the stack");
    raise Refused

(* Compare a requested equality's carrier and level without conversion. *)
let same_carrier st depth ty level ty' level' =
  C.tick st.ch 1;
  Univ.Level.equal level level' && C.equal st.ch depth ty ty'

(* The lemma of [cache] for this exact statement, each entry looked at charged. *)
let find_cached st depth cache ty level x y =
  let rec find = function
    | [] -> None
    | ((ty', level', x', y'), c) :: rest ->
      C.tick st.ch 1;
      if C.equal st.ch depth x x' && C.equal st.ch depth y y'
         && same_carrier st depth ty level ty' level'
      then Some c
      else find rest
  in
  find !cache

(* Whether [x] and [y] are closed and use only declared universes; Rocq's walk of both for their universes is
   paid first. *)
let lemma_terms_ok st depth x y =
  C.closed st.ch depth x && C.closed st.ch depth y
  &&
  (C.pay st.ch (C.add_size (C.size st.ch depth x) (C.size st.ch depth y));
   let levels = Vars.universes_of_constr ~init:(Vars.universes_of_constr x) y in
   Result.is_ok (UGraph.check_declared_universes (Global.universes ()) levels))

(* The lemma [x = y] at [ty] of level [level] for two closed terms, at the nesting [depth] of the place that needs
   it: the file's cached one, or one declared on first use with the proof [proof ()]; [None] when the terms do
   not pass [lemma_terms_ok] or [proof ()] is [None]; [Refused] when the kernel refuses it. The relevant pass
   ([Rel_cast]) reads [lemma_cache], then [rel_lemma_cache], and declares into [rel_lemma_cache] only. *)
let eq_lemma_at st depth ty level x y proof =
  let rel = in_relevant_pass st in
  match find_cached st depth lemma_cache ty level x y with
  | Some c -> Some c
  | None -> (
    match if rel then find_cached st depth rel_lemma_cache ty level x y else None with
    | Some c -> Some c
    | None -> (
      if not (lemma_terms_ok st depth x y) then None
      else
        match proof () with
        | Some p when rel -> Some (declare_lemma st `Rel rel_lemma_cache ty level x y p)
        | Some p -> Some (declare_lemma st `Nat lemma_cache ty level x y p)
        | None -> None))

(* The same at Nat. *)
let eq_lemma st depth x y proof = eq_lemma_at st depth (nat_type st.refs) Univ.Level.set x y proof

(* The proof of [x = y] for two closed Nat terms of equal value by the reader [r]: through Rocq's binary [N]. *)
let nat_eq_proof st r depth x y () =
  match (certify st r depth x, certify st r depth y) with
  | Some (vx, cx, _), Some (vy, cy, _) when Z.equal vx vy ->
    (* two nodes, [x], [y] and the literal paid at their places (the certificates where they were built) *)
    let mark = Check.mark st.ch in
    C.tick st.ch 2;
    ignore (paid_places st.ch depth [ Tree x; Tree y; Lit vx ]);
    Some
      (Check.check_built "nat_eq_proof" ~given:[ cx; cy ] (Check.charged_since st.ch mark)
         (app st.refs.nt_nat_eq [| x; y; n_literal st.refs vx; cx; cy |]))
  | _ -> None

(* The lemma [x = y] at Nat by the reader [r]'s certificates, as a term: its statement charged ([nat_statement]),
   and the lemma's constant, a node with no universe, charged when it is returned and, with the option on, checked
   as [nat_lemma]'s ([Check.check_built]), so that a builder that places it pays nothing for it ([ec_proof],
   [decide_lemma], [dvd_proof]). *)
let nat_lemma st r depth x y =
  nat_statement st "nat_lemma (its statement)" x y;
  Option.map
    (fun c ->
      let mark = Check.mark st.ch in
      C.tick st.ch 1;
      Check.check_built "nat_lemma" (Check.charged_since st.ch mark) (Constr.mkConstU (c, UVars.Instance.empty)))
    (eq_lemma st depth x y (nat_eq_proof st r depth x y))

(* The unary literal [Nat_succ^v Nat_zero] of [v], a value below [fin_ceiling]: its [v] steps charged before
   its [v] nodes are built. *)
let nat_unary st v =
  let nt = st.refs in
  let n = Z.to_int v in
  C.tick st.ch n;
  let succ = Constr.mkConstructU ((nt.nt_nat, 2), UVars.Instance.empty) in
  let rec go k acc = if k = 0 then acc else go (k - 1) (Constr.mkApp (succ, [| acc |])) in
  go n (nat_zero nt)

(* The proof of [x = y] for the Nat values [x] and [y], of value [v], of the [Fin] at the bottom of two closed
   terms (see [fin_hole]): through the unary literal [l] of [v], [sprop_transport (fun n => x = n) l y
   (eq_refl l) (eq_refl x)], so that the kernel converts each of [x] and [y] with [l] on its own, computing it on
   the unary [Nat]. Two such terms converted with each other ([(224 : UInt8) &&& 128] against [128]) can take
   the kernel's lazy conversion through a far longer path. [x] and [y] are shared, not copied, and [x], closed,
   needs no lift under [n]. Its seventeen nodes of its own ([sprop_transport]'s application and constant; the
   motive's binder, its type, its body's [eq] application, [eq] at its level, [Nat] and [Rel 1]; each [eq_refl]'s
   application, constructor at its level and [Nat]) are charged, and [l] twice, [x] twice and [y] paid at their
   places, before they are placed (README, "Lean Transport Step Budget"). *)
let fin_eq_proof st depth x y v () =
  let nt = st.refs in
  let mark = Check.mark st.ch in
  let l = nat_unary st v in
  C.tick st.ch 17;
  ignore (paid_places st.ch depth [ Tree l; Tree l; Tree x; Tree x; Tree y ]);
  let refl = Constr.mkConstructU ((nt.nt_eq, 1), eq_inst) in
  Some
    (Check.check_built "fin_eq_proof" (Check.charged_since st.ch mark)
       (app nt.nt_transport
          [| lam1 nt (eq_nat nt x r1); l; y; app refl [| nat_type nt; l |]; app refl [| nat_type nt; x |] |]))

(* A closed term reduced to a [Fin] (src/Lean.v's, Lean's [Fin] predeclared) through records of one field
   each ([UInt32.ofBitVec], [BitVec.ofFin]): those constructors with their arguments but the last, outermost
   first, and the [Fin_mk] constructor with its bound, value and proof. *)
type fin_side = {
  spine : (Constr.t * Constr.t array) list;
  fin_mk : Constr.t;
  bound : Constr.t;
  fval : Constr.t;
  fprf : Constr.t;
}

(* The parts of a cast of the relevant path ([transport_rel_in]): [rhead rmotive rx ry re rlam prf], [rhead] being
   [rel_transport@{u}] and [rlam] the lambda [fun hz => t] around the cast term [t]. *)
type rel_parts = { rhead : Constr.t; rmotive : Constr.t; rx : Constr.t; ry : Constr.t; re : Constr.t; rlam : Constr.t }

(* How the lemma of a [Fin_hole]'s two values is proved: by the Fin reader, which read their one value ([Read]:
   [fin_eq_proof], the kernel computing each side on the unary [Nat]), or by literal arithmetic's proof of the two
   values at Nat ([Evaluated]: [ec_hole], for two values the Fin reader does not read). *)
type fin_proof = Read of Z.t | Evaluated of Constr.t

(* A place of an argument's type [a] and its expected type [d]: two closed Nat terms of equal value ([Nat_hole]),
   two closed terms that reduce to the same constructors down to a [Fin] whose values are closed Nat terms that
   [fby] proves equal ([Fin_hole]), (literal arithmetic, [ec_hole]) two closed terms of the closed type [vty], of
   level [vlevel], that the evaluation proves equal by [vproof], cast by [vcast] ([sprop_transport_any] at
   [vlevel]) ([Val_hole]), or a cast of the relevant path against the very term it casts ([Rel_hole]: [ra] in [a],
   [rd] in [d], the cast on [a]'s side when [on_a], its parts [parts]); a [Rel_hole] is cast together with the
   [Fin_hole] of its values ([rel_masters]). *)
type hole =
  | Nat_hole of Constr.t * Constr.t
  | Fin_hole of { fa : Constr.t; fd : Constr.t; sa : fin_side; sd : fin_side; fby : fin_proof }
  | Val_hole of {
      va : Constr.t;
      vd : Constr.t;
      vty : Constr.t;
      vlevel : Univ.Level.t;
      vproof : Constr.t;
      vcast : Constr.t;
    }
  | Rel_hole of { ra : Constr.t; rd : Constr.t; on_a : bool; parts : rel_parts }

let hole_terms = function
  | Nat_hole (x, y) -> (x, y)
  | Fin_hole { fa; fd; _ } -> (fa, fd)
  | Val_hole { va; vd; _ } -> (va, vd)
  | Rel_hole { ra; rd; _ } -> (ra, rd)

(* Two closed Nat terms of different values: the types cannot be converted, the argument is left as is. *)
exception Other_values

(* The most records of one field [fin_spine] goes through above the [Fin]: zero to four; a fifth gives no hole. *)
let max_spine = 4

(* Whether [ind] has one constructor with one field (after its parameters), and is not mutual. *)
let one_field_record st ind =
  match C.table_find st.ch st.records ind with
  | Some b -> b
  | None ->
    let mib, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
    let b =
      Array.length mib.Declarations.mind_packets = 1
      && Array.length mip.Declarations.mind_consnames = 1
      && mip.Declarations.mind_consnrealargs.(0) = 1
    in
    C.table_add st.ch st.records ind b;
    b

(* [c] reduced through at most [max_spine] records of one field to a [Fin], [n] records and [steps] reduction
   steps of the side already taken: each head reduction by [C.whd], so at most [C.max_head_steps] steps of the
   side in all (its own, the subject of each projection, and the field of each record). *)
let rec fin_spine st depth n steps c acc =
  C.tick st.ch 1;
  C.check_depth depth;
  if n > max_spine then None
  else
    match C.whd st.ch st.ch.C.genv depth steps c with
    | None -> None
    | Some (steps, h, args) -> (
      match Constr.kind h with
      | Constr.Construct ((ind, 1), _) when Ind.CanOrd.equal ind st.refs.nt_fin && Array.length args = 3 ->
        Some { spine = List.rev acc; fin_mk = h; bound = args.(0); fval = args.(1); fprf = args.(2) }
      | Constr.Construct ((ind, 1), _) when one_field_record st ind && Array.length args >= 1 ->
        let k = Array.length args - 1 in
        fin_spine st (depth + 1) (n + 1) steps args.(k) ((h, C.sub_ch st.ch args 0 k) :: acc)
      | _ -> None)

(* The two operands of [c] when it is a [%] the Fin case reads ([is_op] of the export's [%]). *)
let mod_operands st c =
  let h, args = Constr.decompose_app c in
  let n = Array.length args in
  match Constr.kind h with
  | Constr.Const (k, _) when is_op st st.mod_op k args -> Some (args.(n - 2), args.(n - 1))
  | _ -> None

(* [c] as an operation of a row of [fin_op_specs], with its two operands ([is_op] of each row). *)
let fin_op_app st c =
  let h, args = Constr.decompose_app c in
  let n = Array.length args in
  match Constr.kind h with
  | Constr.Const (k, _) when n = 2 || n = 6 ->
    List.find_map
      (fun row -> if is_op st row.fin_op_consts k args then Some (row, args.(n - 2), args.(n - 1)) else None)
      st.fin_ops
  | _ -> None

(* What a reader of the Fin case reads at the head of [c], without reducing it: a [%] ([mod_operands]), a form
   of [nat_form], or an operation of [fin_op_specs] ([fin_op_app]), tried in that order, each test charged. *)
type fin_form = Mod of Constr.t * Constr.t | Form of nat_form | Bit of fin_op_row * Constr.t * Constr.t

let fin_form st depth c =
  match mod_operands st c with
  | Some (x, y) -> Some (Mod (x, y))
  | None -> (
    match nat_form st st.nat depth c with
    | Some f -> Some (Form f)
    | None -> Option.map (fun (row, x, y) -> Bit (row, x, y)) (fin_op_app st c))

(* Whether a reader of the Fin case reads [c] at its head ([fin_form]). *)
let fin_known st depth c = Option.has_some (fin_form st depth c)

(* The value of the closed Nat term [c] for the Fin case by the reader [r]: [st.fin_reader] for the two Fin
   values of [fin_hole] ([fin_value]), [st.param_reader] for the parameters and bounds of their chains
   ([param_value]). It reads a [%] (its dividend by [r]; its divisor, positive, by [value] when
   [r.divisor_by_value] and [value] reads it, else by [r]: the Fin value of [BitVec.ofNat 32 k % BitVec.ofNat 32
   32] is [BitVec.toNat 32 (BitVec.ofNat 32 k) % BitVec.toNat 32 (BitVec.ofNat 32 32)], a divisor [value] does not
   read), a form of [nat_form] (a literal, a constant of type Nat, [OfNat.ofNat Nat], a run of [Nat_succ], [+],
   [*], [^], each operand by [r]), an operation of [fin_op_specs] (each operand by [r]), and a term it reads none
   of after a head
   reduction ([C.whd], from a count of 0, at most [C.max_head_steps] steps) to a term it reads: [BitVec.toNat x]
   reads the value of the [Fin] that [x] reduces to. The kernel checks a Fin lemma by computing each side on the
   unary [Nat], in time that grows with each number it computes but a divisor ([Nat.mod n m] compares [m] with
   [n], which stops at [n]); so the value and every operand it reads are below [r.ceiling], the divisor too when
   [r] reads it. [None] otherwise, and at any other end of the head reduction. The nesting is checked before the
   memo is read; a term is computed again only when its slot of the memo holds another term, a constant without
   universe instance once per entry (its table never evicts), and each computation is charged. *)
let rec fin_read st r depth c =
  C.check_depth depth;
  match memo_find st r.rmemo r.rconsts c with
  | C.Hit v -> v
  | C.Miss slot ->
    let v = fin_read_node st r depth c in
    memo_add st r.rmemo r.rconsts c slot v;
    v

and fin_read_node st r depth c =
  C.tick st.ch 1;
  let below v = if Z.lt v r.ceiling then Some v else None in
  let read = fin_read st r (depth + 1) in
  let both x y f = match (read x, read y) with Some a, Some b -> Option.bind (f a b) below | _ -> None in
  match fin_form st depth c with
  | Some (Mod (x, y)) -> (
    let divisor =
      if r.divisor_by_value then match value st st.nat (depth + 1) y with Some b -> Some b | None -> read y
      else read y
    in
    match (read x, divisor) with Some a, Some b when Z.sign b > 0 -> below (Z.rem a b) | _ -> None)
  | Some (Form Zero) -> Some Z.zero
  | Some (Form (Unfold b)) -> read b
  | Some (Form (Succ x)) ->
    (* [c] is [Nat_succ] applied [j] times to [b]; its value is the largest of the run *)
    let b, j = succ_run st x 1 in
    Option.bind (read b) (fun v -> below (Z.add v (Z.of_int j)))
  | Some (Form (Double x)) -> Option.bind (read x) (fun v -> below (Z.shift_left v 1))
  | Some (Form (Op (row, _, args))) ->
    let x, y = operands args in
    both x y row.spec.z
  | Some (Form (Div _ | Rem _)) -> None (* the ordinary reader reads no division and no remainder *)
  | Some (Bit (row, x, y)) -> both x y row.fin_spec.fin_z
  | None -> (
    match C.whd ~stop:(fin_known st (depth + 1)) st.ch st.ch.C.genv (depth + 1) 0 c with
    | Some (_, h, args) ->
      let c' = C.app_ch st.ch h args in
      if fin_known st (depth + 1) c' then read c' else None
    | None -> None)

let fin_value st depth c = fin_read st st.fin_reader depth c

let param_value st depth c = fin_read st st.param_reader depth c

let same_constructor c c' =
  match (Constr.kind c, Constr.kind c') with
  | Constr.Construct (k, _), Constr.Construct (k', _) -> Construct.CanOrd.equal k k'
  | _ -> false

let head_const c = match Constr.kind (fst (Constr.decompose_app c)) with Constr.Const (k, _) -> Some k | _ -> None

(* Whether a parameter, or the bound, of the two chains of a Fin pair is the same: the same term; or two closed
   Nat terms ([fin_hole] reads closed sides only) of the same value by [param_value], [y] read only when [x] has
   one; or, with [~structural] and when [x] has no value ([2 ^ 32] is over [param_ceiling]), two applications of
   the same constant at the same universe instance to as many arguments, each pair of arguments the same by this
   rule ([2 ^ (16 + 16)] and [2 ^ 32]: [16 + 16] and [32] have the same value, the other arguments are the same
   terms). The cast leaves their conversion to the kernel, which compares the arguments of two applications of
   one constant before it unfolds it, so that no power is computed on the unary [Nat]: a literal and a power
   ([4294967296] and [2 ^ 32]), whose heads differ, are not the same. One step for each argument, the nesting
   checked at each level; the recursion follows the structure of [x]. [~structural] is the bound of a chain with
   a record ([same_records]): there the bound is in no type of the pair, so that no place of the argument's type
   has to be cast along with it. The bound of a [Fin] itself, and the parameters of a record, are in the type
   of the pair: a difference of form there is a [Nat] place of its own, whose cast the motive of the Fin case
   cannot follow (its variable would stand in the type of the term it casts). *)
let rec same_param ~structural st depth x y =
  C.check_depth depth;
  C.equal st.ch depth x y
  ||
  match param_value st depth x with
  | Some a -> ( match param_value st depth y with Some b -> Z.equal a b | None -> false)
  | None when not structural -> false
  | None -> (
    let hx, ax = Constr.decompose_app x and hy, ay = Constr.decompose_app y in
    match (Constr.kind hx, Constr.kind hy) with
    | Constr.Const (kx, ux), Constr.Const (ky, uy)
      when Constant.CanOrd.equal kx ky && UVars.Instance.equal ux uy && Array.length ax > 0
           && Array.length ax = Array.length ay ->
      C.tick st.ch (Array.length ax);
      Array.for_all2 (same_param ~structural st (depth + 1)) ax ay
    | _ -> false)

(* Whether the two sides go through the same records of one field, with the same parameters ([same_param]), to a
   [Fin] of the same bound ([same_param ~structural] when there is a record); each comparison charged. *)
let same_records st depth sa sd =
  List.length sa.spine = List.length sd.spine
  && List.for_all2
       (fun (c, ps) (c', ps') ->
         C.tick st.ch 1;
         same_constructor c c' && Array.length ps = Array.length ps'
         && Array.for_all2 (same_param ~structural:false st depth) ps ps')
       sa.spine sd.spine
  && same_param ~structural:(sa.spine <> []) st depth sa.bound sd.bound

(* The rule of the Fin case (README, "Transport of proof arguments across Nat literals"): [a] (in the
   argument's type) and [d] (in the expected type) are a [Fin_hole] ([`Hole]) when both are closed, their head
   constants differ, both reduce (at most [C.max_head_steps] steps each side, all its head reductions together)
   through the same records of one field, with the same parameters, to a [Fin] of the same bound
   ([same_records]), and the two [Fin] values are closed Nat terms of equal value that are not the same term.
   [d]'s side is reduced only once [a]'s has reached its [Fin], and its value read only once [a]'s has one.
   [`Unread] with the two sides when all of that holds but the Fin reader reads no value of [a]'s or none of
   [d]'s ([fin_value]: an operand or the value from [fin_ceiling] on, or a term it does not read): literal
   arithmetic, when it runs, evaluates the two values ([ec_hole]). [`None] in every other case, two different
   values included: the kernel converts the two terms, or refuses the argument, as without the pass, and the
   pass looks inside them as before. Closedness and every comparison are charged. *)
let fin_hole st depth a d =
  match (head_const a, head_const d) with
  | Some ka, Some kd when (not (Constant.CanOrd.equal ka kd)) && C.closed st.ch depth a && C.closed st.ch depth d -> (
    match fin_spine st depth 0 0 a [] with
    | None -> `None
    | Some sa -> (
      match fin_spine st depth 0 0 d [] with
      | Some sd when same_records st depth sa sd -> (
        match fin_value st depth sa.fval with
        | None -> `Unread (sa, sd)
        | Some va -> (
          match fin_value st depth sd.fval with
          | Some vd when Z.equal va vd && not (C.equal st.ch depth sa.fval sd.fval) ->
            `Hole (Fin_hole { fa = a; fd = d; sa; sd; fby = Read va })
          | Some _ -> `None
          | None -> `Unread (sa, sd)))
      | Some _ | None -> `None))
  | _ -> `None

exception Found

(* Whether [c], at the nesting [depth], has a closed Nat subterm of value [bound] or more by the ordinary reader,
   each node charged: the gate of the Nat case ([transport_min]) and of a held [decide]'s proposition
   ([hold_min]). *)
let has_nat_from st bound depth c =
  let rec scan depth c =
    C.tick st.ch 1;
    C.check_depth depth;
    match value st st.nat depth c with
    | Some v -> if Z.geq v bound then raise_notrace Found
    | None -> Constr.iter (scan (depth + 1)) c
  in
  try
    scan depth c;
    false
  with Found -> true

(* ---- Literal arithmetic: the evaluation of closed terms of a data type ----

   A pair [a], [d] of closed terms of a data type ([Bool], [Int], omega's [Constraint], or a Nat term the
   ordinary reader gives no value) whose conversion needs a Nat operation on a large literal
   ([Nat.sub 16 4294967296] inside [decide (Constraint.isImpossible ...)], [Nat.div 4294967295 4096] inside
   [tidyConstraint]): Rocq's kernel computes it on the unary [Nat]. [ec_eval] evaluates each side in rounds: a
   round reduces the term to its normal form ([ev_nf], each head step by [ev_head]), with each held operation
   left as it is, then puts the value of each in its place. A Nat operation ([Nat.add], [mul], [pow], [sub],
   [div], [mod], and [gcd] where the [Gcd] row is on) is held when an operand or its value is [hold_min] or more,
   or an operand is held; below that
   the evaluation computes it and so does the kernel; a held [%] gets its value through Lean's [Nat.mod_add_div]
   ([certify_mod]). In an entry whose declared type is a proposition ([bits_on]) so are [Nat.shiftLeft] (its value
   through [toN_shiftLeft]) and [Nat.lor] ([certify_or]: through Lean's [Nat.two_pow_add_eq_or_of_lt], only where
   the first operand is 0 or has as many trailing zero bits as the second has bits; any other [|||] of 65536 or
   more gives the pair no lemma). An operation with a waiting operand waits too. [Nat.beq] and [Nat.ble] on two
   literals below [hold_min] reduce to their Bool constructor; otherwise in a proposition they can be held and
   certified through binary [N] ([compare_lemma]). A [Nat.mod] with a value not held at an evaluated position
   (in a parameter, a type or a proof of a normal form), and an operation the evaluation cannot value (an operand
   with no value that does not wait, a value of more than [max_bits] bits), give the pair no lemma. A closed
   [decide p inst] whose proposition holds a Nat term of [hold_min] or more is held as a whole, its value [true]
   proved by Lean's [decide_eq_true] from a proof of [p] ([prove_prop]). A match on Lean's [Decidable p] whose
   scrutinee [s] waits through a chain (an [if] or a [decide] on large [Int] values computed behind definitions,
   Lean's [max]) is a held decision: [s] stays as written for that round, and gets its constructor [isTrue p h] or
   [isFalse p h] ([decision_value]), [h] from a nested evaluation of [w] when [p] reduces at its head to Lean's
   [Int.NonNeg w], else a proof of [p] by [prove_prop]; the nested proof of [w]'s value, and [prove_prop]'s proof of
   an [eq] at a type other than Nat, each placed as a lemma constant ([val_lemma]; a decision whose proof would be
   placed otherwise gets no value, and the pair no lemma); with the lemma [ctor = s] at [Decidable p], a match on [s]
   ([decision_lemma]). A match, a fixpoint or a projection whose
   scrutinee, recursive argument or subject is a constructor is contracted (the first class); one that waits on a
   held operation, or on a match, fixpoint or projection that waits (a chain), is left as it is for that round (the
   second class), and gives the pair no lemma when it still waits after the last round; anything else gives the
   pair no lemma at once (the third class, [Eval_stop]), a chain read at a match whose type has parameters too, but
   for a held decision. The
   proof of [t = v] goes back through the rounds: [eq_refl v] is cast, along a lemma [l = s] for each held
   operation [s] of value [l], from [N[l]] to [N[s]]; the kernel converts [N[l]] with the next round's normal
   form, and [t] with the first one. Every step is charged before it, and an outer pair's charges, its nested
   evaluations included, are at most its cap ([C.with_pair]): [pair_cap ()], or inside a nest what is left of the
   nest's cap; a pair declined at the cap leaves its charges in the argument's part, and no node pair inside it is
   evaluated; a pair that was evaluated and got no lemma shares its cap with the node pairs inside it ([nat_diff]).

   The evaluation substitutes closed terms without copying them ([C.subst_closed]), so a term it builds is a
   graph whose tree may hold far more nodes than the charges that built it. Each walker of the evaluation's terms
   pays its own walk: [ev_whnf] and [ev_head] a step per head reduction and per read and write of the round's memo
   (by pointer); [ev_nf], [ev_nat] and [ev_ctor] a visit per node of the tree; [ec_canon], [held_ops] and
   [fill_ops] [C.node_steps] per node of the tree, [fill_ops] also a step per operation compared (a [Nat_succ]
   compared with none); these six read a literal of the importer's form at once ([is_literal]'s memo); a held
   decision is valued once per outer pair ([decision_value], [find_valued]); [nf_compare] and [C.equal] a visit per
   pair of nodes compared, a physically equal pair at once; [value], [is_literal], [certify], [certify_div] and
   [certify_mod] a step per node computed, memoized by pointer or constant; [C.whd], [C.type_of], [type_level],
   [C.expose_sort] and [has_nat_from] each step and substitution, a replacement placed again by its size; [C.free]
   and [C.closed] [C.node_steps] at a miss; [C.size] a visit per node by pointer. What reaches the kernel from an outer
   pair, as a tree (the statements and proofs of the lemmas declared while it runs and of its own lemma), is at
   most the steps counted for it (against its cap, and for its own lemma's statement when that lemma is declared)
   plus c = 4 times the tree sizes of the pair's own two terms [a] and [d] together. Every place of a term in a
   proof is paid before it is built, by the term's tree size, and every node a builder makes is charged by a fixed
   count, its universe data with it: a lemma's statement its type and own nodes ([nat_statement], [val_statement])
   and its two terms ([lemma_terms_ok]); the builders of the evaluation's proofs ([ec_proof], [eq_sym],
   [decide_lemma], [decision_lemma], [refute_nonneg], [decision_value], [find_valued], [dvd_proof], [le_proof], [nonneg_proof],
   [ec_eq_proof]) each term they place ([pay_sum], [paid_build]); the Nat
   certificates ([certify], [certify_div], [certify_mod], [bridge], [nat_eq_proof]) each term and binary literal they
   place ([paid_places]), a certificate's size being at least its proof's tree size (a proof it places twice,
   [certify_div]'s certificate of the dividend, counted twice), paid again at each reuse ([certify]'s memo); a
   literal's certificate ([lit_cert]) its tree size, counted while the values of its bindings are built and charged
   before the rest of it is, its bindings counted once. The
   one exception is the outer pair's own [a] and [d]: its statement pays them once, and its proof places [a] once
   and [d] four times more unpaid ([ec_eq_proof] with [outer], [eq_sym] with [own_x]), hence c = 4 (README, "Lean
   Transport Step Budget"). A pair whose proof would need more than the cap is declined at the cap. *)

(* The most charges of one outer pair's evaluation, both sides, every round and every nested evaluation
   together; more, and the pair gets no lemma while the pass goes on ([C.with_pair]). [Set Lean Transport Pair Cap
   N.] sets it, 0 and the negative values refused; unset, it is [default_pair_cap]. The needs the default was
   measured against: README, "Lean Transport Pair Cap". Step counts read Rocq ids through the hashes of the memos and
   tables, and the naming rule (README, "Rocq ids") fixes those ids as a function of the Lean name and instance, so
   a change of that rule re-pins them and the default is measured again. *)
let default_pair_cap = 36_000_000

let pair_cap_option = ref None

let () = declare_positive_int_option ~key:[ "Lean"; "Transport"; "Pair"; "Cap" ] ~unit:"steps" pair_cap_option

let pair_cap () = Option.default default_pair_cap !pair_cap_option

(* The most replacement rounds of one side (of a pair or of a nested evaluation). *)
let max_rounds = 16

(* The value function and operands of a form the evaluation holds: an [Op] of a row, a [Div] or a [Rem]
   ([class_arm], [ec_canon]). *)
let held_operands = function
  | Some (Op (row, _, args)) ->
    let a, b = operands args in
    Some (row.spec.z, a, b)
  | Some (Div (_, args)) ->
    let a, b = operands args in
    Some ((fun x y -> Some (nat_div x y)), a, b)
  | Some (Rem (_, args)) ->
    let a, b = operands args in
    Some ((fun x y -> Some (nat_mod x y)), a, b)
  | Some (Zero | Succ _ | Double _ | Unfold _) | None -> None

(* [held_operands] of a form that the evaluation holds in this entry: a [Shl] or a [Lor] only when [bits_on]. *)
let held_form st form =
  match form with
  | Some (Op (row, _, _)) when is_bit_op row.spec.op && not (bits_on st) -> None
  | _ -> held_operands form

(* The evaluation that met it ends: an outer pair gets no lemma, a nested evaluation no proof. *)
exception Eval_stop

(* The last argument of a waiting Nat fixpoint proves a proposition depending on its fuel. The
   proof domain is under the fuel binder; the result type does not depend on either binder. *)
type fix_wait = {
  fuel_index : int;
  fuel_pending : Constr.t;
  proof_dom : Constr.types;
  result_ty : Constr.types;
}

type head_replay = {
  hr_start : Constr.t;
  hr_depth : int;
  hr_watch_mod : bool;
  mutable hr_rev : Constr.t list;
  mutable hr_count : int;
  mutable hr_finished : bool;
  mutable hr_overflow : bool;
  mutable hr_hidden : bool;
      (** an operation or comparison evaluated an operand inside one head step of this path without
          recording that operand's path ([hold_op], [compare_arm]; the hidden-operand guard, [note_hidden]) *)
  mutable hr_mod : mod_replay option;
}

and mod_replay = {
  mr_src : Constr.t;
  mr_dst : Constr.t;
  mr_fn : Constr.t;
  mr_lhs : head_replay;
  mr_rhs : head_replay;
}

(* The most states a recorded head path keeps: [replay_max] for the path of the written side itself, and
   [mod_operand_replay_max] for each operand path of its recorded modulus ([hold_op]). A path that would need
   more overflows, and no replay uses it. *)
let replay_max = 64
let mod_operand_replay_max = 1024

(* A recorder of the head path from [c] at the nesting [depth]: [watch_mod] for the written side's own path (which
   may record one modulus edge and set [hr_hidden]), not for an operand path. *)
let new_replay ~watch_mod depth c =
  { hr_start = c; hr_depth = depth; hr_watch_mod = watch_mod; hr_rev = []; hr_count = 0;
    hr_finished = false; hr_overflow = false; hr_hidden = false; hr_mod = None }

(* Keep a complete path or do not use it. A modulus operand has its own state limit; each new state also
   pays the ordinary ledgers. A recorder alone must not exhaust an enclosing ledger. *)
let replay_note st p c =
  if not p.hr_overflow && (match p.hr_rev with h :: _ -> h != c | [] -> true) then begin
    let max_states = if p.hr_watch_mod then replay_max else mod_operand_replay_max in
    if p.hr_count >= max_states || C.remaining st.ch < 1 then
      p.hr_overflow <- true
    else begin
      C.tick st.ch 1;
      p.hr_count <- p.hr_count + 1;
      p.hr_rev <- c :: p.hr_rev
    end
  end

(* The evaluation of one pair or one nested evaluation: the round's memo of [ev_whnf], its table of held
   operations and their representatives ([held_rep]), the representatives themselves, the operations left as
   they are because an operand waits ([hold_op]),
   the held decisions (a match on Lean's [Decidable p] whose scrutinee waits, held as written with its proposition
   [p], [ev_head]), and its wait (a match, fixpoint, projection or operation waits on a held operation in this
   round), all fresh at each round ([new_round]); whether it held any operation, and whether it held one at a
   position the evaluation evaluates ([ev_head]'s [hold_op], held [decide] or held decision), which
   a lemma needs ([ec_eq_proof]). *)
type ev = {
  mutable ev_memo : Constr.t C.memo;
  mutable ev_tab : (Constant.t * Z.t * Z.t, (Constr.t * Constr.t * Constr.t * Constr.t) list ref) C.table;
  mutable ev_reps : Constr.t list;
  mutable ev_cmps : Constr.t list;
  mutable ev_waiting : Constr.t list;
  mutable ev_decs : (Constr.t * Constr.t) list;
  mutable ev_fixes : (Constr.t * fix_wait) list;
  mutable ev_wait : bool;
  mutable ev_held : bool;
  mutable ev_held_eval : bool;
  mutable ev_replay : head_replay option;
}

let active_replay ev depth =
  match ev.ev_replay with
  | (Some p as active) when not p.hr_finished && depth = p.hr_depth -> active
  | _ -> None

(* Record operand work that the written side's path does not show. Unwrapping a literal is not arithmetic,
   and the kernel can convert it without the evaluator's shortcuts. *)
let hidden_operand st depth before after =
  before != after
  && match literal_of st depth before with
     | Some lit -> not (C.equal st.ch depth lit after)
     | None -> true

(* The hidden-operand guard. An operation or comparison at the nesting of the written side's own path [p]
   evaluated its operands [fa] and [fb] to [a] and [b] inside one head step, and one did more than unfold to a literal
   ([hidden_operand]): the side gets no lemma ([equation_eval]), since the kernel would convert [fa] with [a] (or
   [fb] with [b]) by its own reduction, without the evaluator's shortcuts, which may not end. [exempt] is asked
   only then: [hold_op]'s one exception, any [Nat.gcd], whether held, waiting, or computed below [hold_min]. *)
let note_hidden ?(exempt = fun () -> false) st depth p fa fb a b =
  match p with
  | Some p when p.hr_watch_mod && not p.hr_hidden
               && (hidden_operand st (depth + 1) fa a || hidden_operand st (depth + 1) fb b)
               && not (exempt ()) ->
    p.hr_hidden <- true
  | _ -> ()

let new_ev () =
  {
    ev_memo = C.memo ();
    ev_tab = C.held_table ();
    ev_reps = [];
    ev_cmps = [];
    ev_waiting = [];
    ev_decs = [];
    ev_fixes = [];
    ev_wait = false;
    ev_held = false;
    ev_held_eval = false;
    ev_replay = None;
  }

(* The start of a round: no memo entry, representative, waiting operation, held decision or wait of an earlier
   round is read again. *)
let new_round ev =
  ev.ev_memo <- C.memo ();
  ev.ev_tab <- C.held_table ();
  ev.ev_reps <- [];
  ev.ev_cmps <- [];
  ev.ev_waiting <- [];
  ev.ev_decs <- [];
  ev.ev_fixes <- [];
  ev.ev_wait <- false

(* The round's representative of the held operation [t] = [f a b] on the values [va] and [vb], of head constant
   [k] and form [f] (Lean's function, or its class function applied to the same type arguments and instance): the
   first occurrence of that form on the same operands, the forms compared by [C.equal], two operands the same
   when they are the same term or unfold to the same literal ([literal_of]: [OfNat.ofNat Nat 65536 _] and the
   literal [65536]), each comparison charged. So every occurrence of one held operation in one form on one pair of
   operands is the same term, and an occurrence in another form, or on an operand of the same value in another
   form ([2 ^ 32] and the literal [4294967296]), has its own. The kernel then converts each occurrence with its
   representative by unfolding constants only, never one form or operand with another, which it may do by
   computing an operation on the unary [Nat]. *)
let held_rep st ev depth k f a b t va vb =
  let added () =
    ev.ev_held <- true;
    ev.ev_reps <- t :: ev.ev_reps;
    t
  in
  let same x y =
    C.equal st.ch depth x y
    ||
    match (literal_of st depth x, literal_of st depth y) with
    | Some lx, Some ly -> C.equal st.ch depth lx ly
    | _ -> false
  in
  let key = (k, va, vb) in
  match C.table_find st.ch ev.ev_tab key with
  | Some forms -> (
    match List.find_opt (fun (f', a', b', _) -> C.equal st.ch depth f f' && same a a' && same b b') !forms with
    | Some (_, _, _, r) -> r
    | None ->
      forms := (f, a, b, t) :: !forms;
      added ())
  | None ->
    C.table_add st.ch ev.ev_tab key (ref [ (f, a, b, t) ]);
    added ()

(* Whether [c] is (physically) the term [key x] of an element [x] of [l], a step charged before each comparison. *)
let memq_charged st key c l =
  List.exists
    (fun x ->
      C.tick st.ch 1;
      key x == c)
    l

(* Whether [c] is one of the round's representatives. *)
let is_rep st ev c = memq_charged st Fun.id c ev.ev_reps

(* Whether [c] is one of the round's operations left as they are because an operand waits ([hold_op]). *)
let is_waiting st ev c = memq_charged st Fun.id c ev.ev_waiting

(* Whether [c] is one of the round's held comparisons; a step per comparison. *)
let is_cmp st ev c = memq_charged st Fun.id c ev.ev_cmps

let assq_charged st c l =
  let rec find = function
    | [] -> None
    | (s, v) :: rest ->
      C.tick st.ch 1;
      if s == c then Some v else find rest
  in
  find l

(* The proposition [p] of a held decision [c], if any; a step per comparison. *)
let find_dec st ev c = assq_charged st c ev.ev_decs

let find_fix_wait st ev c = assq_charged st c ev.ev_fixes

(* The number of parameters of the inductive type of the constructor [cstr] and the relevance of each of its
   arguments after them, read once per entry and constructor, a miss charged by the constructor's context. *)
let ctor_info st ls ((ind, i) as cstr) =
  match C.table_find st.ch ls.ctors cstr with
  | Some r -> r
  | None ->
    let mib, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
    let ctx, _ = mip.Declarations.mind_nf_lc.(i - 1) in
    C.tick st.ch (1 + List.length ctx);
    let nreal = mip.Declarations.mind_consnrealdecls.(i - 1) in
    let rel =
      Array.of_list
        (List.rev_map
           (fun d -> Sorts.relevance_equal (Context.Rel.Declaration.get_relevance d) Sorts.Relevant)
           (CList.firstn nreal ctx))
    in
    let r = (mib.Declarations.mind_nparams, rel) in
    C.table_add st.ch ls.ctors cstr r;
    r

let ctor_app c =
  let h, args = Constr.decompose_app c in
  match Constr.kind h with Constr.Construct (cstr, _) -> Some (cstr, h, args) | _ -> None

(* Whether [c] is [Nat_double] applied to one argument: a literal's binary step, folded until a constructor is
   needed ([ev_ctor]). *)
let is_double st c = match Constr.kind c with Constr.App (h, [| _ |]) -> is_double_head st.refs h | _ -> false

(* [f] applied to [args], each leading lambda taking one ([C.beta_closed], every binder fits). The evaluation
   starts on a closed term and never goes under a binder, so each term it substitutes (an argument, a
   constructor's argument, a let's value, the fixpoint itself) is closed: [C.subst_closed] shares it. *)
let beta_app st depth f args = C.beta_closed st.ch depth f args

(* The body of a fixpoint with its [n] fixpoints substituted for its [n] names (the last for [Rel 1]): the [n]
   terms after [n] steps, then the charged substitution. *)
let contract_fix st depth ((ri, bodynum), ((_, _, bodies) as rd)) =
  let n = Array.length ri in
  C.tick st.ch n;
  C.subst_closed st.ch depth (Array.init n (fun j -> Constr.mkFix ((ri, j), rd))) 0 n bodies.(bodynum)

(* A held Nat, comparison, or decision. [HDec] carries a proof or refutation of its proposition;
   [HInst] carries a replacement with its equality, type and level. *)
type held_value =
  | HNat of Z.t
  | HDec of bool * Constr.t
  | HBool of bool
  | HInst of Constr.t * Constr.t * Constr.t * Univ.Level.t

let rec fun_row st k = function
  | [] -> None
  | row :: rows -> if mem_const st k row.op_consts.funs then Some row else fun_row st k rows

(* Whether [k] is one of the export's [Nat.mod], each comparison charged. *)
let is_mod st k = mem_const st k st.mod_op.funs

(* The value of the held function [k] on the operand values [a] and [b] (Lean's: [a / 0] is 0, [a % 0] is [a]);
   [None] when it has more than [max_bits] bits. Each comparison charged. *)
let op_value st ls k a b =
  if mem_const st k ls.divs.funs then Some (nat_div a b)
  else if is_mod st k then Some (nat_mod a b)
  else match fun_row st k ls.ev_reader.form_rows with Some row -> row.spec.z a b | None -> None

(* The entry's line about the [Gcd] row being off ([setup_l]): written once per state, when the evaluation meets
   Lean's [Nat.gcd] applied to two arguments and unfolds it, as it did before the row, because the export declares
   [Nat.gcd] and the gate refuses a lemma the row relies on ([gcd_gate]). It names each lemma refused and why, in
   the order of [gcd_gate]: the names the export declares no constant of, in one clause
   ("the export declares no Nat.gcd_rec, ..."), then one clause for each lemma it declares with another statement,
   with Lean's ("the export declares Nat.gcd_zero_left with another statement than Lean's (forall y, ...)"). *)
let gcd_off_note st ls =
  match ls.gcd with
  | Gcd_off r when not r.logged ->
    r.logged <- true;
    let lacks = match r.missing with [] -> [] | names -> [ "the export declares no " ^ String.concat ", " names ] in
    let misstated =
      List.map
        (fun (name, lean) -> "the export declares " ^ name ^ " with another statement than Lean's (" ^ lean ^ ")")
        r.misstated
    in
    st.ctx.log
      Pp.(str "the Gcd row is off: " ++ str (String.concat "; " (lacks @ misstated)) ++ str "; Nat.gcd is unfolded")
  | Gcd_absent | Gcd_on _ | Gcd_off _ -> ()

let bool_ctor ls b =
  match ls.bool with
  | Some (ind, _) -> Some (Constr.mkConstructU ((ind, if b then 2 else 1), UVars.Instance.empty))
  | None -> None

(* Whether [p] reduces under [C.whd] (charged, as [prove_prop] reads it) to a closed equation at a bare inductive
   type, in a proposition entry ([bits_on]). *)
let decidable_eq_prop st depth p =
  bits_on st
  &&
  match C.whd ~stop:head_is_ind st.ch st.ch.C.genv depth 0 p with
  | Some (_, rh, [| ty; x; y |]) ->
    is_eq_ind st.refs rh && Constr.isInd ty && C.closed st.ch depth x && C.closed st.ch depth y
  | Some _ | None -> false

(* Whether [c] is a held [decide p inst]: closed, and either its proposition holds a Nat term of [hold_min] or
   more, or its proposition is a closed equation at a bare inductive type ([decidable_eq_prop]), however small its
   two sides are: the round then evaluates it and gives it its kernel-checked lemma or refutation ([held_value],
   [ec_proof]), so that a decision over it is held and [chain_decision] applies to it. *)
let is_held_decide st ls depth c =
  match Constr.kind c with
  | Constr.App (h, [| p; _ |]) -> (
    match Constr.kind h with
    | Constr.Const (k, _) ->
      mem_const st k ls.decides
      && C.closed st.ch depth c
      && (has_nat_from st hold_min (depth + 1) p || decidable_eq_prop st (depth + 1) p)
    | _ -> false)
  | _ -> false

(* Whether [t], evaluated, waits on a held operation that a later round may replace by its value: a held
   operation (a held function, a held [decide], a representative of a class function's form or a held decision), an
   operation that [hold_op] left as it is because an operand waits ([is_waiting]), or a match, fixpoint or
   projection that [ev_head] left as it is because it waits on one (a chain of waits, each link a scrutinee,
   recursive argument or subject that waits, one step for each link, which also checks the nesting one level
   deeper). The test reads no arity: [t] is [ev_whnf]'s result, or for an operand [ev_nat]'s, a run of [Nat_succ]
   rebuilt on such a result being a constructor, which waits on nothing; their held operations [hold_op] and
   [ev_head] built at the arities [held_ops] reads (two arguments for a held function or [decide], six for a
   representative of a class function's form). *)
let rec waits st ls ev depth t =
  let h, args = Constr.decompose_app t in
  let link s =
    C.tick st.ch 1;
    C.check_depth (depth + 1);
    waits st ls ev (depth + 1) s
  in
  match Constr.kind h with
  | Constr.Const (k, _) ->
    mem_const st k ls.held || is_held_decide st ls depth t || is_rep st ev t || is_waiting st ev t
    || Option.has_some (find_dec st ev t)
  | Constr.Case (_, _, _, _, _, s, _) -> link s
  | Constr.Fix ((ri, i), _) when Array.length args > ri.(i) ->
    (match find_fix_wait st ev t with Some w -> link w.fuel_pending | None -> link args.(ri.(i)))
  | Constr.Proj (_, _, s) -> link s
  | _ -> false

(* Whether the wait chain of [c] ends within [max_rounds - 1] links in a held decision or held [decide].
   A link is a match, fixpoint or projection; charge one step at each node, including the end of the chain.
   A match with parameters may wait on such a chain: the held decision keeps its proposition as written, and the
   cast that puts its constructor back abstracts the scrutinee alone, so the parameters of the outer match convert
   as before. The lemma constant is placed at the round's end, so a decision that gets no value still fails
   there, one round later. *)
let chain_decision st ls ev depth c =
  let rec walk depth left c =
    C.check_depth depth;
    C.tick st.ch 1;
    if left <= 0 then false
    else if is_held_decide st ls depth c then
      (* the chain ends on a held [decide] this round values and proves ([decide_lemma], [decide_false_lemma]) *)
      true
    else
      let h, args = Constr.decompose_app c in
      match Constr.kind h with
      | Constr.Case (ci, _, pms, _, _, s, _) -> (
        match ls.decidable with
        | Some (dind, _)
          when Ind.CanOrd.equal ci.Constr.ci_ind dind
               && Array.length pms = 1
               && Option.has_some (find_dec st ev s) ->
          true
        | Some _ | None -> walk (depth + 1) (left - 1) s)
      | Constr.Fix ((ri, i), _) when Array.length args > ri.(i) ->
        let fuel = match find_fix_wait st ev c with Some w -> w.fuel_pending | None -> args.(ri.(i)) in
        walk (depth + 1) (left - 1) fuel
      | Constr.Proj (_, _, t) -> walk (depth + 1) (left - 1) t
      | _ -> false
  in
  walk depth max_rounds c

(* A match's scrutinee, a fixpoint's recursive argument, a projection's subject or an operation's operand of no value
   ([hold_op]) [t], evaluated, that is not a constructor: one that [waits] (the second class: a held operation, an
   operation left as it is because an operand waits, or a chain of waits), which a later round may replace by its
   value (the round's wait records it; [ec_eval]'s [max_rounds] bounds the rounds a chain takes), or anything else
   (the third class): [Eval_stop]. [waits] reads again the links [ev_head] already accepted, only to charge one
   step for each and to check the nesting one level deeper for each. A match whose type has parameters ([pms], not
   empty) waits on no chain (the third class): its parameters stay as the source wrote them and only convert with
   those of its scrutinee's type, so the motive of a cast that abstracts a held operation of the chain may be
   ill-typed, or its check may not end ([Decidable (a ≤ b)]'s match on [Int.decLe a b], an [if] on an [Int]
   comparison, unless it is a held decision, [is_decision]); that is decided before [waits], so a refused chain
   costs no step. Fixpoints, projections and operations pass no parameters here. A waiting fixpoint's
   applied telescope is checked separately before the decreasing argument is changed. *)
let stuck ?(pms = [||]) st ls ev depth t =
  let chain = Option.is_empty (head_const t) in
  if chain && Array.length pms > 0 then begin
    if bits_on st && chain_decision st ls ev depth t then ev.ev_wait <- true else raise Eval_stop
  end
  else if waits st ls ev depth t then ev.ev_wait <- true
  else raise Eval_stop

(* Whether the closed proposition [p] of a match on Lean's [Decidable p] holds, as written, a term the round would
   hold there: a closed Nat operation [canon_held] would hold (an [Op] of a row or a [Div], its operands read through
   no [%], an operand or its value [hold_min] or more), a held [decide], a representative of the round or one of its
   held decisions. [ec_canon] and [held_ops] walk a match's parameters, so [held_ops] would abstract such a term in
   [p], where neither the scrutinee nor the decision's constructor has it, and the motive of the cast that puts its
   value back would be ill-typed (the case [stuck]'s guard is written for). Each node charged, a literal of the
   importer's form read at once ([is_literal]), the first such term ending the walk. *)
let holds_held st ls ev depth p =
  let rec walk depth c =
    match Constr.kind c with
    | Constr.App (h, [| x |]) when is_nat_succ st.refs h ->
      if not (is_literal st depth c) then
        ignore
          (map_succ_run st depth c h x (fun depth b ->
               walk depth b;
               b))
    | _ ->
      C.tick st.ch (C.node_steps c);
      C.check_depth depth;
      let held =
        Constr.isApp c
        && (is_rep st ev c
           || Option.has_some (find_dec st ev c)
           || is_held_decide st ls depth c
           ||
           match nat_form st ls.ev_reader depth c with
           | Some (Rem _) -> false
           | form -> (
            match held_form st form with
             | Some (z, a, b) when C.closed st.ch depth c -> (
               match (value_no_rem st ls.ev_reader depth a, value_no_rem st ls.ev_reader depth b) with
               | Some va, Some vb -> (
                 match z va vb with Some v -> not (below_hold [ va; vb; v ]) | None -> false)
               | _ -> false)
             | Some _ | None -> false))
      in
      if held then raise_notrace Found else Constr.iter (walk (depth + 1)) c
  in
  try
    walk depth p;
    false
  with Found -> true

(* Whether the match of [ci] with the parameters [pms] on the closed scrutinee [s], evaluated to [s'], is a decision
   the evaluation holds: a match on Lean's [Decidable p] (its one parameter, [p], closed) whose scrutinee is a chain
   that [waits], which [stuck] would give the third class ([p] stays as written, and a motive abstracting a held
   operation of the chain would be ill-typed: [if a ≤ b] on large [Int] values, Lean's [max]). Held as written, [s]
   gets its constructor and a proof of [ctor = s] at [Decidable p] at the end of the round ([decision_value]): a
   motive abstracting [s] keeps [p] as it is. A [p] that holds itself a term the round would hold ([holds_held])
   is no held decision: the match is the third class, as [stuck] gives it. The match's inductive type, its
   parameters and the head of [s'] are read from the nodes themselves at no step, as [stuck]'s guard reads a head,
   so that a match on another type, with other parameters or on a scrutinee headed by a constant costs what it cost
   before; then one step, [waits], the closedness of [s] and [p], that the entry's declared type is a proposition ([st.prop_entry]: the read of open places and
   of the relevant path; a decision's cast belongs to a proof argument of a proposition, never to data) and [holds_held],
   each charged. *)
let is_decision st ls ev depth ci pms s s' =
  match ls.decidable with
  | Some (dind, _)
    when Ind.CanOrd.equal ci.Constr.ci_ind dind && Array.length pms = 1 && Option.is_empty (head_const s') ->
    C.tick st.ch 1;
    waits st ls ev depth s'
    && C.closed st.ch depth s
    && C.closed st.ch depth pms.(0)
    && Lazy.force st.prop_entry
    && not (holds_held st ls ev (depth + 1) pms.(0))
  | Some _ | None -> false

(* Read the fixpoint's telescope with symbolic decreasing argument. The typed replacement supports
   closed Nat fuel and one dependent SProp argument at the end. Intervening domains and the result
   must not change with the fuel. Do not run conversion on the stuck fuel term. *)
let fix_wait_type st depth ty args r fuel_pending =
  let ch = st.ch in
  let env = ch.C.genv and last = Array.length args - 1 in
  if not (bits_on st) then `Independent
  else
    let before = C.sub_ch ch args 0 r in
    match Option.bind (C.apply_type ch env depth ty before) (C.expose_prod ch env depth) with
    | None -> `Unsupported
    | Some p ->
      let fuel_binder, fuel_ty, rest = Constr.destProd p in
      let env' = Environ.push_rel (Context.Rel.Declaration.LocalAssum (fuel_binder, fuel_ty)) env in
      let independent ty =
        C.closed ch (depth + 1) (C.beta ch (depth + 1) ty)
      in
      let rec go k ty =
        if k > last then
          if independent ty then `Independent else `Unsupported
        else
          match C.expose_prod ch env' (depth + 1) ty with
          | None -> `Unsupported
          | Some p ->
            let proof_binder, proof_dom, result = Constr.destProd p in
            let proof_dom = C.beta ch (depth + 1) proof_dom in
            if C.closed ch (depth + 1) proof_dom then
              go (k + 1) (C.subst1_ch ch (depth + 1) args.(k) result)
            else if k <> last || not (is_nat_ind st.refs fuel_ty)
                    || not (Sorts.relevance_equal (Context.binder_relevance proof_binder) Sorts.Irrelevant)
            then `Unsupported
            else
              let result_ty = C.beta ch (depth + 2) result in
              if C.closed ch (depth + 2) result_ty then
                `Dependent { fuel_index = r; fuel_pending; proof_dom; result_ty }
              else `Unsupported
      in
      go (r + 1) rest

(* [c], closed, in weak head normal form, a literal's [Nat_double] folded: the round's memo first (the nesting
   checked before it is read), then [ev_head], whose result the memo keeps at [c]. *)
let rec ev_whnf st ls ev depth c =
  C.check_depth depth;
  let r =
    match C.memo_find st.ch ev.ev_memo c with
    | C.Hit r -> r
    | C.Miss slot ->
      let r = ev_head st ls ev depth c in
      C.memo_set st.ch ev.ev_memo slot c r;
      r
  in
  (match active_replay ev depth with
   | Some p when p.hr_start == c ->
     replay_note st p r;
     p.hr_finished <- true
   | Some _ | None -> ());
  r

(* The one rule of the evaluation: [c] reduced at its head in a loop at one nesting level, each step charged
   before it: the unfolding of a transparent constant, beta, zeta, a cast;
   a match, a fixpoint applied to more arguments than its recursive index, or a projection, contracted once its
   scrutinee, recursive argument or subject, evaluated one level deeper ([ev_ctor]), is a constructor (the
   first class), left as it is with the round's wait set when that is a held operation or an operation that waits
   on one ([is_waiting], [hold_op]), or a match, fixpoint or projection left as it is because it waits on one (the
   second class, [stuck]), held as written with the round's wait set when it is a match on Lean's [Decidable p] whose
   scrutinee waits through a chain (a held decision, [is_decision]), [Eval_stop] when it is anything
   else, or such a match, fixpoint or projection read at a match whose type has parameters (the third class), and
   when a constructor's arguments are not as many as the branch binds or a projection's index is past them. It
   stops at a constructor, a literal's [Nat_double], a held operation ([held_arm], [class_arm]), a held [decide],
   an application whose head has no body, and any other term with no head step. *)
and ev_head st ls ev depth c =
  C.tick st.ch 1;
  (match active_replay ev depth with Some p -> replay_note st p c | None -> ());
  let h, args = Constr.decompose_app c in
  let nargs = Array.length args in
  match Constr.kind h with
  | Constr.Construct _ -> c
  | Constr.Const _ when is_double st c -> c
  | Constr.Const (k, u) ->
    if nargs = 2 && is_held_decide st ls depth c then begin
      ev.ev_held <- true;
      ev.ev_held_eval <- true;
      c
    end
    else if nargs = 2 && (mem_const st k ls.held || (mem_const st k ls.bits && bits_on st)) then
      held_arm st ls ev depth h k args
    else if nargs = 2 && (mem_const st k ls.beqs || mem_const st k ls.bles) then compare_arm st ls ev depth h k u args
    else if nargs = 6 then class_arm st ls ev depth c h k u args
    else begin
      if nargs = 2 && mem_const st k (gcd_unfolded ls) then gcd_off_note st ls;
      unfold st ls ev depth c k u args
    end
  | Constr.Lambda _ when nargs > 0 -> ev_head st ls ev depth (beta_app st depth h args)
  | Constr.LetIn (_, v, _, b) -> ev_head st ls ev depth (C.app_ch st.ch (C.subst_closed st.ch depth [| v |] 0 1 b) args)
  | Constr.Cast (t, _, _) -> ev_head st ls ev depth (C.app_ch st.ch t args)
  | Constr.Case (ci, u, pms, p, iv, s, brs) -> (
    let s' = ev_ctor st ls ev (depth + 1) s in
    match ctor_app s' with
    | Some ((_, i), _, sargs) ->
      let nas, body = brs.(i - 1) in
      let npar = ci.Constr.ci_npar in
      let nreal = Array.length sargs - npar in
      if nreal <> Array.length nas then raise Eval_stop
      else begin
        C.tick st.ch (1 + nreal);
        ev_head st ls ev depth (C.app_ch st.ch (C.subst_closed st.ch depth sargs npar nreal body) args)
      end
    | None ->
      if is_decision st ls ev depth ci pms s s' then begin
        (* a held decision: the match on [s] as written waits, [s] gets its constructor at the end of the round *)
        ev.ev_wait <- true;
        ev.ev_held <- true;
        ev.ev_held_eval <- true;
        ev.ev_decs <- (s, pms.(0)) :: ev.ev_decs;
        C.tick st.ch (C.node_steps h);
        C.app_ch st.ch (Constr.mkCase (ci, u, pms, p, iv, s, brs)) args
      end
      else begin
        stuck ~pms st ls ev depth s';
        C.tick st.ch (C.node_steps h);
        C.app_ch st.ch (Constr.mkCase (ci, u, pms, p, iv, s', brs)) args
      end)
  | Constr.Fix (((ri, i), (_, tys, _)) as fix) when nargs > ri.(i) ->
    let r = ri.(i) in
    let fuel = ev_ctor st ls ev (depth + 1) args.(r) in
    let replaced () =
      let args = C.sub_ch st.ch args 0 nargs in
      args.(r) <- fuel;
      args
    in
    if Option.has_some (ctor_app fuel) then
      ev_head st ls ev depth (C.app_ch st.ch (contract_fix st depth fix) (replaced ()))
    else begin
      stuck st ls ev depth fuel;
      match fix_wait_type st depth tys.(i) args r fuel with
      | `Independent -> C.app_ch st.ch h (replaced ())
      | `Unsupported ->
        raise Eval_stop
      | `Dependent w ->
        ev.ev_held <- true;
        ev.ev_held_eval <- true;
        ev.ev_fixes <- (c, w) :: ev.ev_fixes;
        c
    end
  | Constr.Proj (p, rel, s) -> (
    let s' = ev_ctor st ls ev (depth + 1) s in
    match ctor_app s' with
    | Some (_, _, sargs) ->
      let i = Projection.npars p + Projection.arg p in
      if i < Array.length sargs then ev_head st ls ev depth (C.app_ch st.ch sargs.(i) args) else raise Eval_stop
    | None ->
      stuck st ls ev depth s';
      C.tick st.ch 1;
      C.app_ch st.ch (Constr.mkProj (p, rel, s')) args)
  | _ -> c

(* A held function applied to two arguments ([hold_op] at its own form). *)
and held_arm st ls ev depth h k args =
  hold_op st ls ev depth k h (op_value st ls k) args.(0) args.(1)

(* A class function at Nat's instance applied to its type arguments, instance and two operands, in a form the
   evaluator's reader reads (an [Op] of a row, a [Div] or a [Rem]): held in that form ([hold_op]), never first
   unfolded to the function of its instance, so that it is the term the source holds, in the evaluated positions
   as in a match's return predicate or a dependent field's type; any other such application unfolds. The form [f]
   of an [Op] is built uncharged ([op_fun]), that of a [Div] or a [Rem] charged. *)
and class_arm st ls ev depth c h k u args =
  let form = nat_form st ls.ev_reader depth c in
  match held_form st form with
  | Some (z, a, b) ->
    let f = match form with Some (Op _) -> op_fun h args | _ -> C.app_ch st.ch h (C.sub_ch st.ch args 0 4) in
    (match form with
     | Some (Rem _) -> hold_op ~source:c st ls ev depth k f z a b
     | _ -> hold_op st ls ev depth k f z a b)
  | None -> unfold st ls ev depth c k u args

(* The operation [f fa fb] of head constant [k] and value function [z]: each operand evaluated to a literal or a
   held operation ([ev_nat]) and read by the evaluator's reader. The literal of its value when the value and both
   operands are below [hold_min] and both operands are literals; else the operation is held, as the round's
   representative of its form and operand values, a [%] too ([certify_mod] proves its value). An operand of no
   value is [stuck]: one that waits makes the operation wait with it ([f a b] is left as it is for this round, the
   round's wait set, and kept among the round's waiting operations, which a match, fixpoint, projection or
   operation over it waits on in turn); one that does not wait raises [Eval_stop], as a value of more than
   [max_bits] bits does. The hidden-operand guard's one exception ([note_hidden]): an operation of the [Gcd] row
   ([gcd_held]) sets no guard when its operands were evaluated inside the head step, whether this round holds it as its
   representative, computes its value here below [hold_min], or leaves it waiting. The guard is a kernel-time
   heuristic, not a soundness guard: it exists so the kernel is not asked to redo, without the evaluator's
   shortcuts, operand evaluation that no recorded step shows; the kernel and [rocqchk] check every generated
   lemma. [Nat.gcd] is exempt because a held [Nat.gcd] is certified in that round from Lean's own [Nat.gcd]
   lemmas ([Nat.gcd_rec], [Nat.gcd_zero_left], [Nat.gcd_zero_right]), which the kernel checks, so the kernel
   meets [Nat.gcd] at the head of both sides of the conversion (operands as written on one and as evaluated on
   the other) and never unfolds its well-founded recursion; a waiting [Nat.gcd] keeps [Nat.gcd] at the head of
   both sides in round 0 and is certified in a later round once its operands value; and a [Nat.gcd] whose
   operands and value are below [hold_min] is replaced by [nat_lit] and reduced directly by the kernel. Every
   other operation and comparison sets the guard. *)
and hold_op ?source st ls ev depth k f z fa fb =
  let replay = active_replay ev depth in
  match source, replay with
  | Some src, Some p when p.hr_watch_mod && Option.is_empty p.hr_mod ->
    let side c =
      C.tick st.ch 1;
      let child = new_replay ~watch_mod:false (depth + 1) c in
      ev.ev_replay <- Some child;
      let r = Fun.protect (fun () -> ev_nat st ls ev (depth + 1) c) ~finally:(fun () -> ev.ev_replay <- Some p) in
      replay_note st child r;
      r, child
    in
    let a, lhs = side fa in
    let b, rhs = side fb in
    let dst = hold_values st ls ev depth k f z a b in
    if a != fa && b != fb then begin
      C.tick st.ch 1;
      p.hr_mod <- Some { mr_src = src; mr_dst = dst; mr_fn = f; mr_lhs = lhs; mr_rhs = rhs }
    end else
      note_hidden st depth replay fa fb a b;
    dst
  | _ ->
    let a = ev_nat st ls ev (depth + 1) fa in
    let b = ev_nat st ls ev (depth + 1) fb in
    note_hidden ~exempt:(fun () -> mem_const st k (gcd_held ls)) st depth replay fa fb a b;
    hold_values st ls ev depth k f z a b

and hold_values st ls ev depth k f z a b =
  match (value st ls.ev_reader depth a, value st ls.ev_reader depth b) with
  | Some va, Some vb -> (
    match z va vb with
    | Some v when below_hold [ va; vb; v ] && is_literal st (depth + 1) a && is_literal st (depth + 1) b ->
      nat_lit st v
    | Some _ ->
      ev.ev_held_eval <- true;
      held_rep st ev depth k f a b (C.app_ch st.ch f [| a; b |]) va vb
    | None -> raise Eval_stop)
  | va, vb ->
    if Option.is_empty va then stuck st ls ev (depth + 1) a;
    if Option.is_empty vb then stuck st ls ev (depth + 1) b;
    let t = C.app_ch st.ch f [| a; b |] in
    ev.ev_waiting <- t :: ev.ev_waiting;
    t

(* Small literal comparisons are converted directly; other valued comparisons are held and certified. *)
and compare_arm st ls ev depth h k u args =
  let a = ev_nat st ls ev (depth + 1) args.(0) in
  let b = ev_nat st ls ev (depth + 1) args.(1) in
  note_hidden st depth (active_replay ev depth) args.(0) args.(1) a b;
  let small x =
    if is_literal st (depth + 1) x then
      match value st ls.ev_reader depth x with Some v when below_hold [ v ] -> Some v | Some _ | None -> None
    else None
  in
  match (small a, small b) with
  | Some va, Some vb -> (
    match bool_ctor ls (if mem_const st k ls.beqs then Z.equal va vb else Z.leq va vb) with
    | Some t -> t
    | None ->
      let args = [| a; b |] in
      unfold st ls ev depth (C.app_ch st.ch h args) k u args)
  | _ when Option.is_empty ls.bool || not (UVars.Instance.is_empty u) || not (bits_on st) -> raise Eval_stop
  | _ -> (
    match (value st ls.ev_reader depth a, value st ls.ev_reader depth b) with
    | Some va, Some vb ->
      ev.ev_held_eval <- true;
      let t = C.app_ch st.ch h [| a; b |] in
      let r = held_rep st ev depth k h a b t va vb in
      if r == t then ev.ev_cmps <- t :: ev.ev_cmps;
      r
    | va, vb ->
      if Option.is_empty va then stuck st ls ev (depth + 1) a;
      if Option.is_empty vb then stuck st ls ev (depth + 1) b;
      let t = C.app_ch st.ch h [| a; b |] in
      ev.ev_waiting <- t :: ev.ev_waiting;
      t)

(* The constant [k] at [u] applied to [args] ([c]): its body applied to them and reduced on, or [c] itself when it
   has no body (an axiom, an opaque constant, a primitive). *)
and unfold st ls ev depth c k u args =
  match C.const_decl st.ch k with
  | Some cb -> (
    match C.def_body st.ch depth u cb with
    | Some body -> ev_head st ls ev depth (beta_app st depth body args)
    | None -> c)
  | None -> c

(* [ev_whnf], then a literal's [Nat_double] unfolded, one level deeper each, until a constructor heads it. *)
and ev_ctor st ls ev depth c =
  let c = ev_whnf st ls ev depth c in
  if is_double st c then
    match Constr.kind c with
    | Constr.App (h, args) -> (
      match Constr.kind h with
      | Constr.Const (k, u) -> (
        match Option.bind (C.const_decl st.ch k) (C.def_body st.ch depth u) with
        | Some body -> ev_ctor st ls ev (depth + 1) (beta_app st depth body args)
        | None -> c)
      | _ -> c)
    | _ -> c
  else c

(* The closed Nat term [c] evaluated to a literal of the importer's form or a held operation: [ev_whnf], and the
   argument of each [Nat_succ] the same, one level deeper each. A literal (of the importer's form, read from
   [is_literal]'s memo when it was read before) is its own value and is returned as it is; a run of [Nat_succ]
   is walked in one loop, its base evaluated at the depth its last [Nat_succ] has, and the run rebuilt only when
   the base changed, so that no suffix of a run is asked whether it is a literal and no suffix goes through the
   round's memo. *)
and ev_nat st ls ev depth c =
  if is_literal st depth c then c
  else begin
    let c' = ev_whnf st ls ev depth c in
    if c' != c && is_literal st depth c' then c'
    else
      match Constr.kind c' with
      | Constr.App (h, [| x |]) when is_nat_succ st.refs h -> map_succ_run st depth c' h x (ev_nat st ls ev)
      | _ -> c'
  end

(* The normal form of the closed term [c]: [ev_whnf], then each relevant argument of a constructor after its
   parameters the same, one level deeper each; a Nat by [ev_nat]. A constructor's parameters, a proof argument,
   a lambda's body and anything under a binder stay as they are. *)
let rec ev_nf st ls ev depth c =
  let c = ev_whnf st ls ev depth c in
  match ctor_app c with
  | Some ((ind, _), _, _) when Ind.CanOrd.equal ind st.refs.nt_nat -> ev_nat st ls ev depth c
  | Some (cstr, h, args) ->
    let npar, rel = ctor_info st ls cstr in
    let n = Array.length args in
    if n <> npar + Array.length rel then c
    else begin
      C.tick st.ch n;
      Constr.mkApp
        (h, Array.mapi (fun i a -> if i >= npar && rel.(i - npar) then ev_nf st ls ev (depth + 1) a else a) args)
    end
  | None -> c

(* The endpoints of a generated closed transport proof are fixed by its certificate. *)
let transport_proof st ls depth c =
  match Constr.kind c with
  | Constr.App (h, args) when Array.length args = 5 || Array.length args = 6 -> (
    match Constr.kind h with
    | Constr.Const (k, _) when Constant.CanOrd.equal k ls.lr.lr_transport_any ->
      C.closed st.ch depth c
    | Constr.Const (k, _) -> (
      match Constr.kind st.refs.nt_transport with
      | Constr.Const (r, _) when Constant.CanOrd.equal k r -> C.closed st.ch depth c
      | _ -> false)
    | _ -> false)
  | _ -> false

(* [c] with each held operation of [ops] (physically, wherever it stands: under binders, in a match's parameters
   and return predicate, a fixpoint's types and bodies, a constructor's parameters and proofs) replaced by
   [fill k n], [k] its index in [ops], [n] the binders above it. Each node visited charged, with one step for
   each operation it is compared with; a replacement is placed as it is (a literal or a [Rel]). No operation is an
   application of [Nat_succ] (each is headed by a constant, or is a held decision, of type [Decidable p]), and a
   literal of the importer's form holds none: a literal is returned as it is, read from [is_literal]'s memo once it
   has been read, compared with no operation; a run of [Nat_succ] that is not one is walked in a loop
   ([map_succ_run]), each application of it compared with no operation and not asked again, its base walked. *)
let fill_ops st ls depth ops c fill =
  let m = Array.length ops in
  let rec index c k =
    if k = m then -1
    else begin
      C.tick st.ch 1;
      if fst ops.(k) == c then k else index c (k + 1)
    end
  in
  let rec go depth n c =
    match Constr.kind c with
    | Constr.App (h, [| x |]) when is_nat_succ st.refs h ->
      if is_literal st depth c then c else map_succ_run st depth c h x (fun depth b -> go depth n b)
    | _ ->
      C.tick st.ch (C.node_steps c);
      C.check_depth depth;
      let k = index c 0 in
      if k >= 0 then fill k n
      else if transport_proof st ls depth c then c
      else Constr.map_with_binders succ (go (depth + 1)) n c
  in
  go depth 0 c

(* [c] with each closed Nat operation [ev_head] would hold (an [Op] of a row or a [Div]; a [Rem], or an operation
   over one, is held only where [ev_head] meets it, see [canon_held] and [held_ops]), wherever it stands, replaced by
   the round's representative of its form and operand values ([held_rep]), so that the casts of [ec_proof] abstract
   every occurrence of one held operation in one form together. Each node charged; the closedness of an operation
   by [C.closed], tested at an operation only: tested at each node, it would read again each suffix of a unary
   literal's successor chain, which share one slot of its memo, so that a literal of [n] successors would cost about
   [n * n] steps. A literal of the importer's form holds no operation: it is returned as it is, read from
   [is_literal]'s memo once it has been read; a run of [Nat_succ] that is not one is walked in a loop, each suffix
   not asked again. A held decision of the round is returned as it is, whatever its node ([held_ops] finds it by
   pointer), a step for each held decision it is compared with. *)
let rec ec_canon st ls ev depth c =
  if Option.has_some (find_fix_wait st ev c) then c else
  match Constr.kind c with
  | Constr.App (h, [| x |]) when is_nat_succ st.refs h ->
    if is_literal st depth c then c else map_succ_run st depth c h x (ec_canon st ls ev)
  | _ ->
    C.tick st.ch (C.node_steps c);
    C.check_depth depth;
    let replaced =
      if Option.has_some (find_dec st ev c) || transport_proof st ls depth c then Some c
      else if not (Constr.isApp c) then None
      else
        match nat_form st ls.ev_reader depth c with
        | Some (Rem _) -> None
        | form -> (
          match held_form st form with
          | Some (z, a, b) when C.closed st.ch depth c -> canon_held st ls ev depth c z a b
          | Some _ | None -> None)
    in
    (match replaced with Some r -> r | None -> Constr.map (ec_canon st ls ev (depth + 1)) c)

(* [c] = [f fa fb], of value function [z], held as [hold_op] holds it: when an operand or its value is [hold_min]
   or more or an operand is held (a representative of the round, [is_rep]); an operand that is a literal in
   another form ([OfNat.ofNat Nat 8 _]) or a small operation is no held operand, as [hold_op] evaluates both to
   literals. An operand's value read through a [%] is none ([value_no_rem]): a [%] reaches a representative only
   through [hold_op], where the evaluation evaluates it and [certify_mod] proves its value; what becomes of one in a
   parameter, a type or a proof is [held_ops]' rule of a [%]. The representative of [f] on the operands' values, [c]
   itself when neither operand changes. *)
and canon_held st ls ev depth c z fa fb =
  let h, args = Constr.decompose_app c in
  match Constr.kind h with
  | Constr.Const (k, _) -> (
    let a = ec_canon st ls ev (depth + 1) fa in
    let b = ec_canon st ls ev (depth + 1) fb in
    match (value_no_rem st ls.ev_reader depth a, value_no_rem st ls.ev_reader depth b) with
    | Some va, Some vb -> (
      match z va vb with
      | Some v when (not (below_hold [ va; vb; v ])) || is_rep st ev a || is_rep st ev b ->
        let n = Array.length args in
        let f = if n = 2 then h else C.app_ch st.ch h (C.sub_ch st.ch args 0 (n - 2)) in
        let t = if a == fa && b == fb then c else C.app_ch st.ch f [| a; b |] in
        Some (held_rep st ev depth k f a b t va vb)
      | Some _ | None -> None)
    | _ -> None)
  | _ -> None

(* The universe level of the type [ty] under [env], [ty] open or closed, its sort read by the bounded query
   ([C.type_of], then [C.expose_sort]): [Set], or the level of [Type@{l}]; [None] for any other sort, an algebraic
   universe, and a type whose sort the query does not read (a product, a sort). The importer gives every sort of
   a declaration one of the forms [SProp], [Set] and [Type@{l}] for one level [l] (src/lean.ml, [to_univ_level']
   and [sort_of_level]: a Lean universe expression, a maximum included, becomes one level of its own, and no
   [Prop] or [QSort] is made), so [Prop], [QSort] and an algebraic universe reach this test only through a sort
   that Rocq computes (a product's). *)
let type_level_in st env depth ty =
  match C.type_of st.ch env depth ty with
  | None -> None
  | Some s -> (
    match C.expose_sort st.ch env depth s with
    | Some Sorts.Set -> Some Univ.Level.set
    | Some (Sorts.Type u) -> Univ.Universe.level u
    | Some (Sorts.SProp | Sorts.Prop | Sorts.QSort _) | None -> None)

(* The same for a closed type. *)
let type_level st depth ty = type_level_in st st.ch.C.genv depth ty

(* Whether two normal forms are the same value: [`Same] for the same term, two Nat literals of the same value
   (the ordinary reader), or the same constructor with the same parameters and the same relevant arguments
   (proofs are irrelevant); [`Differ] for different constructors of one type or different Nat values;
   [`Unknown] otherwise. Each node compared charged ([C.equal]), the values memoized. *)
let rec nf_compare st ls depth x y =
  C.tick st.ch 1;
  C.check_depth depth;
  if C.equal st.ch depth x y then `Same
  else
    match (value st st.nat depth x, value st st.nat depth y) with
    | Some a, Some b -> if Z.equal a b then `Same else `Differ
    | _ -> (
      match (ctor_app x, ctor_app y) with
      | Some (cx, _, ax), Some (cy, _, ay) ->
        if not (Construct.CanOrd.equal cx cy) then (if Ind.CanOrd.equal (fst cx) (fst cy) then `Differ else `Unknown)
        else
          let npar, rel = ctor_info st ls cx in
          let n = Array.length ax in
          if n <> Array.length ay || n <> npar + Array.length rel then `Unknown
          else
            let rec fields i r =
              if i = n then r
              else if i < npar then fields (i + 1) (if C.equal st.ch (depth + 1) ax.(i) ay.(i) then r else `Unknown)
              else if not rel.(i - npar) then fields (i + 1) r
              else
                match nf_compare st ls (depth + 1) ax.(i) ay.(i) with
                | `Same -> fields (i + 1) r
                | `Differ -> `Differ
                | `Unknown -> fields (i + 1) `Unknown
            in
            fields 0 `Same
      | _ -> `Unknown)

(* The tree size of the terms [cs] of the evaluation, each at a place of its own in a proof the pass builds, paid in
   one charge for their sum before the places are built: those terms share their subterms (the final normal form
   holds a literal at every place an operation of its value stood, and a motive's body one at every place of an
   earlier operation), so that a proof built of them may hold far more nodes as a tree, which the kernel walks, than
   the walks that made them charged. *)
let pay_sum st depth cs =
  C.pay st.ch
    (List.fold_left
       (fun acc c -> match acc with None -> None | Some _ -> C.add_size acc (C.size st.ch depth c))
       (Some 0) cs)

(* [build ()], a proof [builder] builds of [nodes] nodes of its own and of the terms [places], each at a place of its
   own: the nodes charged and the terms paid ([pay_sum]) before it is built, then checked with the option on
   ([Check.check_built]: the proofs [given] are paid where they were built, the terms [own] by the lemma's
   statement). *)
let paid_build st depth builder ~nodes ?given ?own places build =
  let mark = Check.mark st.ch in
  C.tick st.ch nodes;
  pay_sum st depth places;
  let res = build () in
  Check.check_built builder ?given ?own (Check.charged_since st.ch mark) res

(* The statement [x = y] at the type [ty] of level [level] of a lemma ([lemma_statement]: a [Val_hole]'s lemma,
   [hole_lemma], and a lemma constant of a held decision, [val_lemma]): its [eq] application and [eq] at its level
   charged, its type [ty] paid at its place, and, with the option on, checked as [builder]'s
   ([Check.check_built]); [lemma_terms_ok] pays [x] and [y]. *)
let val_statement st depth builder ty level x y =
  let mark = Check.mark st.ch in
  C.tick st.ch 3;
  pay_sum st depth [ ty ];
  if Check.enabled () then
    ignore
      (Check.check_built builder ~given:[ x; y ] (Check.charged_since st.ch mark) (lemma_statement st.refs ty level x y))

(* The proof [proof] of [x = y] at [ty] (level [level]), two closed terms, as the lemma [x = y]: its statement charged
   ([val_statement]), and the file's lemma for those two terms, or one declared on first use with the proof [proof]
   ([eq_lemma_at]), as its constant, a node with no universe, charged when it is returned and, with the option on,
   checked as [val_lemma]'s ([Check.check_built]), so that a builder that places it pays nothing more for it
   ([decision_value]). [None] when [eq_lemma_at] gives none (a term not closed, or holding an undeclared universe);
   [Refused] when the kernel refuses the lemma. *)
let val_lemma_by st depth ty level x y proof =
  val_statement st depth "val_lemma (its statement)" ty level x y;
  Option.map
    (fun c ->
      let mark = Check.mark st.ch in
      C.tick st.ch 1;
      Check.check_built "val_lemma" (Check.charged_since st.ch mark) (Constr.mkConstU (c, UVars.Instance.empty)))
    (eq_lemma_at st depth ty level x y proof)

let val_lemma st depth ty level x y proof = val_lemma_by st depth ty level x y (fun () -> Some proof)

(* [e : x = y] at [ty] of level [level] turned into [y = x], at the nesting [depth] of its caller: its eleven nodes
   charged (eight, and the level of [eq], [eq_refl] and the cast, each a node of universe data), and the tree size of
   each term it places paid at each place, before it builds: [ty] four times (an argument, the motive's binder, in
   [eq] and in [eq_refl]), [x] three times (in the motive, an argument, in [eq_refl]) and [y] once; [x]'s three not
   when [own_x], the outer pair's own term, which the lemma's statement pays ([ec_eq_proof]). [e] is paid where it
   was built. *)
let eq_sym ?(own_x = false) st ls depth ty level x y e =
  let nt = st.refs in
  let inst = inst1 level in
  paid_build st depth "eq_sym" ~nodes:11 ~given:[ e ]
    ~own:(if own_x then [ x; x; x ] else [])
    ([ ty; ty; ty; ty; y ] @ if own_x then [] else [ x; x; x ])
    (fun () ->
      let eq = Constr.mkIndU (nt.nt_eq, inst) and refl = Constr.mkConstructU ((nt.nt_eq, 1), inst) in
      let motive = Constr.mkLambda (Context.nameR (Id.of_string "z"), ty, app eq [| ty; r1; x |]) in
      app (transport_any ls.lr level) [| ty; motive; x; y; e; app refl [| ty; x |] |])

(* A proof of [true = s] at Lean's [Bool] for a held [s], a [decide p inst] of value [true], through Lean's
   [decide_eq_true p inst proof], at the nesting [depth] of its caller; [None] with no Lean [Bool] or no
   [decide_eq_true]. Its two nodes ([e]'s application and constant) charged and [p] and [inst] paid at their places
   ([proof] where it was built, a lemma's constant in it by [nat_lemma]); [eq_sym] pays its own. *)
let decide_lemma st ls depth s proof =
  match (Constr.kind s, ls.bool, ls.decide_thms) with
  | Constr.App (_, [| p; inst |]), Some (ind, blevel), k :: _ ->
    let bty = Constr.mkIndU (ind, UVars.Instance.empty) in
    let tt = Constr.mkConstructU ((ind, 2), UVars.Instance.empty) in
    let e =
      paid_build st depth "decide_lemma" ~nodes:2 ~given:[ proof ] [ p; inst ] (fun () ->
          app (Constr.mkConstU (k, UVars.Instance.empty)) [| p; inst; proof |])
    in
    Some (bty, blevel, eq_sym st ls depth bty blevel s tt e)
  | _ -> None

let rel_annot n = Context.make_annot (Name (Id.of_string n)) Sorts.Relevant

let irr_annot n = Context.make_annot (Name (Id.of_string n)) Sorts.Irrelevant

(* a proof of [false = s] at Lean's [Bool] for a held [s] = [decide p inst] of
   value false, from [r : p -> False], at the nesting [depth] of its caller:
   [match inst as z return false = decide p z with isFalse h => eq_refl false | isTrue h => <False of [r h]>],
   whose [isFalse] branch the kernel reduces to [false = false] and whose [isTrue] branch would be [false = true],
   eliminated from Lean's [False]. Charge 25 fixed nodes (one for the outer match, seven in its predicate,
   five in the reflexive branch and twelve in the contradictory branch), plus the match and constructor
   instances of [du]. Pay [dh] twice, [p] four times and [inst] once; [r] is paid where it was built. *)
let decide_false_lemma st ls depth s r =
  let nt = st.refs and env = st.ch.C.genv in
  match (Constr.kind s, ls.bool, ls.decidable, ls.lfalse) with
  | Constr.App (dh, [| p; inst |]), Some (bind, blevel), Some (dind, du), Some lfalse ->
    let bty = Constr.mkIndU (bind, UVars.Instance.empty) in
    let ff = Constr.mkConstructU ((bind, 1), UVars.Instance.empty) in
    let binst = inst1 blevel in
    let eqb x y = app (Constr.mkIndU (nt.nt_eq, binst)) [| bty; x; y |] in
    let e =
      paid_build st depth "decide_false_lemma" ~nodes:(25 + (2 * C.instance_size du)) ~given:[ r ]
        [ dh; dh; p; p; p; p; inst ] (fun () ->
          let decide_of z = app dh [| p; z |] in
          let ctor i arg = app (Constr.mkConstructU ((dind, i), du)) [| p; arg |] in
          let dci = Inductiveops.make_case_info env dind Constr.RegularStyle in
          let fci = Inductiveops.make_case_info env lfalse Constr.RegularStyle in
          let ret = (([| rel_annot "z" |], eqb ff (decide_of r1)), Sorts.Irrelevant) in
          (* the [isTrue h] branch: [h] is [Rel 2] under the [False] match's own binder *)
          let target = eqb ff (decide_of (ctor 2 (Constr.mkRel 2))) in
          let absurd =
            Constr.mkCase
              ( fci,
                UVars.Instance.empty,
                [||],
                (([| irr_annot "x" |], target), Sorts.Irrelevant),
                Constr.NoInvert,
                app r [| r1 |],
                [||] )
          in
          let br_false =
            ([| irr_annot "h" |], app (Constr.mkConstructU ((nt.nt_eq, 1), binst)) [| bty; ff |])
          in
          let br_true = ([| irr_annot "h" |], absurd) in
          Constr.mkCase (dci, du, [| p |], ret, Constr.NoInvert, inst, [| br_false; br_true |]))
    in
    Some (bty, blevel, e)
  | _ -> None

(* The nodes [compare_lemma] makes of its own: [bool_of_toN]'s application, its constant and level, [Bool], its
   two constructors, [N.eqb] or [N.leb], and [eq_refl l] (its application, [eq_refl] and [Bool]), ten; the
   hypothesis [beq_toN] or [ble_toN] applied, its constant and level, [Bool] and the two constructors, six; its
   four defining equations: [eq_refl] applied at [Bool] to a constructor, four, twice under one lambda with its
   binder type [Nat], six each, and under two lambdas with their binder types, ten, its application of [f] to the
   two variables counting three of them. *)
let compare_nodes = 42

(* A proof of [l = s] at Lean's [Bool] for a held [s] = [f a b], Lean's [Nat.beq] or [Nat.ble] on two operands
   that the evaluator's reader values, of value [l] ([compare_arm]), at the nesting [depth] of its caller: src/Lean.v's
   [bool_of_toN] at [Bool]'s level, its hypothesis [beq_toN] or [ble_toN] on [f] with [f]'s four defining equations
   closed by [Logic.eq_refl], the reader's certificates of [a] and [b] (as [le_proof]'s), and [N.eqb] or [N.leb] on
   their binary literals, which the kernel computes ([eq_refl l]); [None] with no Lean [Bool] or no certificate.
   Its [compare_nodes] nodes charged and [l] twice, [f] three times, [a], [b] and the two binary literals paid at
   their places, before it is built; the certificates are paid where they were built. *)
let compare_lemma st ls depth s l =
  let nt = st.refs and lr = ls.lr in
  let h, args = Constr.decompose_app s in
  match (ls.bool, Constr.kind h, args) with
  | Some (ind, blevel), Constr.Const (k, u), [| a; b |] when UVars.Instance.is_empty u -> (
    match (certify st ls.ev_reader depth a, certify st ls.ev_reader depth b) with
    | Some (va, pa, _), Some (vb, pb, _) ->
      let beq = mem_const st k ls.beqs in
      let na = n_literal nt va and nb = n_literal nt vb in
      let bty = Constr.mkIndU (ind, UVars.Instance.empty) in
      Some
        ( bty,
          blevel,
          paid_build st depth "compare_lemma" ~nodes:compare_nodes ~given:[ pa; pb ] [ l; l; h; h; h; a; b; na; nb ]
            (fun () ->
              let inst = inst1 blevel in
              let tt = Constr.mkConstructU ((ind, 2), UVars.Instance.empty)
              and ff = Constr.mkConstructU ((ind, 1), UVars.Instance.empty) in
              let refl x = app nt.nt_refl [| bty; x |] in
              (* f 0 0, f 0 (S m), f (S n) 0, and f (S n) (S m) = f n m *)
              let eqs =
                [| refl tt; lam1 nt (refl (if beq then ff else tt)); lam1 nt (refl ff); lam2 nt (refl (app h [| r2; r1 |])) |]
              in
              let hyp =
                app
                  (Constr.mkConstU ((if beq then lr.lr_beq_toN else lr.lr_ble_toN), inst))
                  (Array.append [| bty; tt; ff; h |] eqs)
              in
              app
                (Constr.mkConstU (lr.lr_bool_of_toN, inst))
                [| bty; tt; ff; l; h; (if beq then lr.lr_eqb else lr.lr_leb); hyp; a; b; na; nb; pa; pb; refl l |]) )
    | _ -> None)
  | _ -> None

(* A proof of [N_0 = v] at [ty] (src/Lean.v's [eq] at [level]) from the rounds of a side ([ec_eval]); [None] when
   the lemma of a held operation is not generated (no certificate, no [decide_eq_true]); [Refused] when the kernel
   refuses one. Each motive's comparisons are charged before it is built ([fill_ops] charges its walk), and the tree
   size of [v] in [eq_refl] and of each motive's body and [v] before the place is built ([pay_sum]). *)
let ec_proof st ls depth ty level v rounds =
  let nt = st.refs in
  let inst = inst1 level in
  let eq = Constr.mkIndU (nt.nt_eq, inst) and refl = Constr.mkConstructU ((nt.nt_eq, 1), inst) in
  let step p (n, ops, lits) =
    let m = Array.length ops in
    (* [p : N[lits] = v]: each held operation cast back in, the later ones already, the earlier ones still at
       their literal *)
    let rec cast p j =
      if j < 0 then Some p
      else begin
        let s, hv = ops.(j) in
        let l = lits.(j) in
        C.tick st.ch m;
        let body =
          fill_ops st ls depth ops n (fun k b ->
              if k < j then lits.(k) else if k = j then Constr.mkRel (b + 1) else fst ops.(k))
        in
        (* the cast of a held operation of value at Lean's [Bool] along [e : l = s]: seven nodes (the application,
           the cast and its level, the motive's lambda, [eq]'s application, [eq] and its level) and [body], [v],
           [bty] twice, [ty], [l], [s] at their places *)
        let bool_cast builder = function
          | None -> None
          | Some (bty, blevel, e) ->
            cast
              (paid_build st depth builder ~nodes:7 ~given:[ e; p ] [ body; v; bty; bty; ty; l; s ] (fun () ->
                   let motive = Constr.mkLambda (Context.nameR (Id.of_string "z"), bty, app eq [| ty; body; v |]) in
                   app (transport_any ls.lr blevel) [| bty; motive; l; s; e; p |]))
              (j - 1)
        in
        match hv with
        | HNat _ -> (
          (* seven nodes (the application, [sprop_transport], the motive's lambda and binder, [eq]'s application,
             [eq] and its level) and [body], [v], [ty], [l], [s] at their places; the lemma's constant by
             [nat_lemma] *)
          let mark = Check.mark st.ch in
          C.tick st.ch 7;
          pay_sum st depth [ body; v; ty; l; s ];
          let paid = Check.charged_since st.ch mark in
          match nat_lemma st ls.ev_reader depth l s with
          | None -> None
          | Some lemma ->
            let motive = Constr.mkLambda (Context.nameR (Id.of_string "z"), nat_type nt, app eq [| ty; body; v |]) in
            cast
              (Check.check_built "ec_proof (HNat)" ~given:[ p; lemma ] paid
                 (app nt.nt_transport [| motive; l; s; lemma; p |]))
              (j - 1))
        | HDec (true, proof) -> bool_cast "ec_proof (HDec)" (decide_lemma st ls depth s proof)
        | HDec (false, r) -> bool_cast "ec_proof (HDec false)" (decide_false_lemma st ls depth s r)
        | HBool _ -> bool_cast "ec_proof (HBool)" (compare_lemma st ls depth s l)
        | HInst (_, e, dty, dlevel) -> bool_cast "ec_proof (HInst)" (Some (dty, dlevel, e))
      end
    in
    cast p (m - 1)
  in
  (* [eq_refl], its level and its application; [v] and [ty] at their places *)
  let p0 = paid_build st depth "ec_proof (eq_refl)" ~nodes:3 [ v; ty ] (fun () -> app refl [| ty; v |]) in
  List.fold_right (fun r acc -> Option.bind acc (fun p -> step p r)) rounds (Some p0)

let is_nonneg ls ind = match ls.nonneg with Some i -> Ind.CanOrd.equal i ind | None -> false

(* Whether [k] applied to [args] is Lean's [Dvd.dvd Nat Nat.instDvd a b]; each comparison charged. *)
let is_nat_dvd st ls k args =
  Array.length args = 4 && mem_const st k ls.dvds && is_nat_ind st.refs args.(0)
  && match Constr.kind args.(1) with Constr.Const (i, _) -> mem_const st i ls.instdvds | _ -> false

(* A proof of [a ∣ b] at Nat ([args] those of Lean's [Dvd.dvd Nat Nat.instDvd a b], [a] positive), by the
   evaluator's reader: [Exists.intro] with the witness [b / a] and a Nat lemma, the proposition reduced
   ([reduced ()]) to Lean's [Exists]. *)
let dvd_proof st ls depth args reduced =
  match (value st ls.ev_reader depth args.(2), value st ls.ev_reader depth args.(3)) with
  | Some a, Some b when Z.sign a > 0 && Z.equal (Z.rem b a) Z.zero -> (
    match reduced () with
    | Some (eh, [| ety; epred |]) -> (
      match Constr.kind eh with
      | Constr.Ind (ind, u) -> (
        let c = nat_lit st (Z.div b a) in
        match Constr.decompose_app (beta_app st depth epred [| c |]) with
        | _, [| _; x; y |] ->
          Option.map
            (fun e ->
              (* two nodes and the constructor's universe data, and [ety], [epred] and the witness [c] paid at their
                 places *)
              paid_build st depth "dvd_proof" ~nodes:(2 + C.instance_size u) ~given:[ e ] [ ety; epred; c ] (fun () ->
                  app (Constr.mkConstructU ((ind, 1), u)) [| ety; epred; c; e |]))
            (nat_lemma st ls.ev_reader depth x y)
        | _ -> None)
      | _ -> None)
    | Some _ | None -> None)
  | _ -> None

(* A proof of src/Lean.v's [Nat_le x y] by the evaluator's reader's certificates ([le_of_toN]). *)
let le_proof st ls depth x y =
  match (certify st ls.ev_reader depth x, certify st ls.ev_reader depth y) with
  | Some (vx, px, _), Some (vy, py, _) when Z.leq vx vy ->
    (* [le_of_toN]'s nodes, [x], [y] and the two binary literals paid at their places *)
    let nx = n_literal st.refs vx and ny = n_literal st.refs vy in
    Some
      (paid_build st depth "le_proof" ~nodes:le_of_toN_nodes ~given:[ px; py ] [ x; y; nx; ny ] (fun () ->
           le_of_toN st ls.lr x y nx ny px py))
  | _ -> None

(* A proof of [ctor = s] at [dty] = Lean's [Decidable p] (src/Lean.v's [eq] at [dlevel]), [s] closed of that type,
   [ctor] = [isTrue p h] when [holds] ([h : p]), else [isFalse p h] ([h : Not p]), at the nesting [depth] of its
   caller, with [ctor]: a match on [s] whose branch of [ctor]'s constructor is [eq_refl ctor] (its argument and [h]
   prove one SProp, so the two constructors are convertible), the other branch Lean's [False] (from [h] and that
   branch's argument) eliminated into the branch's type. [dind] and [du] are Lean's [Decidable] and its instance,
   [lfalse] Lean's [False]. Its 29 nodes and eight times [du]'s universe data (the two matches; two [eq] and one
   [eq_refl], each applied, with its level; four applied constructors of [Decidable]; three [Decidable p]; the
   [False] proof's application and [Rel]; two more [Rel]) charged, and each term it places paid at its place: [p]
   eight times (the match's parameter, two in its return type, two in [eq_refl ctor], three in the other branch's
   type), [s] once, and [h] at three of its four places (the return type, [eq_refl ctor], the other branch's type
   and its [False] proof), the fourth paid where [h] was built. *)
let decision_lemma st depth dind du lfalse dty dlevel p holds h s =
  let env = st.ch.C.genv and nt = st.refs in
  let inst = inst1 dlevel in
  let eqd x y = app (Constr.mkIndU (nt.nt_eq, inst)) [| dty; x; y |] in
  let mk i arg = app (Constr.mkConstructU ((dind, i), du)) [| p; arg |] in
  let ctor = mk (if holds then 2 else 1) h in
  let e =
    paid_build st depth "decision_lemma" ~nodes:(29 + (8 * C.instance_size du)) ~given:[ h ]
      [ p; p; p; p; p; p; p; p; s; h; h; h ] (fun () ->
        let refl = app (Constr.mkConstructU ((nt.nt_eq, 1), inst)) [| dty; ctor |] in
        (* the other constructor's branch, its argument [Rel 1]: [False], eliminated into [ctor = other p (Rel 1)] *)
        let absurd other =
          let fci = Inductiveops.make_case_info env lfalse Constr.RegularStyle in
          let f = if holds then app (Constr.mkRel 1) [| h |] else app h [| Constr.mkRel 1 |] in
          let target = eqd ctor (mk other (Constr.mkRel 2)) in
          Constr.mkCase
            (fci, UVars.Instance.empty, [||], (([| irr_annot "x" |], target), Sorts.Irrelevant), Constr.NoInvert, f, [||])
        in
        let dci = Inductiveops.make_case_info env dind Constr.RegularStyle in
        let ret = (([| rel_annot "d" |], eqd ctor (Constr.mkRel 1)), Sorts.Irrelevant) in
        let br_false = ([| irr_annot "h" |], if holds then absurd 1 else refl) in
        let br_true = ([| irr_annot "h" |], if holds then refl else absurd 2) in
        Constr.mkCase (dci, du, [| p |], ret, Constr.NoInvert, s, [| br_false; br_true |]))
  in
  (ctor, e)

(* A proof of [Int.NonNeg n -> False] for [n] = Lean's [Int.negSucc m] ([iind] Lean's [Int] at [iu], [nnind] its
   [NonNeg] at [nnu], [lfalse] Lean's [False]), at the nesting [depth] of its caller:
   [fun h => match h in NonNeg i return F i with mk k => eq_refl k], [F i] = [match i with ofNat k => k = k |
   negSucc _ => False], so that [F n] is [False]. Its 20 nodes, twice [nnu]'s and once [iu]'s universe data (the
   lambda; [NonNeg n]'s application and type; the two matches and their scrutinees; [SProp]; [k = k] and [eq_refl k]
   at Nat, each applied, with its level, [Nat] and its [Rel]s; [False]) charged, and [n] paid at its place. *)
let refute_nonneg st depth nnind nnu iind iu lfalse n =
  let env = st.ch.C.genv and nt = st.refs in
  paid_build st depth "refute_nonneg" ~nodes:(20 + (2 * C.instance_size nnu) + C.instance_size iu) [ n ] (fun () ->
      let ici = Inductiveops.make_case_info env iind Constr.RegularStyle in
      let nci = Inductiveops.make_case_info env nnind Constr.RegularStyle in
      let lf = Constr.mkIndU (lfalse, UVars.Instance.empty) in
      let f_of i =
        Constr.mkCase
          ( ici,
            iu,
            [||],
            (([| rel_annot "i" |], Constr.mkSort Sorts.sprop), Sorts.Relevant),
            Constr.NoInvert,
            i,
            [| ([| rel_annot "k" |], eq_nat nt (Constr.mkRel 1) (Constr.mkRel 1)); ([| rel_annot "k" |], lf) |] )
      in
      let body =
        Constr.mkCase
          ( nci,
            nnu,
            [||],
            (([| rel_annot "i"; irr_annot "h" |], f_of (Constr.mkRel 2)), Sorts.Irrelevant),
            Constr.NoInvert,
            Constr.mkRel 1,
            [| ([| rel_annot "k" |], app (Constr.mkConstructU ((nt.nt_eq, 1), eq_inst)) [| nat_type nt; Constr.mkRel 1 |]) |]
          )
      in
      Constr.mkLambda (irr_annot "h", app (Constr.mkIndU (nnind, nnu)) [| n |], body))

(* The value of the held decision [s] of proposition [p] when the outer pair valued it before ([ls.valued],
   [decision_value]): each entry looked at charged a step, its scrutinee and proposition compared ([C.equal]), as
   [find_cached] reads the file's lemmas; then the place of its proof paid, the lemma's constant one node, a proof that
   is no constant its tree ([pay_sum]), and, with the option on, checked as [find_valued]'s ([Check.check_built]), so
   that the cast that places it ([ec_proof]'s [HInst] arm) pays nothing more for it. *)
let find_valued st ls depth s p =
  let rec find = function
    | [] -> None
    | d :: rest ->
      C.tick st.ch 1;
      if C.equal st.ch depth s d.ds && C.equal st.ch depth p d.dp then Some d else find rest
  in
  Option.map
    (fun d ->
      let mark = Check.mark st.ch in
      if d.dconst then C.tick st.ch 1 else pay_sum st depth [ d.dproof ];
      let e = Check.check_built "find_valued" (Check.charged_since st.ch mark) d.dproof in
      HInst (d.dctor, e, d.ddty, d.dlevel))
    (find ls.valued)

(* [h : eq ty x y] carried along a closed function [f] into [eq fty (f x) (f y)] (of level [flevel]), at the
   nesting [depth] of its caller: the cast of [eq_refl (f x)] along [h], its motive [fun z => f x = f z]. Twelve
   nodes (the application, the cast and its level, the motive's lambda, [eq]'s application, [eq] and its level, the
   application of [f] to the variable and the variable, [eq_refl]'s application, [eq_refl] and its level) charged,
   and [ty] twice, [fty] twice, [f x] twice, [f], [x] and [y] paid at their places; [h] is paid where it was
   built. [f], [x] and [y] are closed, so none needs a lift under the motive's binder. *)
let cong_eq st ls depth ty level fty flevel f h x y =
  let nt = st.refs in
  let fx = C.app_ch st.ch f [| x |] in
  paid_build st depth "cong_eq" ~nodes:12 ~given:[ h ] [ ty; ty; fty; fty; fx; fx; f; x; y ] (fun () ->
      let motive =
        Constr.mkLambda
          (rel_annot "z", ty, lemma_statement nt fty flevel fx (C.app_ch st.ch f [| r1 |]))
      in
      let refl = app (Constr.mkConstructU ((nt.nt_eq, 1), inst1 flevel)) [| fty; fx |] in
      (* the cast is at [ty], the motive's own type: [P x] is [f x = f x], [P y] is [f x = f y] *)
      app (transport_any ls.lr level) [| ty; motive; x; y; h; refl |])

(* [ab : a = b] and [bc : b = c] at [ty] of level [level] joined into [a = c], at the nesting [depth] of its
   caller: [ab] cast along [bc], its motive [fun z => a = z]. Nine nodes (the application, the cast and its level,
   the motive's lambda, [eq]'s application, [eq] and its level, the variable, and one for the motive's binder
   type) charged, and [ty] three times, [a] twice, [b] and [c] paid at their places; [ab] and [bc] where they were
   built. [a] is closed, so it needs no lift under the binder. *)
let trans_eq st ls depth ty level a b c ab bc =
  paid_build st depth "trans_eq" ~nodes:9 ~given:[ ab; bc ] [ ty; ty; ty; a; a; b; c ] (fun () ->
      let motive = Constr.mkLambda (rel_annot "z", ty, lemma_statement st.refs ty level a r1) in
      app (transport_any ls.lr level) [| ty; motive; b; c; bc; ab |])

(* A kernel-checked adjacent edge of a head replay. The proof has three fixed nodes, the type and its
   endpoint. [val_lemma] pays the statement and constant. A rejected edge is optional work, not a cast. *)
let replay_edge st depth ty level a b =
  let pr =
    paid_build st depth "replay_edge" ~nodes:3 [ ty; b ] (fun () ->
        app (Constr.mkConstructU ((st.refs.nt_eq, 1), inst1 level)) [| ty; b |])
  in
  val_lemma st depth ty level a b pr

(* Compose adjacent edges. Do not ask conversion to compare non-adjacent states. *)
let replay_path st ls depth ty level p edge =
  let rec join first a ab = function
    | [] -> Some (a, ab)
    | b :: rest ->
      C.tick st.ch 1;
      Option.bind (edge a b) (fun bc ->
          join first b (trans_eq st ls depth ty level first a b ab bc) rest)
  in
  if not p.hr_finished || p.hr_overflow then None
  else begin
    C.tick st.ch p.hr_count;
    match List.rev p.hr_rev with
    | a :: b :: rest when a == p.hr_start ->
      Option.bind (edge a b) (fun ab -> join a b ab rest)
    | _ -> None
  end

(* The modulus has two closed Nat arguments, so each operand equality can be lifted without changing the
   other's domain. The two contexts have just one hole each; [cong_eq] pays the resulting applications. *)
let replay_mod_edge st ls depth ty level m =
  let nat = nat_type st.refs in
  let nat_level = Univ.Level.set in
  let operand p = replay_path st ls depth nat nat_level p (replay_edge st depth nat nat_level) in
  let left = m.mr_lhs.hr_start and right = m.mr_rhs.hr_start and fn = m.mr_fn in
  if not (is_nat_ind st.refs ty && C.closed st.ch depth fn && C.closed st.ch depth left
          && C.closed st.ch depth right)
  then None
  else
    Option.bind (operand m.mr_lhs) (fun (l, el) ->
        Option.bind (operand m.mr_rhs) (fun (r, er) ->
            let last = C.app_ch st.ch fn [| l; r |] in
            if not (C.equal st.ch depth last m.mr_dst) then None
            else
              let context left other =
                paid_build st depth "replay_mod_context" ~nodes:3 [ nat; fn; other ] (fun () ->
                    Constr.mkLambda
                      (rel_annot "z", nat, app fn (if left then [| r1; other |] else [| other; r1 |])))
              in
              C.tick st.ch 1;
              let e1 = cong_eq st ls depth nat nat_level nat nat_level (context true right) el left l in
              C.tick st.ch 1;
              let e2 = cong_eq st ls depth nat nat_level nat nat_level (context false l) er right r in
              let mid = C.app_ch st.ch fn [| l; right |] in
              let eq = trans_eq st ls depth ty level m.mr_src mid m.mr_dst e1 e2 in
              val_lemma st depth ty level m.mr_src m.mr_dst eq))

let replay_min = 16

(* A long path through a decision, or the recorded modulus edge. The optional ledger leaves room for the
   original conversion if the path is incomplete, the proof is refused, or the replay is too expensive.
   A cached lemma [w = n] with the requested carrier and level needs no path construction. On a miss, a
   bound on the unconditional path costs can decline before any proof is built. *)
let replay_value st ls depth ty level w n v old p =
  C.with_replay st.ch (fun () ->
      let rec has_decision = function
        | [] -> false
        | c :: rest ->
          C.tick st.ch 1;
          (match ls.decidable, Constr.kind (fst (Constr.decompose_app c)) with
           | Some (ind, _), Constr.Case (ci, _, _, _, _, _, _) when Ind.CanOrd.equal ind ci.Constr.ci_ind -> true
           | _ -> has_decision rest)
      in
      if not p.hr_finished || p.hr_overflow ||
         not (Option.has_some p.hr_mod || (p.hr_count >= replay_min && has_decision p.hr_rev))
      then None
      else
        match p.hr_rev with
        | last :: _ when C.equal st.ch depth last n -> (
          let edge a b =
            match p.hr_mod with
            | Some m when m.mr_src == a && m.mr_dst == b -> replay_mod_edge st ls depth ty level m
            | Some _ | None -> replay_edge st depth ty level a b
          in
          let lower_bound () =
            let size c = C.size st.ch depth c in
            (* Each ordinary edge pays for its reflexivity proof and statement header even on a cache hit.
               For a modulus edge we can count just its final transitivity proof and statement header.
               Every join pays both endpoints, regardless of how its two premises were obtained. *)
            let sty = size ty in
            let edge_fixed = C.add_size (Some 6) (C.add_size sty sty) in
            let join_fixed =
              let sw = size w in
              C.add_size (Some 10) (C.add_size (C.add_size sty (C.add_size sty sty)) (C.add_size sw sw))
            in
            let rec go acc sa = function
              | [] -> acc
              | b :: rest ->
                let sb = size b in
                let edge = C.add_size edge_fixed sb in
                let join = C.add_size join_fixed (C.add_size sa sb) in
                go (C.add_size acc (C.add_size edge join)) sb rest
            in
            C.tick st.ch p.hr_count;
            match List.rev p.hr_rev with
            | a :: b :: rest when a == p.hr_start ->
              let sb = size b in
              go (C.add_size (Some p.hr_count) (C.add_size edge_fixed sb)) sb rest
            | _ -> None
          in
          let path () =
            match lower_bound () with
            | Some b when b <= st.ch.C.replay_left -> Option.map snd (replay_path st ls depth ty level p edge)
            | Some _ | None -> None
          in
          try
            Option.bind (val_lemma_by st depth ty level w n path) (fun wn ->
                val_lemma st depth ty level w v (trans_eq st ls depth ty level w n v wn old))
          with Refused -> None)
        | _ -> None)

(* [e : eq Bool false true] at Lean's [Bool] ([bind] at level [blevel]) turned into Lean's [False] ([lfalse]), at
   the nesting [depth] of its caller: [eq_refl Nat_zero] cast along [e], its motive [fun z => match z with false =>
   Nat_zero = Nat_zero | true => False], whose value at [false] is an SProp the [eq_refl] inhabits and at [true] is
   [False]. Charge thirteen fixed nodes and five for [eq_refl Nat_zero]. Pay the two [Bool] occurrences,
   the endpoints and the [False] branch at their places; [e] was paid where it was built. *)
let bool_absurd st ls depth lfalse bind blevel e =
  let nt = st.refs and env = st.ch.C.genv in
  let bty = Constr.mkIndU (bind, UVars.Instance.empty) in
  let ff = Constr.mkConstructU ((bind, 1), UVars.Instance.empty) in
  let tt = Constr.mkConstructU ((bind, 2), UVars.Instance.empty) in
  let lf = Constr.mkIndU (lfalse, UVars.Instance.empty) in
  let base = app (Constr.mkConstructU ((nt.nt_eq, 1), eq_inst)) [| nat_type nt; nat_zero nt |] in
  paid_build st depth "bool_absurd" ~nodes:(13 + 5) ~given:[ e ] [ bty; bty; ff; tt; lf ] (fun () ->
      let bci = Inductiveops.make_case_info env bind Constr.RegularStyle in
      let motive =
        Constr.mkLambda
          ( rel_annot "z",
            bty,
            Constr.mkCase
              ( bci,
                UVars.Instance.empty,
                [||],
                (([| rel_annot "b" |], Constr.mkSort Sorts.sprop), Sorts.Relevant),
                Constr.NoInvert,
                r1,
                [| ([||], eq_nat nt (nat_zero nt) (nat_zero nt)); ([||], lf) |] ) )
      in
      app (transport_any ls.lr blevel) [| bty; motive; ff; tt; e; base |])

(* A proof of [eq Nat x y -> False] (Lean's [False]) for two closed Nat terms [x] and [y] of different values, at
   the nesting [depth] of its caller, through Lean's own [Nat.beq] and its binary certificates: [compare_lemma]
   proves [false = Nat.beq x y] and [true = Nat.beq x x], each through binary [N], so neither comparison is
   computed on the unary [Nat]; [cong_eq] carries the hypothesis along [Nat.beq x] into [Nat.beq x x = Nat.beq x
   y], and [trans_eq] joins the three into [false = true], which [bool_absurd] turns into [False]. [None] with no
   Lean [Bool], no [Nat.beq] in the export, or no certificate for an operand. The lambda's four nodes (itself,
   [eq]'s application, [eq] and its level) are charged and [Nat], [x] and [y] paid at their places. *)
let refute_eq_nat st ls depth lfalse x y =
  let nt = st.refs in
  match (ls.bool, ls.beqs) with
  | Some (bind, blevel), k :: _ -> (
    let bty = Constr.mkIndU (bind, UVars.Instance.empty) in
    let ff = Constr.mkConstructU ((bind, 1), UVars.Instance.empty) in
    let tt = Constr.mkConstructU ((bind, 2), UVars.Instance.empty) in
    let beqx = C.app_ch st.ch (Constr.mkConstU (k, UVars.Instance.empty)) [| x |] in
    let sxy = C.app_ch st.ch beqx [| y |] and sxx = C.app_ch st.ch beqx [| x |] in
    match (compare_lemma st ls depth sxy ff, compare_lemma st ls depth sxx tt) with
    | Some (_, _, cf), Some (_, _, ct) ->
      let nty = nat_type nt in
      Some
        (paid_build st depth "refute_eq_nat" ~nodes:4 ~given:[ cf; ct ] [ nty; x; y ] (fun () ->
             (* under the binder: [h : eq Nat x y] is [Rel 1]; every other term here is closed *)
             let e1 = cong_eq st ls (depth + 1) nty Univ.Level.set bty blevel beqx r1 x y in
             let s1 = eq_sym st ls (depth + 1) bty blevel sxx sxy e1 in
             let s2 = eq_sym st ls (depth + 1) bty blevel tt sxx ct in
             let t1 = trans_eq st ls (depth + 1) bty blevel sxy sxx tt s1 s2 in
             let t2 = trans_eq st ls (depth + 1) bty blevel ff sxy tt cf t1 in
             Constr.mkLambda
               (irr_annot "h", lemma_statement nt nty Univ.Level.set x y,
                bool_absurd st ls (depth + 1) lfalse bind blevel t2)))
    | _ -> None)
  | _ -> None

(* [e : eq ty nx ny] for two closed values of a parameterless data type [ind] at [u], [nx] headed by the [i]th
   constructor and [ny] by another, turned into Lean's [False] ([lfalse]), at the nesting [depth] of its caller:
   [eq_refl Nat_zero] cast along [e], its motive [fun z => match z with <i>th _ => Nat_zero = Nat_zero | _ =>
   False], whose value at [nx] is an SProp the [eq_refl] inhabits and at [ny] is [False]. Each branch binds its
   constructor's own arguments, which the motive does not read. Charge the eighteen fixed nodes as in
   [bool_absurd], the match's universe instance, and one node per [False] branch. Each branch's binder
   annotations are charged before allocation. Pay [ty] twice, [nx] and [ny] at their places. [e] was paid
   where it was built. *)
let ctor_absurd st ls depth lfalse ind u level ty nx ny i arities e =
  let nt = st.refs and env = st.ch.C.genv in
  let n = Array.length arities in
  let lf = Constr.mkIndU (lfalse, UVars.Instance.empty) in
  let base = app (Constr.mkConstructU ((nt.nt_eq, 1), eq_inst)) [| nat_type nt; nat_zero nt |] in
  paid_build st depth "ctor_absurd" ~nodes:(13 + 5 + C.instance_size u + (n - 1)) ~given:[ e ]
    [ ty; ty; nx; ny ] (fun () ->
      let ci = Inductiveops.make_case_info env ind Constr.RegularStyle in
      let branch k =
        C.tick st.ch arities.(k);
        ( Array.init arities.(k) (fun _ -> rel_annot "a"),
          if k = i - 1 then eq_nat nt (nat_zero nt) (nat_zero nt) else lf )
      in
      let motive =
        Constr.mkLambda
          ( rel_annot "z",
            ty,
            Constr.mkCase
              ( ci,
                u,
                [||],
                (([| rel_annot "c" |], Constr.mkSort Sorts.sprop), Sorts.Relevant),
                Constr.NoInvert,
                r1,
                Array.init n branch ) )
      in
      app (transport_any ls.lr level) [| ty; motive; nx; ny; e; base |])

(* The arity of each constructor of the parameterless inductive type [ind] (its parameters and its own arguments),
   one step per constructor. *)
let ctor_arities st ind =
  let mib, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
  let n = Array.length mip.Declarations.mind_consnrealdecls in
  C.tick st.ch n;
  Array.init n (fun k -> mib.Declarations.mind_nparams + mip.Declarations.mind_consnrealdecls.(k))

(* Whether [ind] is a parameterless inductive type with no indices whose constructors each take a single
   relevant argument of Lean's [Nat]. Charge one step for the inductive header, one per constructor read,
   and one per argument-type node read. *)
let all_ctors_one_nat st ind =
  C.tick st.ch 1;
  let mib, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
  mib.Declarations.mind_params_ctxt = []
  && mip.Declarations.mind_nrealdecls = 0
  && Array.for_all
       (fun (ctx, _) ->
         C.tick st.ch 1;
         match ctx with
         | [ Context.Rel.Declaration.LocalAssum (na, ty) ] ->
           C.tick st.ch 1;
           Sorts.relevance_equal (Context.binder_relevance na) Sorts.Relevant && is_nat_ind st.refs ty
         | _ -> false)
       mip.Declarations.mind_nf_lc

(* [fun z : ty => match z with c a => a], the one argument of every constructor of [ind] at [u], a parameterless
   inductive type with no indices each of whose constructors takes a single relevant argument of type [Nat]
   (checked by [all_ctors_one_nat], e.g. Lean's [Int]). Its five nodes and [u]'s universe data (the lambda, the
   match, its variable, [Nat] in the return type, each branch's variable) charged with one more per branch, and
   [ty] paid at its place. *)
let one_arg_proj st depth ind u ty nctors =
  let nt = st.refs and env = st.ch.C.genv in
  paid_build st depth "one_arg_proj" ~nodes:(5 + C.instance_size u + nctors) [ ty ] (fun () ->
      let ci = Inductiveops.make_case_info env ind Constr.RegularStyle in
      Constr.mkLambda
        ( rel_annot "z",
          ty,
          Constr.mkCase
            ( ci,
              u,
              [||],
              (([| rel_annot "c" |], nat_type nt), Sorts.Relevant),
              Constr.NoInvert,
              r1,
              Array.init nctors (fun _ -> ([| rel_annot "a" |], r1)) ) ))
(* The held operations of the normal form [c] that [ec_eval] replaces: each maximal closed application of a held
   function, held [decide] or representative of a class function's form ([ev_reps]), whose value [held_value]
   gives, anywhere in [c] (under binders, in parameters, types and proofs too); a held function applied to two
   operands only as [canon_held] holds it (no operand read through a [%], and an operand or the value [hold_min] or
   more, or an operand a representative), so that a small one in a parameter, a proof or a type ([Nat.pow 2 8] in a
   [Fin]'s bound and its [decide] proof) is not abstracted by a motive that holds it where the kernel needs its
   value. The rule of a [%]: [Eval_stop] at a valued two-argument [Nat.mod] that is not a representative, however
   small: only one [ev_head] held, at a position the evaluation evaluates, gets its value proved ([certify_mod]); one
   in a parameter, a type or a proof could leave the motive ill-typed. An operation over any other [%] (a class form
   [HMod.hMod], or a constant whose value reads one) is neither held nor stopped: neither it nor that [%] is a
   candidate with a value, so the walk goes into them, and the pair goes on (row mod_param_cls). A held decision of
   the round ([ev_decs]) is one too, with its constructor and lemma ([decision_value], asked once for each term held,
   [Eval_stop] when it gives none). Each node charged, closedness by [C.closed], one step for each operation,
   representative or held decision an occurrence is compared with. *)
let rec held_ops st ls ev depth c =
  let acc = ref [] in
  let rec walk depth c =
    match Constr.kind c with
    | Constr.App (h, [| x |]) when is_nat_succ st.refs h ->
      (* a literal of the importer's form holds no operation *)
      if not (is_literal st depth c) then
        ignore
          (map_succ_run st depth c h x (fun depth b ->
               walk depth b;
               b))
    | _ -> walk_node depth c
  and walk_node depth c =
    C.tick st.ch (C.node_steps c);
    C.check_depth depth;
    if transport_proof st ls depth c then () else
    match find_fix_wait st ev c with
    | Some w ->
      if not (memq_charged st fst c !acc) then
        (match dependent_fix_value st ls depth c w with
        | Some v -> acc := (c, v) :: !acc
        | None ->
          raise Eval_stop)
    | None -> walk_decision depth c
  and walk_decision depth c =
    match find_dec st ev c with
    | Some p -> (
      if not (memq_charged st fst c !acc) then
        match decision_value st ls depth p c with Some v -> acc := (c, v) :: !acc | None -> raise Eval_stop)
    | None ->
      let h, args = Constr.decompose_app c in
      let candidate =
        match Constr.kind h with
        | Constr.Const (k, _) ->
          (Array.length args = 2
           && (mem_const st k ls.held || is_held_decide st ls depth c || (mem_const st k ls.bits && bits_on st)
              || is_cmp st ev c)
          || (Array.length args > 2 && is_rep st ev c))
          && C.closed st.ch depth c
        | _ -> false
      in
      if candidate then
        match held_value st ls ev depth c with
        | Some _ when (match Constr.kind h with Constr.Const (k, _) -> is_mod st k | _ -> false) && not (is_rep st ev c)
          ->
          raise Eval_stop
        | Some (_, small) when small () -> Array.iter (walk (depth + 1)) args
        | Some (v, _) -> if not (memq_charged st fst c !acc) then acc := (c, v) :: !acc
        | None -> Array.iter (walk (depth + 1)) args
      else Constr.iter (walk (depth + 1)) c
  in
  walk depth c;
  Array.of_list (List.rev !acc)

(* Replace [F a ... q] by [l = F a' ... q'] without abstracting inside the applied fixpoint.
   [q : H a] moves to [q' : H a'] along the evaluated fuel equation. For the reverse cast, the
   motive is [fun z => forall h : H z, l = F z ... h]. At [a'] its proof is reflexivity: the kernel
   compares [h] and [q'] at the same SProp. At [a] apply the result to [q]. *)
and dependent_fix_value st ls depth c w =
  let ch = st.ch and nt = st.refs in
  if not (C.closed ch depth c) then None
  else
    let h, args = Constr.decompose_app c in
    let n = Array.length args and r = w.fuel_index in
    let a = args.(r) and q = args.(n - 1) in
    let nty = nat_type nt and set = Univ.Level.set in
    let eval_depth = depth + 1 in
    match ec_eval st ls (new_ev ()) eval_depth a with
    | exception Eval_stop -> None
    | _, [] -> None
    | a', rounds -> (
    match (ec_proof st ls eval_depth nty set a' rounds, type_level st depth w.result_ty) with
    | Some ea, Some level ->
      let fuel_binder = rel_annot "fuel" and proof_binder = irr_annot "fuel_bound" in
      let back = eq_sym st ls depth nty set a a' ea in
      let h_a' = C.subst1_ch ch depth a' w.proof_dom in
      let q' =
        paid_build st depth "dependent_fix (fuel proof)" ~nodes:4 ~given:[ ea ]
          [ nty; nty; w.proof_dom; a; a'; q ] (fun () ->
            let motive = Constr.mkLambda (fuel_binder, nty, w.proof_dom) in
            app (transport_any ls.lr set) [| nty; motive; a; a'; ea; q |])
      in
      let apply fuel proof =
        let args = C.sub_ch ch args 0 n in
        args.(r) <- fuel;
        args.(n - 1) <- proof;
        C.app_ch ch h args
      in
      let l = apply a' q' in
      let body = apply r2 r1 in
      let eq =
        paid_build st depth "dependent_fix (application)" ~nodes:12 ~given:[ back ]
          [ nty; nty; w.proof_dom; h_a'; w.result_ty; w.result_ty; l; l; body; a'; a; q ] (fun () ->
            let goal = lemma_statement nt w.result_ty level l body in
            let motive = Constr.mkLambda (fuel_binder, nty, Constr.mkProd (proof_binder, w.proof_dom, goal)) in
            let refl = app (Constr.mkConstructU ((nt.nt_eq, 1), inst1 level)) [| w.result_ty; l |] in
            let base = Constr.mkLambda (proof_binder, h_a', refl) in
            app (transport_any ls.lr set) [| nty; motive; a'; a; back; base; q |])
      in
      Some (HInst (l, eq, w.result_ty, level))
    | _ -> None)

(* The value of [c], a held operation, by the evaluator's reader, or [true] with a proof of a [decide]'s
   proposition ([prove_prop]); with it, whether [c] is a held function on two operands that [canon_held] would not
   hold (the operands and the value below [hold_min], neither operand a representative), its operands compared with
   the representatives only when asked. A held function with an operand read through a [%] ([value_rem]) has a
   value only when it is a representative ([hold_op]'s, where the evaluation evaluates it), as [canon_held] holds
   no other; [held_ops] then walks into its operands (its rule of a [%]). *)
and held_value st ls ev depth c =
  let never () = false in
  match Constr.kind c with
  | Constr.App (h, [| a; b |]) -> (
    match Constr.kind h with
    | Constr.Const (k, _) when is_cmp st ev c -> (
      match (value st ls.ev_reader (depth + 1) a, value st ls.ev_reader (depth + 1) b) with
      | Some va, Some vb -> Some (HBool (if mem_const st k ls.beqs then Z.equal va vb else Z.leq va vb), never)
      | _ -> None)
    | Constr.Const (k, _) when mem_const st k ls.decides ->
      (* its proposition proved, else refuted, so that a small closed equation also has a value *)
      (match prove_or_eq st ls (depth + 1) a with
      | Some pr -> Some (HDec (true, pr), never)
      | None -> (
        match ls.lfalse with
        | Some lfalse -> Option.map (fun r -> (HDec (false, r), never)) (refute_prop st ls lfalse (depth + 1) a)
        | None -> None))
    | Constr.Const (k, _) -> (
      match (value_rem st ls.ev_reader (depth + 1) a, value_rem st ls.ev_reader (depth + 1) b) with
      | (Some va, ra), (Some vb, rb) when (not (ra || rb)) || is_rep st ev c ->
        Option.map
          (fun v -> (HNat v, fun () -> below_hold [ va; vb; v ] && not (is_rep st ev a || is_rep st ev b)))
          (op_value st ls k va vb)
      | _ -> None)
    | _ -> None)
  | Constr.App _ -> Option.map (fun v -> (HNat v, never)) (value st ls.ev_reader depth c)
  | _ -> None

(* Refute a closed equation for [decision_value] and for a held [decide] of value false.
   At Nat [refute_eq_nat] compares two literals through Lean's [Nat.beq], or the two
   evaluated values, each placed as a lemma constant ([val_lemma]) and chained to the sides; at another closed
   data type the two values, which head different constructors, are separated by [ctor_absurd], and two values of
   one constructor of a parameterless inductive type with no indices whose constructors each take a single
   relevant [Nat] argument ([all_ctors_one_nat], e.g. Lean's [Int]) are separated by their [Nat] argument through
   [one_arg_proj] and [refute_eq_nat]; any other same-constructor equation gives [None]. *)
and refute_prop st ls lfalse depth p =
  if not (bits_on st) then None
  else
    let red = C.whd ~stop:head_is_ind st.ch st.ch.C.genv (depth + 1) 0 p in
    let value_const ty level w = equation_value st ls depth ty level w in
    let chain_to_values ty level x y cx nx cy ny =
      (* [h : x = y] is [Rel 1] under the lambda: [nx = x], then [x = y], then [y = ny] *)
      let sx = eq_sym st ls (depth + 1) ty level x nx cx in
      let t1 = trans_eq st ls (depth + 1) ty level nx x y sx r1 in
      trans_eq st ls (depth + 1) ty level nx y ny t1 cy
    in
    let refute_data ty level x y =
      match Constr.kind ty with
      | Constr.Ind (ind, u) -> (
        match (value_const ty level x, value_const ty level y) with
        | Some (nx, cx), Some (ny, cy) -> (
          let arities = ctor_arities st ind in
          match (ctor_app nx, ctor_app ny) with
          | Some ((_, i), _, _), Some ((_, j), _, _) when i <> j ->
            Some
              (paid_build st depth "refute_eq_data" ~nodes:4 ~given:[ cx; cy ] [ ty; x; y ] (fun () ->
                   Constr.mkLambda
                     ( irr_annot "h",
                       lemma_statement st.refs ty level x y,
                       ctor_absurd st ls (depth + 1) lfalse ind u level ty nx ny i arities
                         (chain_to_values ty level x y cx nx cy ny) )))
          | Some ((_, i), _, [| a |]), Some ((_, j), _, [| b |])
            when i = j && Array.for_all (fun n -> n = 1) arities && all_ctors_one_nat st ind -> (
            (* one constructor of a type whose every constructor takes one [Nat] argument: [refute_eq_nat] *)
            match refute_eq_nat st ls depth lfalse a b with
            | None -> None
            | Some rn ->
              let proj = one_arg_proj st depth ind u ty (Array.length arities) in
              Some
                (paid_build st depth "refute_eq_data (argument)" ~nodes:5 ~given:[ cx; cy; rn ] [ ty; x; y ]
                   (fun () ->
                     let e = chain_to_values ty level x y cx nx cy ny in
                     let en =
                       cong_eq st ls (depth + 1) ty level (nat_type st.refs) Univ.Level.set proj e nx ny
                     in
                     Constr.mkLambda
                       (irr_annot "h", lemma_statement st.refs ty level x y, C.app_ch st.ch rn [| en |]))))
          | _ -> None)
        | _ -> None)
      | _ -> None
    in
    (* The same at Nat, where the two sides are not literals: each is evaluated and placed as a lemma
       constant, and [refute_eq_nat] refutes the two values. *)
    let refute_nat_values ty level x y =
      match (value_const ty level x, value_const ty level y) with
      | Some (nx, cx), Some (ny, cy) -> (
        match refute_eq_nat st ls depth lfalse nx ny with
        | None -> None
        | Some rn ->
          Some
            (paid_build st depth "refute_eq_nat (values)" ~nodes:3 ~given:[ cx; cy; rn ] [ ty; x; y ]
               (fun () ->
                 Constr.mkLambda
                   ( irr_annot "h",
                     lemma_statement st.refs ty level x y,
                     C.app_ch st.ch rn [| chain_to_values ty level x y cx nx cy ny |] ))))
      | _ -> None
    in
    match red with
    | Some (_, rh, [| ty; x; y |]) when is_eq_ind st.refs rh -> (
      if is_nat_ind st.refs ty then
        match refute_eq_nat st ls depth lfalse x y with
        | Some r -> Some r
        | None ->
          (* neither side is a literal: evaluate both and refute the two values *)
          refute_nat_values ty Univ.Level.set x y
      else
        match type_level st depth ty with
        | Some level when C.closed st.ch depth ty -> refute_data ty level x y
        | Some _ | None -> None)
    | Some _ | None -> None

(* a proof of a true closed equation [p] = [eq ty x y] at a closed data type
   whose two sides evaluate to the same value: each side's value is placed as a lemma constant ([val_lemma]), and
   the two constants give [x = y] by [trans_eq] of [x = nx] and [eq_sym] of [y = ny]. It is the other half of
   [refute_prop]'s rule: [prove_prop] proves the propositions it knows, this one the equations whose sides only
   the evaluation decides. *)
and prove_eq_values st ls depth p =
  if not (bits_on st) then None else
  match C.whd ~stop:head_is_ind st.ch st.ch.C.genv (depth + 1) 0 p with
  | Some (_, rh, [| ty; x; y |]) when is_eq_ind st.refs rh && C.closed st.ch depth ty -> (
    let value_const level w = equation_value st ls depth ty level w in
    match type_level st depth ty with
    | None -> None
    | Some level -> (
      match (value_const level x, value_const level y) with
      | Some (nx, cx), Some (ny, cy) when C.equal st.ch depth nx ny ->
        Some (trans_eq st ls (depth + 1) ty level x nx y cx (eq_sym st ls (depth + 1) ty level y ny cy))
      | _ -> None))
  | Some _ | None -> None

(* The closed term [w] of type [ty] (level [level]) valued as [v], with the lemma [w = v]: when the outer pair
   valued [w] at the requested carrier and level ([ls.eq_values]), that value and lemma, each entry looked at
   and each comparison charged, the constant a node; otherwise [equation_eval], whose value is kept, the
   write a step (as in [C.memo_set]). A [None] is not kept: a later attempt can find a decision valued since. *)
and equation_value st ls depth ty level w =
  let rec find = function
    | [] -> None
    | (ty', level', w', r) :: rest ->
      C.tick st.ch 1;
      if C.equal st.ch depth w w' && same_carrier st depth ty level ty' level' then Some r else find rest
  in
  match find ls.eq_values with
  | Some (v, c) ->
    let mark = Check.mark st.ch in
    C.tick st.ch 1;
    Some (v, Check.check_built "equation_value (memo)" (Check.charged_since st.ch mark) c)
  | None ->
    let r = equation_eval st ls depth ty level w in
    Option.iter
      (fun vc ->
        C.tick st.ch 1;
        ls.eq_values <- (ty, level, w, vc) :: ls.eq_values)
      r;
    r

(* [w] evaluated in rounds ([ec_eval], a fresh evaluation), its first round's head path recorded (one step for the
   recorder, [replay_note] for each state), and the lemma [w = v]: [None] when the evaluation stops or when
   an operation or comparison evaluated an operand without recording its path ([hold_op], [compare_arm]; the
   hidden-operand guard, [note_hidden], but for any [Nat.gcd], held, waiting, or computed below [hold_min]): the
   kernel would redo, without the evaluator's shortcuts, work no recorded step shows, so the pair stays as without
   the pass.
   Otherwise [ec_proof]'s [N_0 = v], joined to [w = N_0] by [replay_value] when the path qualifies, else the
   ordinary lemma, which leaves [w = N_0] to the kernel. *)
and equation_eval st ls depth ty level w =
  let ev = new_ev () in
  C.tick st.ch 1;
  let p = new_replay ~watch_mod:true (depth + 1) w in
  ev.ev_replay <- Some p;
  match ec_eval st ls ev (depth + 1) w with
  | exception Eval_stop -> None
  | _ when p.hr_hidden -> None
  | v, rounds ->
    Option.bind (ec_proof st ls (depth + 1) ty level v rounds) (fun old ->
        let n = match rounds with (n, _, _) :: _ -> n | [] -> v in
        match replay_value st ls depth ty level w n v old p with
        | Some c -> Some (v, c)
        | None -> Option.map (fun c -> (v, c)) (val_lemma st depth ty level w v old))

(* Value a held [Decidable p]. Keep the decision memo and the proof of [ctor = s] at the
   unchanged [Decidable p]. For equations, try proof before refutation; for [Int.NonNeg],
   use the constructor of the evaluated Int and its equality lemma. *)
and decision_value st ls depth p s =
  C.tick st.ch 1;
  match find_valued st ls depth s p with
  | Some v -> Some v
  | None -> (
  match (ls.decidable, ls.lfalse) with
  | Some (dind, du), Some lfalse -> (
    let dty = app (Constr.mkIndU (dind, du)) [| p |] in
    match type_level st depth dty with
    | None -> None
    | Some dlevel -> (
      let held holds h =
        let ctor, e = decision_lemma st depth dind du lfalse dty dlevel p holds h s in
        let c = val_lemma st depth dty dlevel ctor s e in
        let e = Option.default e c in
        ls.valued <-
          { ds = s; dp = p; dctor = ctor; dproof = e; dconst = Option.has_some c; ddty = dty; dlevel } :: ls.valued;
        Some (HInst (ctor, e, dty, dlevel))
      in
      (* [pr : x = y] at [ty] of level [level] as the lemma's constant; [None] when [val_lemma] gives none *)
      let lemma ty level x y pr = val_lemma st depth ty level x y pr in
      let red = C.whd ~stop:head_is_ind st.ch st.ch.C.genv (depth + 1) 0 p in
      let nonneg =
        match red with
        | Some (_, rh, [| w |]) -> (
          match Constr.kind rh with Constr.Ind (nnind, nnu) when is_nonneg ls nnind -> Some (nnind, nnu, w) | _ -> None)
        | Some _ | None -> None
      in
      match nonneg with
      | None -> (
        match prove_or_eq st ls depth p with
        | None -> ( match refute_prop st ls lfalse depth p with Some r -> held false r | None -> None)
        | Some h -> (
            match red with
            | Some (_, rh, [| ty; x; y |]) -> (
              match Constr.kind rh with
              | Constr.Ind _ when is_eq_ind st.refs rh && is_nat_ind st.refs ty -> held true h
              | Constr.Ind (_, u) when is_eq_ind st.refs rh -> (
                match type_level st depth ty with
                | Some level when UVars.Instance.equal u (inst1 level) && C.closed st.ch depth ty -> (
                  match lemma ty level x y h with Some c -> held true c | None -> None)
                | Some _ | None -> None)
              | _ -> None)
            | Some _ | None -> None))
      | Some (nnind, nnu, w) -> (
        match ec_eval st ls (new_ev ()) (depth + 1) w with
        | exception Eval_stop -> None
        | nw, rounds -> (
          match (ctor_app nw, C.type_of st.ch st.ch.C.genv depth w) with
          | Some ((iind, j), hc, [| k |]), Some ity -> (
            let iu = match Constr.kind hc with Constr.Construct (_, u) -> u | _ -> UVars.Instance.empty in
            match type_level st depth ity with
            | None -> None
            | Some ilevel -> (
              match ec_proof st ls (depth + 1) ity ilevel nw rounds with
              | None -> None
              | Some ew -> (
                (* [ew : w = nw], placed as the lemma [w = nw]; [h : P nw] cast to [P w] along [nw = w] *)
                match lemma ity ilevel w nw ew with
                | None -> None
                | Some c ->
                  let back = eq_sym st ls depth ity ilevel w nw c in
                  let nn z = app (Constr.mkIndU (nnind, nnu)) [| z |] in
                  let motive body = Constr.mkLambda (Context.nameR (Id.of_string "z"), ity, body) in
                  if j = 1 then
                    (* nine nodes and twice [Int.NonNeg]'s universe data (the application, the cast and its level,
                       the motive's lambda, [Int.NonNeg r1], [Int.NonNeg.mk k]); [nw], [k], [ity] twice (an argument,
                       the motive's binder) and [w] at their places; [back] paid where it was built *)
                    held true
                      (paid_build st depth "decision_value (NonNeg cast)" ~nodes:(9 + (2 * C.instance_size nnu))
                         ~given:[ back ] [ nw; k; ity; ity; w ] (fun () ->
                           let mk = app (Constr.mkConstructU ((nnind, 1), nnu)) [| k |] in
                           app (transport_any ls.lr ilevel) [| ity; motive (nn r1); nw; w; back; mk |]))
                  else
                    let r = refute_nonneg st depth nnind nnu iind iu lfalse nw in
                    (* nine nodes and [Int.NonNeg]'s universe data (the application, the cast and its level, the
                       motive's lambda, [Int.NonNeg r1 -> False]); [nw], [ity] twice and [w] at their places; [back]
                       and [r] paid where they were built *)
                    held false
                      (paid_build st depth "decision_value (NonNeg cast)" ~nodes:(9 + C.instance_size nnu)
                         ~given:[ back; r ] [ nw; ity; ity; w ] (fun () ->
                           let lf = Constr.mkIndU (lfalse, UVars.Instance.empty) in
                           app (transport_any ls.lr ilevel)
                             [| ity; motive (Constr.mkProd (irr_annot "h", nn r1, lf)); nw; w; back; r |])))))
          | _ -> None))))
  | _ -> None)

(* The rounds of [t]: the normal forms [N_0], ..., [N_K], the held operations of each and the terms put in their
   place (none in [N_K], the value). Each round starts with an empty memo, table and wait ([new_round]).
   [Eval_stop] after [max_rounds] replacement rounds, and when [N_K] has no held operation but its round still
   waits (on one no round gives a value). *)
and ec_eval st ls ev depth t =
  let rec round t k acc =
    if k > max_rounds then raise Eval_stop
    else begin
      new_round ev;
      let nf = ev_nf st ls ev depth t in
      ev.ev_replay <- None;
      let n = ec_canon st ls ev depth nf in
      let ops = held_ops st ls ev depth n in
      if Array.length ops = 0 then (if ev.ev_wait then raise Eval_stop else (n, List.rev acc))
      else begin
        C.tick st.ch (Array.length ops);
        let lits =
          Array.map
            (fun (_, v) ->
              match v with
              | HNat v -> nat_lit st v
              | HDec (b, _) | HBool b -> (match bool_ctor ls b with Some t -> t | None -> raise Eval_stop)
              | HInst (t, _, _, _) -> t)
            ops
        in
        round (fill_ops st ls depth ops n (fun k _ -> lits.(k))) (k + 1) ((n, ops, lits) :: acc)
      end
    end
  in
  round t 0 []

(* A proof of [a = d] at [ty] (level [level]) by [ec_eval] and [ec_proof] of each side: [`Proof p]; [`Differ]
   when their values differ; [`Nothing_held] when the evaluation held no operation, or held operations only at
   positions it does not evaluate (a constructor's parameters, proofs, types, a match's return predicate): the
   kernel converts the two terms as without the pass, whereas a lemma abstracting only such an operation may
   have a motive the kernel refuses only after computing it ([RLI434S.stop_opaque]'s bound [2 ^ 32] did not
   end within 10 s); [`No] otherwise (an [Eval_stop], [`Unknown], a sub-lemma not generated). An outer pair
   ([outer], from [ec_hole]) runs in the pair [ec_hole] starts ([C.with_pair], the cap's one handler); a nested
   one, from [prove_prop], runs inside that outer pair, whose cap counts its charges. The final cast's eight nodes
   (with the level of the cast and of [eq]) are charged and each term it places paid at its place ([ty] three
   times, [nd], and [a] and [d] once each) but, when [outer], the outer pair's own [a] and [d]: the lemma's
   statement pays them ([lemma_terms_ok]), and the proof places [a] once and [d] four times (here and three times
   in [eq_sym]), the fixed number of the bound (README, "c"). *)
and ec_eq_proof ?(outer = false) st ls depth ty level a d =
  let ev = new_ev () in
  match
    let ea = ec_eval st ls ev depth a in
    (ea, ec_eval st ls ev depth d)
  with
  | exception Eval_stop -> if ev.ev_held then `No else `Nothing_held
  | (_, []), (_, []) -> `Nothing_held
  | _ when not ev.ev_held_eval -> `Nothing_held
  | (na, ra), (nd, rd) -> (
    match nf_compare st ls depth na nd with
    | `Differ -> `Differ
    | `Unknown -> `No
    | `Same -> (
      match ec_proof st ls depth ty level na ra with
      | None -> `No
      | Some pa -> (
        match ec_proof st ls depth ty level nd rd with
        | None -> `No
        | Some pd ->
          (* [pa : a = na], [pd : d = nd], so [nd = d], then [a = d] *)
          let mark = Check.mark st.ch in
          C.tick st.ch 8;
          pay_sum st depth ([ nd; ty; ty; ty ] @ if outer then [] else [ a; d ]);
          let paid = Check.charged_since st.ch mark in
          let eq = Constr.mkIndU (st.refs.nt_eq, inst1 level) in
          let motive = Constr.mkLambda (Context.nameR (Id.of_string "z"), ty, app eq [| ty; a; r1 |]) in
          let es = eq_sym ~own_x:outer st ls depth ty level d nd pd in
          `Proof
            (Check.check_built "ec_eq_proof" ~given:[ es; pa ] ~own:(if outer then [ a; d ] else []) paid
               (app (transport_any ls.lr level) [| ty; motive; nd; d; es; pa |])))))

and prove_or_eq st ls depth p =
  match prove_prop st ls depth p with Some h -> Some h | None -> prove_eq_values st ls depth p

(* A proof of the closed proposition [p], or [None]: [a ∣ b] at Nat ([Dvd.dvd Nat Nat.instDvd], [a > 0])
   through [Exists.intro] with the witness [b / a] and a Nat lemma; otherwise [p] reduced at its head ([C.whd]
   from a count of 0, at most [C.max_head_steps] steps, stopping at an inductive type) to src/Lean.v's
   [Nat_le x y] ([Nat_le_of_toN]), [eq] at Nat (a Nat lemma), [eq] at another data type (a nested
   [ec_eq_proof]), or Lean's [Int.NonNeg x] ([nonneg_proof]). It proves the value of a held [decide]: each value
   and certificate is the evaluator's reader's. *)
and prove_prop st ls depth p =
  C.tick st.ch 1;
  C.check_depth depth;
  let nt = st.refs in
  let h, args = Constr.decompose_app p in
  let reduced () =
    match C.whd ~stop:head_is_ind st.ch st.ch.C.genv (depth + 1) 0 p with
    | Some (_, rh, rargs) -> Some (rh, rargs)
    | None -> None
  in
  match Constr.kind h with
  | Constr.Const (k, _) when is_nat_dvd st ls k args -> dvd_proof st ls depth args reduced
  | _ -> (
    match reduced () with
    | None -> None
    | Some (rh, rargs) -> (
      match Constr.kind rh with
      | Constr.Ind (ind, _) when Ind.CanOrd.equal ind ls.lr.lr_nat_le && Array.length rargs = 2 ->
        le_proof st ls depth rargs.(0) rargs.(1)
      | Constr.Ind (ind, _) when Ind.CanOrd.equal ind nt.nt_eq && Array.length rargs = 3 -> (
        if is_nat_ind nt rargs.(0) then nat_lemma st ls.ev_reader depth rargs.(1) rargs.(2)
        else
          match type_level st depth rargs.(0) with
          | Some level when C.closed st.ch depth rargs.(0) -> (
            match ec_eq_proof st ls (depth + 1) rargs.(0) level rargs.(1) rargs.(2) with
            | `Proof pr -> Some pr
            | `Differ | `No | `Nothing_held -> None)
          | Some _ | None -> None)
      | Constr.Ind (ind, u) when is_nonneg ls ind && Array.length rargs = 1 -> nonneg_proof st ls depth ind u rargs.(0)
      | _ -> None))

(* Lean's [Int.NonNeg x]: [x] evaluated (a nested evaluation) to [Int.ofNat k]; [Int.NonNeg.mk k], of type
   [NonNeg (Int.ofNat k)], cast along the nested proof of [Int.ofNat k = x]; the nested normal form and its [k]
   paid at their places. *)
and nonneg_proof st ls depth ind u x =
  match ec_eval st ls (new_ev ()) (depth + 1) x with
  | exception Eval_stop -> None
  | nx, _ -> (
    match ctor_app nx with
    | Some ((_, 1), _, [| k |]) -> (
      let typed =
        Option.bind (C.type_of st.ch st.ch.C.genv depth x) (fun ity ->
            Option.map (fun l -> (ity, l)) (type_level st depth ity))
      in
      match typed with
      | None -> None
      | Some (ity, level) -> (
        match ec_eq_proof st ls (depth + 1) ity level nx x with
        | `Proof e ->
          (* nine nodes and twice [Int.NonNeg]'s universe data; [ity] twice (an argument, the motive's binder),
             [nx], [x] and [k] at their places *)
          Some
            (paid_build st depth "nonneg_proof" ~nodes:(9 + (2 * C.instance_size u)) ~given:[ e ]
               [ nx; k; ity; ity; x ] (fun () ->
                 let mk = app (Constr.mkConstructU ((ind, 1), u)) [| k |] in
                 let motive =
                   Constr.mkLambda (Context.nameR (Id.of_string "z"), ity, app (Constr.mkIndU (ind, u)) [| r1 |])
                 in
                 app (transport_any ls.lr level) [| ity; motive; nx; x; e; mk |]))
        | `Nothing_held ->
          (* two nodes and [Int.NonNeg.mk]'s universe data; [k] at its place *)
          Some
            (paid_build st depth "nonneg_proof" ~nodes:(2 + C.instance_size u) [ k ] (fun () ->
                 app (Constr.mkConstructU ((ind, 1), u)) [| k |]))
        | `Differ | `No -> None))
    | _ -> None)

(* At an open place: the value [v] of the closed term [s] of the closed type [ty] (of level [level]) by literal
   arithmetic's evaluation, one side of [ec_eq_proof], with its proof [p : s = v]; [None] when the evaluation holds
   nothing at a position it evaluates, stops ([Eval_stop]) or a sub-lemma is not generated. It runs in the pair its
   caller starts ([C.with_pair], [open_place]), with no decision valued ([ls.valued]), as [ec_hole]'s. *)
let ec_value_proof st ls depth ty level s =
  ls.valued <- [];
  ls.eq_values <- [];
  let ev = new_ev () in
  match ec_eval st ls ev depth s with
  | exception Eval_stop -> None
  | _, [] -> None
  | _ when not ev.ev_held_eval -> None
  | v, rounds -> ( match ec_proof st ls depth ty level v rounds with None -> None | Some p -> Some (v, p))

(* The rule of literal arithmetic (README, "Transport of proof arguments across Nat literals"): [a] (in the
   argument's type) and [d] (in the expected type), closed, with different heads (two constants, two constructors,
   or one of each), of a closed type [ty] whose level [type_level] reads, are a [Val_hole] when [ec_eq_proof]
   proves [a = d]; [`Ended] when their pair was evaluated and gave no lemma: two different values, nothing held,
   a proof not built, or more steps than [cap] (declined: [C.with_pair], which starts the pair); [`No_hole] for a
   place that is no such pair: the kernel converts the two terms, or refuses the argument, as without the pass,
   and the pass looks inside them as before ([nat_diff], with what is left of the cap below an evaluated pair). A pair
   starts with no decision valued ([ls.valued], [decision_value]). With [fin] (the two sides of a Fin pair whose
   values the Fin reader does not read, [fin_hole]'s [`Unread]) and two values that are not the same term, the
   pair evaluated is the two values at Nat, with the same [cap], and [a] and [d] are a [Fin_hole] whose lemma is
   that proof ([Evaluated]): the Fin case's cast abstracts the value and its proof together and neither the bound
   nor a proof, where a lemma of [a = d] itself would abstract a held operation of the bound and of the proofs
   (the [2 ^ 32] of [BitVec.ofNat 32 k], in [Fin.mk]'s bound and in [Nat.mod_lt]'s arguments), which the kernel
   refuses. [`Ended] when the two values give no lemma: [a] and [d] are not evaluated after them. *)
let ec_hole ?fin ~cap st ls depth a d =
  (* [x] and [y] at [ty] evaluated in a pair of their own, [hole proof] the hole of their proof *)
  let pair ty level x y hole =
    ls.valued <- [];
    ls.eq_values <- [];
    match C.with_pair st.ch cap (fun () -> ec_eq_proof ~outer:true st ls depth ty level x y) with
    | Some (`Proof proof) -> `Hole (hole proof)
    | Some (`Differ | `No | `Nothing_held) | None -> `Ended
  in
  match fin with
  | Some (sa, sd) when not (C.equal st.ch depth sa.fval sd.fval) ->
    pair (nat_type st.refs) Univ.Level.set sa.fval sd.fval (fun proof ->
        Fin_hole { fa = a; fd = d; sa; sd; fby = Evaluated proof })
  | Some _ | None -> (
    let heads_differ =
      match (Constr.kind (fst (Constr.decompose_app a)), Constr.kind (fst (Constr.decompose_app d))) with
      | Constr.Const (ka, _), Constr.Const (kd, _) -> not (Constant.CanOrd.equal ka kd)
      | Constr.Construct (ca, _), Constr.Construct (cd, _) -> not (Construct.CanOrd.equal ca cd)
      | (Constr.Const _ | Constr.Construct _), (Constr.Const _ | Constr.Construct _) -> true
      | _ -> false
    in
    if not (heads_differ && C.closed st.ch depth a && C.closed st.ch depth d) then `No_hole
    else
      match C.type_of st.ch st.ch.C.genv depth a with
      | None -> `No_hole
      | Some ty -> (
        match type_level st depth ty with
        | Some level when C.closed st.ch depth ty ->
          pair ty level a d (fun proof ->
              Val_hole { va = a; vd = d; vty = ty; vlevel = level; vproof = proof; vcast = transport_any ls.lr level })
        | Some _ | None -> `No_hole))

(* Where two types differ: [Keep] takes the expected type's subterm (a difference there is the kernel's to
   convert, as without the pass), [Hole k] the [k]th hole; [Open_s (sa, sd)] an open place ([open_place]): the
   shapes of the argument type's side [sa], its holes those of the argument's own cast, and of the expected type's
   side [sd]. *)
type nat_shape =
  | Keep
  | Hole of int
  | App_s of nat_shape * nat_shape array
  | Prod_s of nat_shape * nat_shape
  | Lambda_s of nat_shape * nat_shape
  | LetIn_s of nat_shape * nat_shape * nat_shape
  | Proj_s of nat_shape
  | Open_s of nat_shape * nat_shape

let is_keep = function Keep -> true | _ -> false

(* A node's shape from its children's: [Keep] when every child is [Keep]. No step. *)
let app_s sh sargs = if is_keep sh && Array.for_all is_keep sargs then Keep else App_s (sh, sargs)

let prod_s s1 s2 = if is_keep s1 && is_keep s2 then Keep else Prod_s (s1, s2)

let lambda_s s1 s2 = if is_keep s1 && is_keep s2 then Keep else Lambda_s (s1, s2)

let letin_s s1 s2 s3 = if is_keep s1 && is_keep s2 && is_keep s3 then Keep else LetIn_s (s1, s2, s3)

let proj_s s1 = if is_keep s1 then Keep else Proj_s s1

(* [shape] with each [Hole] and [Open_s] [s] at [f s], each node rebuilt from its children in order (a head before
   its arguments); one step per node. *)
let rec map_leaves st f shape =
  C.tick st.ch 1;
  match shape with
  | Keep -> Keep
  | Hole _ | Open_s _ -> f shape
  | App_s (sh, sargs) ->
    let sh = map_leaves st f sh in
    app_s sh (Array.map (map_leaves st f) sargs)
  | Prod_s (s1, s2) ->
    let s1 = map_leaves st f s1 in
    prod_s s1 (map_leaves st f s2)
  | Lambda_s (s1, s2) ->
    let s1 = map_leaves st f s1 in
    lambda_s s1 (map_leaves st f s2)
  | LetIn_s (s1, s2, s3) ->
    let s1 = map_leaves st f s1 in
    let s2 = map_leaves st f s2 in
    letin_s s1 s2 (map_leaves st f s3)
  | Proj_s s1 -> proj_s (map_leaves st f s1)

(* Open places: [shape] as the cast of one side reads it: the argument's type's ([on_a]: at each open place the shape of
   its own side, no other hole) or the expected type's (every other hole, and at each open place the shape of its
   side); one step per node. *)
let side_shape st on_a shape =
  map_leaves st (function Open_s (sa, sd) -> if on_a then sa else sd | s -> if on_a then Keep else s) shape

(* Open places: whether the variable [Rel n] occurs in [c], each node charged. *)
let rec occurs_rel st depth n c =
  C.tick st.ch (C.node_steps c);
  C.check_depth depth;
  match Constr.kind c with
  | Constr.Rel i -> i = n
  | _ -> Constr.fold_constr_with_binders succ (fun n found c -> found || occurs_rel st (depth + 1) n c) n false c

(* The arguments of an application of [h] that the search of an open place goes into ([nat_diff]): one per
   product of [h]'s declared type, [true] when its binder is relevant and neither a later binder's type nor the
   result mentions its variable, so that a closed sub-term of that argument replaced by a term of its type leaves
   the application well typed at the same type; [None] for a head that is neither a constant nor a constructor.
   Each product and each node of the types it reads charged, the answer kept per constant and per constructor. *)
let open_positions st depth h =
  let compute ty =
    let rec go depth ty acc =
      C.tick st.ch 1;
      C.check_depth depth;
      match Constr.kind ty with
      | Constr.Prod (na, _, b) ->
        let relevant =
          match Context.binder_relevance na with
          | Sorts.Relevant -> true
          | Sorts.Irrelevant | Sorts.RelevanceVar _ -> false
        in
        go (depth + 1) b ((relevant && not (occurs_rel st (depth + 1) 1 b)) :: acc)
      | _ -> Array.of_list (List.rev acc)
    in
    go depth ty []
  in
  match Constr.kind h with
  | Constr.Const (k, _) -> (
    match C.table_find st.ch st.open_consts k with
    | Some ok -> Some ok
    | None ->
      Option.map
        (fun cb ->
          let ok = compute cb.Declarations.const_type in
          C.table_add st.ch st.open_consts k ok;
          ok)
        (C.const_decl st.ch k))
  | Constr.Construct (((ind, i) as cstr), _) -> (
    match C.table_find st.ch st.open_ctors cstr with
    | Some ok -> Some ok
    | None ->
      C.tick st.ch 1;
      let _, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
      let ok = compute mip.Declarations.mind_user_lc.(i - 1) in
      C.table_add st.ch st.open_ctors cstr ok;
      Some ok)
  | _ -> None

(* Open places: whether the closed term [c] holds an operation of literal arithmetic: Lean's [+], [*], [^], [-], [/],
   [%], and [Nat.gcd] where the [Gcd] row is on ([ls.held] holds it then), as its class function applied to six
   arguments (at any type: [Int], [Nat], omega's [LinearCombo]) or as Nat's
   function applied to two. The scan stops at every application of [Nat_succ] or [Nat_double] to one argument, a
   literal of the importer's form or not (unlike [held_ops], which asks [is_literal]): an operation below one is not
   found, so that no sub-term below it is searched (row o_succ, tests/litarith_open.v, relies on it: its product
   below [Nat.succ] is the other side's occurrence that the rule of the two sides reads). Each node charged. *)
let has_op st ls depth c =
  let nt = st.refs in
  let rec scan depth c =
    C.tick st.ch 1;
    C.check_depth depth;
    match Constr.kind c with
    | Constr.App (h, [| _ |]) when is_nat_succ nt h || is_double_head nt h -> ()
    | Constr.App (h, args) ->
      (match Constr.kind h with
      | Constr.Const (k, _) ->
        let n = Array.length args in
        if (n = 6 && mem_const st k ls.op_classes) || (n = 2 && mem_const st k ls.held) then raise_notrace Found
      | _ -> ());
      Constr.iter (scan (depth + 1)) c
    | _ -> Constr.iter (scan (depth + 1)) c
  in
  try
    scan depth c;
    false
  with Found -> true

(* Open places: the evaluation of a closed sub-term ([open_place], once per [nat_diff] call): its type [o_ty] of level
   [o_level], its value [o_v] with the proof [o_p] of [s = v], and the expected type's proof of [v = s] ([eq_sym]'s),
   built when its first hole there is placed. *)
type open_value = {
  o_ty : Constr.t;
  o_level : Univ.Level.t;
  o_v : Constr.t;
  o_p : Constr.t;
  mutable o_sym : Constr.t option;
}

(* A closed sub-term a search of an open place found: on the argument type's side ([s_on_a]) or the expected type's,
   at the nesting [s_depth], with its evaluation. *)
type sub_term = { s_on_a : bool; s_depth : int; s_term : Constr.t; s_value : open_value }

(* The rule of the two sides ([open_place], an open place [a], [d]): of the closed sub-terms [subs] the search of
   the argument type's side [a] or of the expected type's side [d] found ([subs.(k)] at the hole [k] of the search's
   shapes [sa] of [a] and [sd] of [d]), which are replaced. [ea] and [ed] are the environments of the two sides. A
   closed sub-term that occurs on both sides is replaced on both or on neither:
   - a sub-term both searches found is replaced on both, where they found it;
   - a sub-term one search found is replaced only when the other side does not hold it: neither anywhere in its term
     outside its own replacements, read with that side's shape (an occurrence at or below a replacement of that side
     is none; one where the search does not go, a dependent or a proof position or an inductive type's argument, is
     one), nor in any of up to [C.max_head_steps] steps of that side's head reduction with its replacements made
     ([C.whd] in that side's environment: a constant unfolded, beta, a let and a local definition of the
     environment (a let of the value or of the type above the place) unfolded, a cast, a constructor's field; no
     match or fixpoint), each step's term read whole. A head reduction cut short by that bound does not establish
     absence either. A stuck head that does not reach the bound is unchanged.
   Otherwise it is replaced on neither, since the kernel would convert its value on one side with the sub-term itself
   on the other, computing it on the unary [Nat]. A sub-term that is not replaced covers nothing: the sub-terms are
   decided again until none changes (at most once per sub-term). The side that found a sub-term is not read for its
   other occurrences: one where the search does not go stays as it is. Each node read or rebuilt, each comparison
   and each step of the reduction charged. *)
let both_or_neither st depth (ea, a, sa) (ed, d, sd) subs =
  let n = Array.length subs in
  let live = Array.make n true in
  (* whether the other side's search found the sub-term [k] too *)
  let both =
    Array.map
      (fun s ->
        let rec from j =
          j < n
          &&
          let s' = subs.(j) in
          (s'.s_on_a <> s.s_on_a
          &&
          (C.tick st.ch 1;
           C.equal st.ch depth s.s_term s'.s_term))
          || from (j + 1)
        in
        from 0)
      subs
  in
  (* Whether [s] occurs in [c], a side's term or a part of it, outside the replaced holes of its shape [shape]: the
     walk stops at such a hole; anywhere else, [s] itself is such an occurrence. *)
  let rec in_term s depth shape c =
    C.tick st.ch 1;
    C.check_depth depth;
    match shape with
    | Hole k when live.(k) -> false
    | Keep | Hole _ | App_s _ | Prod_s _ | Lambda_s _ | LetIn_s _ | Proj_s _ | Open_s _ -> (
      if C.equal st.ch depth c s then true
      else
        let sub = in_term s (depth + 1) in
        match (shape, Constr.kind c) with
        | App_s (sh, sargs), Constr.App _ ->
          let h, args = Constr.decompose_app c in
          let rec args_from j =
            j < Array.length args && j < Array.length sargs && (sub sargs.(j) args.(j) || args_from (j + 1))
          in
          sub sh h || args_from 0
        | Lambda_s (s1, s2), Constr.Lambda (_, t, b) | Prod_s (s1, s2), Constr.Prod (_, t, b) -> sub s1 t || sub s2 b
        | LetIn_s (s1, s2, s3), Constr.LetIn (_, v, t, b) -> sub s1 v || sub s2 t || sub s3 b
        | _ -> Constr.fold (fun acc x -> acc || sub Keep x) false c)
  in
  (* [c], a side's term or a part of it, with each replaced hole of its shape [shape] at its value (the search's
     shapes hold holes in arguments and in lambda, product and let bodies only) *)
  let rec filled shape c =
    C.tick st.ch 1;
    match (shape, Constr.kind c) with
    | Hole k, _ -> if live.(k) then subs.(k).s_value.o_v else c
    | App_s (_, sargs), Constr.App _ ->
      let h, args = Constr.decompose_app c in
      C.tick st.ch (Array.length args);
      Constr.mkApp (h, Array.mapi (fun j x -> if j < Array.length sargs then filled sargs.(j) x else x) args)
    | Lambda_s (_, s2), Constr.Lambda (na, t, b) -> Constr.mkLambda (na, t, filled s2 b)
    | Prod_s (_, s2), Constr.Prod (na, t, b) -> Constr.mkProd (na, t, filled s2 b)
    | LetIn_s (_, _, s3), Constr.LetIn (na, v, t, b) -> Constr.mkLetIn (na, v, t, filled s3 b)
    | _ -> c
  in
  (* Whether [s] occurs in a head unfolding of the side [c] of shape [shape] in its environment [env], its
     replacements made (the term itself, the reduction's start, is [in_term]'s), or the bound cuts the unfolding
     short. *)
  let in_unfolding env s shape c =
    let start = ref true and seen = ref false and cut = ref false in
    let stop c' =
      if !start then begin
        start := false;
        false
      end
      else begin
        seen := in_term s depth Keep c';
        !seen
      end
    in
    ignore (C.whd ~stop ~on_limit:(fun () -> cut := true) st.ch env depth 0 (filled shape c));
    !seen || !cut
  in
  let dropped k =
    let s = subs.(k) in
    let env, other, shape = if s.s_on_a then (ed, d, sd) else (ea, a, sa) in
    (not both.(k)) && (in_term s.s_term depth shape other || in_unfolding env s.s_term shape other)
  in
  let rec settle () =
    let changed = ref false in
    for k = 0 to n - 1 do
      if live.(k) && dropped k then begin
        live.(k) <- false;
        changed := true
      end
    done;
    if !changed then settle ()
  in
  settle ();
  live

(* The holes of one side's cast ([nat_diff]), numbered from 0 in the order found, the last first. *)
type hole_list = { mutable h_pairs : (int * hole) list; mutable h_count : int }

(* The hole [h], at the nesting [depth], of [hs]: an earlier hole of the same two terms is that one, each earlier hole
   compared charged (but a [Rel_hole], which may be open, is a hole of its own at each place); else a new one. *)
let add_hole st hs depth h =
  let x, y = hole_terms h in
  let rec find = function
    | [] -> None
    | (k, h') :: rest ->
      C.tick st.ch 1;
      let x', y' = hole_terms h' in
      if C.equal st.ch depth x x' && C.equal st.ch depth y y' then Some k else find rest
  in
  match (match h with Rel_hole _ -> None | Nat_hole _ | Fin_hole _ | Val_hole _ -> find hs.h_pairs) with
  | Some k -> Hole k
  | None ->
    let k = hs.h_count in
    hs.h_count <- k + 1;
    hs.h_pairs <- (k, h) :: hs.h_pairs;
    Hole k

(* The open places of one [nat_diff] call: the holes of the argument's own cast, the closed sub-terms evaluated with
   their evaluations (once per call: [`Not_data] for a term of no closed type of a level [type_level] reads,
   [`Failed] for a pair with no lemma or declined), the last first, and whether a place got a hole. *)
type open_state = {
  os_own : hole_list;
  mutable os_evals : (Constr.t * [ `Not_data | `Failed | `Value of open_value ]) list;
  mutable os_opened : bool;
}

(* An open place of [nat_diff]'s walk, in the nest [nest]: [a] (the argument type's side, of the environment [ea])
   and [d] (the expected type's, of [ed]), whose sides differ in shape (two applications of different arities, or
   terms of different kinds) and one side or both hold a free variable ([C.closed]: none at all), in an entry whose
   declared type is a proposition ([st.prop_entry]) and with literal arithmetic on ([lit]). Each side is searched for
   its maximal closed sub-terms that hold an operation ([has_op]) and are of a closed type whose level [type_level]
   reads, through the arguments [open_positions] allows, lambda and product bodies and let bodies: a sub-term under a
   binder is closed only when it mentions no variable at all. Each such sub-term [s] is evaluated once per call
   ([ec_value_proof], in a pair of its own, [C.with_pair]; [os.os_evals]). Of the sub-terms of value, those
   [both_or_neither] replaces (a sub-term that occurs on both sides is replaced on both or on neither): of value [v],
   on the argument type's side a hole of the argument's own cast ([os.os_own]: [s] to [v], along a motive over the
   argument's type), on the expected type's side a hole of the expected type ([add]: [v] to [s], its proof
   [eq_sym]'s, built once per sub-term), so that the kernel converts the two sides with every such sub-term at its
   value. A sub-term whose pair gets no lemma, is declined at what is left of the cap, or is not evaluated once
   nothing is left, stays as it is. The sub-term pairs of one open place are one nest: they, the search and the rule
   of the two sides count against one cap (what is left of [nest], else [pair_cap ()]). The place's shape: [Open_s]
   of the two sides' shapes, [Keep] when neither side got a hole. *)
let open_place ~lit st add os depth nest ea a ed d =
  match st.l with
  | Some ls when lit && Lazy.force st.prop_entry && not (C.closed st.ch depth a && C.closed st.ch depth d) ->
    let r = match nest with Some r -> r | None -> ref (pair_cap ()) in
    let last = ref st.ch.C.steps in
    let left () =
      r := !r - (!last - st.ch.C.steps);
      last := st.ch.C.steps;
      !r
    in
    let value depth s =
      let rec find = function
        | [] -> None
        | (s', e) :: rest ->
          C.tick st.ch 1;
          if C.equal st.ch depth s s' then Some e else find rest
      in
      match find os.os_evals with
      | Some e -> e
      | None ->
        let e =
          match C.type_of st.ch st.ch.C.genv depth s with
          | None -> `Not_data
          | Some ty -> (
            match type_level st depth ty with
            | Some level when C.closed st.ch depth ty -> (
              let cap = left () in
              if cap <= 0 then `Failed
              else
                match C.with_pair st.ch cap (fun () -> ec_value_proof st ls depth ty level s) with
                | Some (Some (v, p)) -> `Value { o_ty = ty; o_level = level; o_v = v; o_p = p; o_sym = None }
                | Some None | None -> `Failed)
            | Some _ | None -> `Not_data)
        in
        os.os_evals <- (s, e) :: os.os_evals;
        e
    in
    (* the sub-terms the searches found, the last first, numbered from 0 at this place in the order found *)
    let found = ref [] and nfound = ref 0 in
    let rec search on_a depth c =
      C.tick st.ch 1;
      C.check_depth depth;
      if left () <= 0 then Keep
      else if not (C.closed st.ch depth c) then descend on_a depth c
      else if not (has_op st ls depth c) then Keep
      else
        match value depth c with
        | `Value e ->
          let k = !nfound in
          incr nfound;
          found := { s_on_a = on_a; s_depth = depth; s_term = c; s_value = e } :: !found;
          Hole k
        | `Failed -> Keep
        | `Not_data -> descend on_a depth c
    and descend on_a depth c =
      match Constr.kind c with
      | Constr.App _ -> (
        let h, args = Constr.decompose_app c in
        match open_positions st depth h with
        | None -> Keep
        | Some ok ->
          C.tick st.ch (Array.length args);
          app_s Keep
            (Array.mapi (fun j x -> if j < Array.length ok && ok.(j) then search on_a (depth + 1) x else Keep) args))
      | Constr.Lambda (_, _, b) -> lambda_s Keep (search on_a (depth + 1) b)
      | Constr.Prod (_, _, b) -> prod_s Keep (search on_a (depth + 1) b)
      | Constr.LetIn (_, _, _, b) -> letin_s Keep Keep (search on_a (depth + 1) b)
      | _ -> Keep
    in
    let sa = search true depth a in
    let sd = search false depth d in
    let found = Array.of_list (List.rev !found) in
    let replaced = both_or_neither st depth (ea, a, sa) (ed, d, sd) found in
    (* a search's hole [k]: a hole of its side when [both_or_neither] replaces its sub-term, else kept *)
    let place = function
      | Hole k when replaced.(k) ->
        let s = found.(k) in
        let e = s.s_value in
        let vcast = transport_any ls.lr e.o_level in
        if s.s_on_a then
          add_hole st os.os_own s.s_depth
            (Val_hole { va = s.s_term; vd = e.o_v; vty = e.o_ty; vlevel = e.o_level; vproof = e.o_p; vcast })
        else
          let q =
            match e.o_sym with
            | Some q -> q
            | None ->
              let q = eq_sym st ls s.s_depth e.o_ty e.o_level s.s_term e.o_v e.o_p in
              e.o_sym <- Some q;
              q
          in
          add s.s_depth (Val_hole { va = e.o_v; vd = s.s_term; vty = e.o_ty; vlevel = e.o_level; vproof = q; vcast })
      | Hole _ -> Keep
      | s -> s
    in
    let sa = map_leaves st place sa in
    let sd = map_leaves st place sd in
    ignore (left ());
    if is_keep sa && is_keep sd then Keep
    else begin
      os.os_opened <- true;
      Open_s (sa, sd)
    end
  | Some _ | None -> Keep

(* The parts of [c] and the term it casts (under the binder [hz] of its lambda) when [c] is a cast of the relevant
   path: [rel_transport@{u}] applied to six arguments, the fifth a lambda. A test of [c]'s head and arity, no walk,
   no step. Only the relevant pass asks it ([nat_diff]): Lean's value holds no such term. *)
let rel_cast_parts st c =
  match (st.refs.nt_rel, Constr.kind c) with
  | Some k, Constr.App (h, [| m; x; y; e; lam; _ |]) -> (
    match (Constr.kind h, Constr.kind lam) with
    | Constr.Const (k', _), Constr.Lambda (_, _, body) when Constant.CanOrd.equal k k' ->
      Some ({ rhead = h; rmotive = m; rx = x; ry = y; re = e; rlam = lam }, body)
    | _ -> None)
  | _ -> None

(* The shape of the differences of [a] (the argument's type) and [d] (the expected type), and its holes: pairs
   [(x, y)] of closed Nat terms ([x] in [a], [y] in [d]) of equal value from [transport_min] on, [y] not the
   same literal as [x], the places of [fin_hole] and [ec_hole], and, in the relevant pass, each place where one
   side is a cast of the relevant path of the other side's term ([Rel_hole]: the term lifted once and compared,
   charged). [depth] is the nesting of the place the types come from. A hole equal to an earlier one is that one
   (but a [Rel_hole], which may be open, is a hole of its own at each place); each earlier hole compared is
   charged. A pair outside a nest that [ec_hole] evaluated and that got no lemma ([`Ended], a pair declined at its
   cap included) starts a nest: the node pairs below it are evaluated with what is left of its cap ([pair_cap ()]
   less the steps [ec_hole] charged at its place). A pair inside a nest starts none: whatever its result, the steps
   [ec_hole] charged at its place come off what is left, which the places after it and below it share, so that the
   pairs of one nest count one cap together (each evaluation reads again subterms the pair above read). No pair is
   evaluated once nothing is left: below a pair declined at its cap, or after one declined at what is left, what is
   left is below 0 (a declined pair charged more than its cap). The Nat and Fin holes there are found as before.
   With [~lit:false] (the relevant path, which casts Fin holes only) [ec_hole] is not asked, and a Fin pair whose
   values the Fin reader does not read ([fin_hole]'s [`Unread]) is no hole, as when literal arithmetic is off or
   nothing is left of the cap. Where the walk keeps a pair whose sides differ in shape and one side or both hold a
   free variable, the pair is an open place ([open_place]); [env] is the environment of [a] and [d], and the walk
   keeps each side's environment under the binders it goes through, for the rule of the two sides.
   Returned with the shape and holes of the expected type: the shape and holes of the argument's own cast, when an
   open place got a hole. *)
let nat_diff ?(lit = true) st env depth a d =
  let rel = in_relevant_pass st in
  let exp = { h_pairs = []; h_count = 0 } in
  let os = { os_own = { h_pairs = []; h_count = 0 }; os_evals = []; os_opened = false } in
  let add depth h = add_hole st exp depth h in
  (* each side's environment under one more binder, kept only where a place can open *)
  let opens = lit && Option.has_some st.l in
  let assum env na t = if opens then Environ.push_rel (Context.Rel.Declaration.LocalAssum (na, t)) env else env in
  let def env na v t = if opens then Environ.push_rel (Context.Rel.Declaration.LocalDef (na, v, t)) env else env in
  let nat_pair depth a d =
    match (value st st.nat depth a, value st st.nat depth d) with
    | None, _ | _, None -> None
    | Some va, Some vd ->
      if not (Z.equal va vd) then raise Other_values
      else if Z.lt va transport_min || C.equal st.ch depth a d then Some Keep
      else
        match (literal_of st depth a, literal_of st depth d) with
        | Some la, Some ld when C.equal st.ch depth la ld -> Some Keep
        | _ -> Some (add depth (Nat_hole (a, d)))
  in
  (* A Rel hole: exactly one side is a cast of the relevant path, whose cast term is the other side (lifted once,
     compared, charged); a pair of two casts is no Rel hole. The test of each side's head is no step. *)
  let rel_pair depth a d =
    match (rel_cast_parts st a, rel_cast_parts st d) with
    | Some (parts, body), None ->
      if C.equal st.ch depth body (C.lift_ch st.ch depth 1 d) then
        Some (add depth (Rel_hole { ra = a; rd = d; on_a = true; parts }))
      else None
    | None, Some (parts, body) ->
      if C.equal st.ch depth body (C.lift_ch st.ch depth 1 a) then
        Some (add depth (Rel_hole { ra = a; rd = d; on_a = false; parts }))
      else None
    | None, None | Some _, Some _ -> None
  in
  let rec go depth nest ea ed a d =
    C.tick st.ch 1;
    C.check_depth depth;
    if a == d then Keep
    else
      match if rel then rel_pair depth a d else None with
      | Some s -> s
      | None ->
      match nat_pair depth a d with
      | Some s -> s
      | None ->
      match fin_hole st depth a d with
      | `Hole h -> add depth h
      | (`Unread _ | `None) as fin ->
      let found, nest =
        let cap = match nest with Some r -> !r | None -> pair_cap () in
        match st.l with
        | Some ls when lit && cap > 0 -> (
          let before = st.ch.C.steps in
          let fin = match fin with `Unread sides -> Some sides | `None -> None in
          let found = ec_hole ?fin ~cap st ls depth a d in
          let left = cap - (before - st.ch.C.steps) in
          match (nest, found) with
          | Some r, _ ->
            r := left;
            (found, nest)
          | None, `Ended -> (found, Some (ref left))
          | None, (`Hole _ | `No_hole) -> (found, None))
        | Some _ | None -> (`No_hole, nest)
      in
      match found with
      | `Hole h -> add depth h
      | `Ended | `No_hole ->
        let go = go (depth + 1) nest in
        (match (Constr.kind a, Constr.kind d) with
        | Constr.App _, Constr.App _ ->
          let ha, aa = Constr.decompose_app a and hd, ad = Constr.decompose_app d in
          if Array.length aa <> Array.length ad then open_place ~lit st add os depth nest ea a ed d
          else
            let sh = go ea ed ha hd in
            C.tick st.ch (Array.length aa);
            app_s sh (Array.map2 (go ea ed) aa ad)
        | Constr.Prod (na, a1, a2), Constr.Prod (nd, d1, d2) ->
          let s1 = go ea ed a1 d1 in
          prod_s s1 (go (assum ea na a1) (assum ed nd d1) a2 d2)
        | Constr.Lambda (na, a1, a2), Constr.Lambda (nd, d1, d2) ->
          let s1 = go ea ed a1 d1 in
          lambda_s s1 (go (assum ea na a1) (assum ed nd d1) a2 d2)
        | Constr.LetIn (na, a1, a2, a3), Constr.LetIn (nd, d1, d2, d3) ->
          let s1 = go ea ed a1 d1 in
          let s2 = go ea ed a2 d2 in
          letin_s s1 s2 (go (def ea na a1 a2) (def ed nd d1 d2) a3 d3)
        | Constr.Proj (pa, _, a1), Constr.Proj (pd, _, d1) when Projection.CanOrd.equal pa pd -> proj_s (go ea ed a1 d1)
        | _ -> open_place ~lit st add os depth nest ea a ed d)
  in
  let shape = go depth None env env a d in
  let array hs =
    let holes = Array.make hs.h_count (Nat_hole (a, d)) in
    List.iter (fun (k, h) -> holes.(k) <- h) hs.h_pairs;
    holes
  in
  let holes = array exp in
  if not os.os_opened then (shape, holes, None)
  else (side_shape st false shape, holes, Some (side_shape st true shape, array os.os_own))

(* [d] with each hole [k] at binder depth [depth] replaced by [hole k depth], each node it rebuilds charged. *)
let rec nat_fill st shape d depth hole =
  C.tick st.ch 1;
  match (shape, Constr.kind d) with
  | Keep, _ -> d
  | Hole k, _ -> hole k depth
  | App_s (sh, sargs), _ ->
    let h, args = Constr.decompose_app d in
    C.tick st.ch (Array.length args);
    C.app_ch st.ch (nat_fill st sh h depth hole) (Array.map2 (fun s c -> nat_fill st s c depth hole) sargs args)
  | Prod_s (s1, s2), Constr.Prod (na, t, b) ->
    Constr.mkProd (na, nat_fill st s1 t depth hole, nat_fill st s2 b (depth + 1) hole)
  | Lambda_s (s1, s2), Constr.Lambda (na, t, b) ->
    Constr.mkLambda (na, nat_fill st s1 t depth hole, nat_fill st s2 b (depth + 1) hole)
  | LetIn_s (s1, s2, s3), Constr.LetIn (na, v, t, b) ->
    Constr.mkLetIn (na, nat_fill st s1 v depth hole, nat_fill st s2 t depth hole, nat_fill st s3 b (depth + 1) hole)
  | Proj_s s1, Constr.Proj (p, r, c) -> Constr.mkProj (p, r, nat_fill st s1 c depth hole)
  | (Prod_s _ | Lambda_s _ | LetIn_s _ | Proj_s _ | Open_s _), _ -> assert false

(* Whether the constant [k]'s declared type ends in an inductive type [accepts] holds of: its declaration read
   directly, each product it goes through charged, the answer kept per constant in [table]. *)
let typed_const st table accepts k =
  match C.table_find st.ch table k with
  | Some b -> b
  | None ->
    let rec concl depth ty =
      C.tick st.ch 1;
      C.check_depth depth;
      match Constr.kind ty with
      | Constr.Prod (_, _, b) | Constr.Cast (b, _, _) -> concl (depth + 1) b
      | _ -> (
        match Constr.kind (fst (Constr.decompose_app ty)) with
        | Constr.Ind (ind, _) -> accepts st ind
        | _ -> false)
    in
    let b = match C.const_decl st.ch k with Some cb -> concl 0 cb.Declarations.const_type | None -> false in
    C.table_add st.ch table k b;
    b

(* Whether the constant [k]'s declared type ends in a record of one field ([UInt32], [BitVec w]). *)
let fin_typed_const st k = typed_const st st.fin_consts one_field_record k

(* Whether [ind] is a data record: a record of one field ([one_field_record]) whose field is relevant and of an
   inductive type ([UInt8] over [BitVec 8], [BitVec w] over [Fin (2 ^ w)]); not a class such as [OfNat α n]
   (its field is of a variable's type) or [NeZero n] (a proposition). Its declaration read on a miss, one step;
   the field's type is read at its head, which an application holds without a copy. *)
let data_record st ind =
  match C.table_find st.ch st.data_records ind with
  | Some b -> b
  | None ->
    let b =
      one_field_record st ind
      &&
      (C.tick st.ch 1;
       let _, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
       match fst mip.Declarations.mind_nf_lc.(0) with
       | field :: _ ->
         Sorts.relevance_equal (Context.Rel.Declaration.get_relevance field) Sorts.Relevant
         && Constr.isInd (fst (Constr.decompose_app (Context.Rel.Declaration.get_type field)))
       | [] -> false)
    in
    C.table_add st.ch st.data_records ind b;
    b

(* Whether the constant [k]'s declared type ends in a [data_record]. *)
let data_typed_const st k = typed_const st st.data_consts data_record k

(* Whether [args], the arguments of the export's [OfNat.ofNat], are three, the first headed by an inductive type
   [accepts] holds of: [OfNat.ofNat T n i] at such a [T]. *)
let ofnat_at st accepts args =
  Array.length args = 3
  && match Constr.kind (fst (Constr.decompose_app args.(0))) with Constr.Ind (ind, _) -> accepts st ind | _ -> false

(* The gate of the Fin case: whether [c], at the nesting [depth], has a closed application of a constant whose
   type ends in a record of one field, or [OfNat.ofNat] at such a record. The Nat case's is [has_nat_from]. With
   [~prune:true] (the gate of the relevant path, [rel_gate]) an application of [Nat_succ] or [Nat_double] to one
   argument is one node, not walked: a literal of the importer's form holds no other node, so a domain that holds
   a literal ([OfNat α 224]) costs one step for it, and a Fin place under a run of [Nat_succ] is not looked for. *)
let has_fin_site ?(prune = false) st depth c =
  let nt = st.refs in
  let rec scan depth c =
    C.tick st.ch 1;
    C.check_depth depth;
    match Constr.kind c with
    | Constr.App (h, [| _ |]) when prune && (is_nat_succ nt h || is_double_head nt h) -> ()
    | Constr.App (h, args) ->
      (match Constr.kind h with
      | Constr.Const (k, _) ->
        let site = if mem_const st k st.of_nat then ofnat_at st one_field_record args else fin_typed_const st k in
        if site && C.closed st.ch depth c then raise_notrace Found
      | _ -> ());
      Constr.iter (scan (depth + 1)) c
    | _ -> Constr.iter (scan (depth + 1)) c
  in
  try
    scan depth c;
    false
  with Found -> true

let is_irrelevant_binder na =
  match Context.binder_relevance na with Sorts.Irrelevant -> true | Sorts.Relevant | Sorts.RelevanceVar _ -> false

(* Whether the type [ty] at the nesting [depth] is a proposition: the relevance of its sort as [C.type_relevance]
   reads it on the ledger [ch], each step charged there; [false] when it is not read. The SProp pass asks it of a
   value's result ([transport_result]), and every mechanism that may change a value only in an entry whose type
   is a proposition asks it of the entry's declared type at depth 0 ([start_detection]). A limit of [ch] goes to
   the caller. *)
let is_proposition ch env depth ty =
  match C.type_relevance ch env depth ty with
  | Some r -> Sorts.relevance_equal Sorts.Irrelevant r
  | None -> false

(* The type of the proof field of [side]'s [Fin_mk] at the value [z], from the constructor's declared type. *)
let fin_proof_type st depth side z =
  let (ind, i), u = Constr.destConstruct side.fin_mk in
  let field ty =
    match Constr.kind ty with
    | Constr.Prod (_, _, b) -> (
      match Constr.kind b with
      | Constr.Prod (_, _, b) -> (
        match Constr.kind b with Constr.Prod (_, t, _) -> Some t | _ -> None)
      | _ -> None)
    | _ -> None
  in
  match Option.bind (C.ctor_type st.ch depth (ind, i) u) field with
  | Some t -> C.subst_walk st.ch depth [| side.bound; z |] 0 2 t
  | None -> invalid_arg "fin_proof_type"

(* Record the lemma [id] an argument uses, once, in the order of first use. *)
let add_lemma_id st id =
  if Option.is_empty (C.table_find st.ch st.lemma_ids id) then begin
    C.table_add st.ch st.lemma_ids id ();
    st.lemmas <- id :: st.lemmas
  end

(* [sd]'s constructors down to its [Fin_mk] around the value [v] and the proof [prf] (two variables of the motive):
   the term a Fin cast's motive puts at its hole. Before it is built, each node of its own is charged (each
   constructor's application and constructor, with the constructor's universe data; [Fin_mk]'s two variables) and
   each parameter of a record and the bound paid at its place (closed, as [fin_hole] reads closed sides only): a
   placed tree is paid by its size, never by one step per parameter.
   The trees it pays are measured before its mark, in the order it builds their places (the bound, then each
   record's parameters from the innermost record out), and their sizes paid after it, so that with the option on
   its check sees its own nodes and payments alone. *)
let fin_mk st depth sd v prf =
  let node c = 2 + C.instance_size (snd (Constr.destConstruct c)) in
  let size c = C.size st.ch depth c in
  let s_bound = size sd.bound in
  let s_params = List.fold_right (fun (_, params) inner -> Array.map size params :: inner) sd.spine [] in
  let mark = Check.mark st.ch in
  C.tick st.ch (node sd.fin_mk + 2);
  C.pay st.ch s_bound;
  let res =
    List.fold_right2
      (fun (c, params) sizes inner ->
        C.tick st.ch (node c);
        Array.iter (C.pay st.ch) sizes;
        app c (Array.append params [| inner |]))
      sd.spine s_params
      (app sd.fin_mk [| sd.bound; v; prf |])
  in
  Check.check_built "fin_mk" (Check.charged_since st.ch mark) res

(* For each [Rel_hole] of [holes], the index of the [Fin_hole] it is cast with (-1 for the other holes): the first
   whose two values are the cast's [ry] (on the cast's side) and [rx] (on the other side). [None] when a [Rel_hole]
   has no such [Fin_hole], or when two [Rel_hole]s of one [Fin_hole] have their casts on different sides. Each
   comparison charged; with no [Rel_hole], no step. *)
let rel_masters st depth holes =
  let n = Array.length holes in
  let masters = Array.make n (-1) in
  let ok = ref true in
  Array.iteri
    (fun j h ->
      match h with
      | Rel_hole { on_a; parts; _ } ->
        let rec find f =
          if f = n then None
          else begin
            C.tick st.ch 1;
            match holes.(f) with
            | Fin_hole { sa; sd; _ } ->
              let cast_side, other = if on_a then (sa, sd) else (sd, sa) in
              if C.equal st.ch depth parts.ry cast_side.fval && C.equal st.ch depth parts.rx other.fval then Some f
              else find (f + 1)
            | Nat_hole _ | Val_hole _ | Rel_hole _ -> find (f + 1)
          end
        in
        (match find 0 with Some f -> masters.(j) <- f | None -> ok := false)
      | Nat_hole _ | Fin_hole _ | Val_hole _ -> ())
    holes;
  Array.iteri
    (fun j h ->
      match h with
      | Rel_hole { on_a; _ } ->
        Array.iteri
          (fun j' h' ->
            match h' with
            | Rel_hole { on_a = on_a'; _ } when j' > j && masters.(j') = masters.(j) ->
              C.tick st.ch 1;
              if on_a <> on_a' then ok := false
            | Nat_hole _ | Fin_hole _ | Val_hole _ | Rel_hole _ -> ())
          holes
      | Nat_hole _ | Fin_hole _ | Val_hole _ -> ())
    holes;
  if !ok then Some masters else None

(* The first [Rel_hole] of [holes] from the index [j] on that is cast with the [Fin_hole] [k] ([masters]): the side
   of its cast, and the cast's parts. No step. *)
let rec rel_slave holes masters k j =
  if j = Array.length masters then None
  else
    match holes.(j) with
    | Rel_hole { on_a; parts; _ } when masters.(j) = k -> Some (on_a, parts)
    | Nat_hole _ | Fin_hole _ | Val_hole _ | Rel_hole _ -> rel_slave holes masters k (j + 1)

(* Whether [x] is in [l], each element looked at charged. *)
let mem_int st x l =
  List.exists
    (fun y ->
      C.tick st.ch 1;
      x = y)
    l

(* [f r acc] folded from [acc] over each occurrence of a variable [Rel r] free in [c] under [k] binders of [c]'s own
   ([r] counted from outside those binders), each node charged and its nesting, from [depth], checked. *)
let rec fold_free_rels st f k acc depth c =
  C.tick st.ch (C.node_steps c);
  C.check_depth depth;
  match Constr.kind c with
  | Constr.Rel r -> if r > k then f (r - k) acc else acc
  | _ -> Constr.fold_constr_with_binders succ (fun k acc c -> fold_free_rels st f k acc (depth + 1) c) k acc c

(* Dependent places: of the type [ty] of a head under [env], for each binder [j] (its products in order), the later
   binders whose types name [j]'s variable, and [max_int] when the type after the last product names it. While the
   products read are fewer than [want] (the arguments of the application; none by default), a type that is no
   product is read through its head ([C.expose_prod], as [C.type_of] reads a type that takes more arguments than
   it has products: [DecidableEq Bool] is [forall a b : Bool, Decidable (a = b)]), each step charged and bounded
   as there. [actual j], where it is given, is a term that may stand for the variable of product [j]: lifted over
   the [j] products before it, it is pushed as a local definition of that variable, one step and its lift, so that
   [C.expose_prod] can substitute it; a product whose [actual] is [None] stays an assumption, and no product is
   numbered again. Which argument of an application may stand for its product is the caller's rule
   ([retry_mentions]). One charged walk of each domain and of the type after the last product
   ([fold_free_rels]). *)
let binder_mentions ?(want = 0) ?actual st env depth ty =
  (* [env] holds the products above [ty] while one may still be exposed *)
  let rec prods env depth ty count doms =
    C.tick st.ch 1;
    C.check_depth depth;
    match Constr.kind ty with
    | Constr.Prod (na, d, b) ->
      let env =
        if count >= want then env
        else
          let arg = match actual with None -> None | Some f -> f count in
          let decl =
            match arg with
            | None -> Context.Rel.Declaration.LocalAssum (na, d)
            | Some a ->
              C.tick st.ch 1;
              let a = if count = 0 then a else C.lift_ch st.ch depth count a in
              Context.Rel.Declaration.LocalDef (na, a, d)
          in
          Environ.push_rel decl env
      in
      prods env (depth + 1) b (count + 1) (d :: doms)
    | _ -> (
      match if count < want then C.expose_prod st.ch env depth ty else None with
      | Some p -> prods env depth p count doms
      | None -> (Array.of_list (List.rev doms), ty))
  in
  let doms, rest = prods env depth ty 0 [] in
  let n = Array.length doms in
  let m = Array.make n [] in
  let add j i = if not (mem_int st i m.(j)) then m.(j) <- i :: m.(j) in
  (* the variables free in [c], as [r] *)
  let free depth c = fold_free_rels st (fun r acc -> r :: acc) 0 [] depth c in
  (* the type of binder [i] is under binders [0 .. i - 1]: its [Rel r] is binder [i - r] *)
  Array.iteri (fun i d -> List.iter (fun r -> if r <= i then add (i - r) i) (free (depth + i) d)) doms;
  List.iter (fun r -> if r <= n then add (n - r) max_int) (free (depth + n) rest);
  m

(* The declared type of a global as its declaration holds it, one step (no instance: [head_mentions] reads its
   binders and [may_apply] scans it for constants, neither needs one). *)
let global_type st g =
  C.tick st.ch 1;
  match g with
  | GlobRef.ConstRef k ->
    Option.map (fun cb -> cb.Declarations.const_type) (Environ.lookup_constant_opt k st.ch.C.genv)
  | GlobRef.IndRef ind ->
    let _, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
    Some mip.Declarations.mind_user_arity
  | GlobRef.ConstructRef (ind, i) ->
    let _, mip = Inductive.lookup_mind_specif st.ch.C.genv ind in
    Some mip.Declarations.mind_user_lc.(i - 1)
  | GlobRef.VarRef _ -> None

(* Dependent places: [binder_mentions] of the declared type of the head [h] (a constant, a constructor or an
   inductive type, its type as [global_type] reads it: a constant's at each call, a constructor's or an inductive
   type's only when its places are not kept yet) applied to [na] arguments, kept per global: of the type's own
   products and, where the arguments are more than those, of the type read through to [na] arguments, kept per
   [na]; [None] for any other head. *)
let head_mentions st depth h na =
  let find g ty =
    let dh =
      match C.table_find st.ch st.dep_heads g with
      | Some dh -> dh
      | None ->
        let dh = { dh_own = binder_mentions st st.ch.C.genv depth (Lazy.force ty); dh_more = [] } in
        C.table_add st.ch st.dep_heads g dh;
        dh
    in
    if na <= Array.length dh.dh_own then dh.dh_own
    else
      match
        List.find_opt
          (fun (n, _) ->
            C.tick st.ch 1;
            n = na)
          dh.dh_more
      with
      | Some (_, m) -> m
      | None ->
        let m = binder_mentions ~want:na st st.ch.C.genv depth (Lazy.force ty) in
        dh.dh_more <- (na, m) :: dh.dh_more;
        m
  in
  match Constr.kind h with
  | Constr.Const (k, _) ->
    let g = GlobRef.ConstRef k in
    Option.map (fun ty -> find g (Lazy.from_val ty)) (global_type st g)
  | Constr.Construct (c, _) ->
    let g = GlobRef.ConstructRef c in
    Some (find g (lazy (Option.get (global_type st g))))
  | Constr.Ind (ind, _) ->
    let g = GlobRef.IndRef ind in
    Some (find g (lazy (Option.get (global_type st g))))
  | _ -> None

(* A variable that the term of [drop_dependent] binds: the shape of its declared type, the holes that type names,
   and the holes that its value holds (a let's). *)
type dep_var = { dv_shape : nat_shape; dv_type : int list; dv_value : int list }

(* The binders above a place of that term: the environment there, the variables the term binds (the innermost
   first), and how many of them have a value that holds a hole ([dc_lets]) and a type that names one ([dc_typed]). *)
type dep_cx = { dc_env : Environ.env; dc_vars : dep_var list; dc_lets : int; dc_typed : int }

(* The rule of dependent places (README, "Transport of proof arguments across Nat literals"): of the holes [holes] of
   the shape [shape] of the motives over [term] (the expected type, or the argument's own type at an open place),
   under [env], those whose motive would put a term where its type no longer fits are dropped: their places keep
   [term]'s own terms ([Keep]), and the other holes are numbered again in their order.
   - At each application whose head's type is read ([head_type]) and for each argument [i] that a product of that
     type takes, the holes that [i]'s declared type names and the holes that [i]'s own type names must be the same:
     a hole in one and not in the other is dropped, at all its places. [i]'s declared type names the holes of the
     earlier arguments whose variables it names (of all of them together) and, where the head is a variable that
     [term] binds, the holes of that product's domain. At a let, the same of the holes that its declared type
     names and those that its value's own type names.
   - The type of a term [t] names ([type_holes]): at an application whose head's type is read through to all its
     arguments, the holes of the arguments whose variables the products after them or the type after the last
     product name (a partial application's too), and those of the rest of a bound variable's type; at a variable
     that [term] binds, the holes of its declared type; at a lambda, the holes of its binder's type and those its
     body's type names; at a let, those its body's type names; at a hole, none, but at a [Rel_hole] of the relevant
     pass its [Fin_hole] ([masters]: the cast at that place follows it); at a constant, a constructor, an
     inductive type, a sort, a product and a literal, none. A head whose type is still short of products is
     retried with unchanged, hole-free arguments as definitions. For a bound head, if exposing a product has
     no matching shape node, all holes in the rest of its declared type are attributed to that domain and to
     the result. The type of anything else (e.g. a projection or a raw match), or of an application still
     short of products after the retry, is not read: that comparison drops no hole.
   - A term holds the holes of its shape and, where it names the variable of a let that [term] binds, the holes of
     that let's value ([term_holes]).
   In [ite c inst a b], whose [inst : Decidable c], a hole in [c] that [inst] does not hold is dropped, and so is
   one in [inst] that [c] does not hold; a width of [BitVec w] whose every place holds the hole stays. Below a
   place where no hole is and no variable above has a type or a value with a hole, nothing is read. The walk
   enters a projection's subject, but not raw match or (co)fixpoint bodies. Each lookup and comparison is
   charged; with no hole, no step. Its walks ([check], [type_holes], [dom_holes] and the reads they make) count
   their nesting from [depth], one level for each subterm they go into ([dom_holes] one for each product, as
   [binder_mentions] reads them), and stop deeper than [C.max_depth] ([C.check_depth]), as every walk of the pass
   does. *)
let drop_dependent st env depth masters term shape holes =
  let n = Array.length holes in
  if n = 0 then (shape, holes)
  else begin
    let bad = Array.make n false in
    (* the holes of [shape] (a side's shape: no open place, [side_shape]) *)
    let rec holes_of shape acc =
      C.tick st.ch 1;
      match shape with
      | Keep | Open_s _ -> acc
      | Hole k -> k :: acc
      | App_s (sh, sargs) -> Array.fold_left (fun acc s -> holes_of s acc) (holes_of sh acc) sargs
      | Prod_s (s1, s2) | Lambda_s (s1, s2) -> holes_of s1 (holes_of s2 acc)
      | LetIn_s (s1, s2, s3) -> holes_of s1 (holes_of s2 (holes_of s3 acc))
      | Proj_s s1 -> holes_of s1 acc
    in
    (* the variable [Rel r] under [cx], when [term] binds it *)
    let var cx r =
      C.tick st.ch r;
      List.nth_opt cx.dc_vars (r - 1)
    in
    (* The hole list of a let's value ([dv_value]) is sorted and without duplicates: [union] merges two such lists,
       one step for each element it takes from either list while both have one (the rest of the longer list is kept,
       not read), and [set_of] makes one of any list. So a [dv_value] holds at most the [n] holes, every element of
       it paid for, however often the terms above name a let: copied instead, the list of a chain of lets whose
       values each name the let before twice doubles at each let. No other hole list is sorted: the walks read them
       through [append] (one step for each element it copies, so that a walk pays for the lists it carries as well
       as for the terms it reads), [differ] and [mem_int], which take any order. *)
    let rec union (xs : int list) (ys : int list) =
      match (xs, ys) with
      | [], l | l, [] -> l
      | x :: xs', y :: ys' ->
        if x < y then begin
          C.tick st.ch 1;
          x :: union xs' ys
        end
        else if y < x then begin
          C.tick st.ch 1;
          y :: union xs ys'
        end
        else begin
          C.tick st.ch 2;
          x :: union xs' ys'
        end
    in
    (* [l] as such a list, each of its elements merged in turn *)
    let set_of l = List.fold_left (fun acc k -> union [ k ] acc) [] l in
    (* [xs] before [ys], reversed as [List.rev_append] does, one step for each element copied *)
    let append xs ys =
      List.fold_left
        (fun acc x ->
          C.tick st.ch 1;
          x :: acc)
        ys xs
    in
    (* the holes of the values of the lets of [cx] whose variables [c] names, under [k] binders of [c]'s own; sorted
       and without duplicates, since each [dv_value] is ([union]) *)
    let let_holes cx k depth c =
      fold_free_rels st (fun r acc -> match var cx r with Some v -> union v.dv_value acc | None -> acc) k [] depth c
    in
    (* the holes that [t], of the shape [s], at the nesting [depth], holds under [k] binders of its own, in no
       particular order *)
    let term_holes ?(k = 0) cx depth s t =
      let own = holes_of s [] in
      if cx.dc_lets = 0 then own else append (let_holes cx k depth t) own
    in
    (* [cx] under one more binder [decl], whose declared type has the shape [s] and names the holes [ty], and
       whose value (a let's) holds the holes [value] *)
    let bind cx decl s ty value =
      C.tick st.ch 1;
      {
        dc_env = Environ.push_rel decl cx.dc_env;
        dc_vars = { dv_shape = s; dv_type = ty; dv_value = value } :: cx.dc_vars;
        dc_lets = (if value = [] then cx.dc_lets else cx.dc_lets + 1);
        dc_typed = (if ty = [] then cx.dc_typed else cx.dc_typed + 1);
      }
    in
    (* under a product's or a lambda's binder, its type [t] at the nesting [depth], with the holes that [t] names *)
    let assum cx depth nm s t =
      let ty = term_holes cx depth s t in
      (bind cx (Context.Rel.Declaration.LocalAssum (nm, t)) s ty [], ty)
    in
    (* under a let's binder, its value [v] and its declared type [t] at the nesting [depth]; the holes of [v] as the
       sorted list without duplicates that [dv_value] is ([set_of]) *)
    let def cx depth nm sv v s t =
      bind cx (Context.Rel.Declaration.LocalDef (nm, v, t)) s (term_holes cx depth s t)
        (set_of (term_holes cx depth sv v))
    in
    (* the shapes below a shape, [Keep] below [Keep] *)
    let sub2 = function Prod_s (s1, s2) | Lambda_s (s1, s2) -> (s1, s2) | _ -> (Keep, Keep) in
    let sub3 = function LetIn_s (s1, s2, s3) -> (s1, s2, s3) | _ -> (Keep, Keep, Keep) in
    let shead = function App_s (sh, _) -> sh | _ -> Keep in
    let sarg shape j = match shape with App_s (_, sargs) when j < Array.length sargs -> sargs.(j) | _ -> Keep in
    let rec mentions_unsafe_var cx depth k t =
      C.tick st.ch (C.node_steps t);
      C.check_depth depth;
      match Constr.kind t with
      | Constr.Rel r when r > k ->
        let r = r - k in
        (match var cx r with
        | Some v when v.dv_type <> [] -> true
        | Some _ ->
          C.tick st.ch 1;
          (match Environ.lookup_rel r cx.dc_env with
          | Context.Rel.Declaration.LocalDef _ -> true
          | Context.Rel.Declaration.LocalAssum _ -> false)
        | None -> false)
      | _ ->
        Constr.fold_constr_with_binders succ
          (fun k found c -> found || mentions_unsafe_var cx (depth + 1) k c) k false t
    in
    (* A variable of the entry is outside this motive: its type and value stay unchanged. Within the
       motive do not substitute an argument that refers to a let or a binder with a hole in its type. *)
    let retry_mentions cx depth shape args ty =
      let actual j =
        C.tick st.ch 1;
        let a = args.(j) in
        if is_keep (sarg shape j)
           && (cx.dc_vars = [] || not (mentions_unsafe_var cx depth 0 a))
        then Some a else None
      in
      binder_mentions ~want:(Array.length args) ~actual st cx.dc_env depth ty
    in
    (* The type of the head [h] of an application of [na] arguments under [cx], at the nesting [depth]: its
       dependent places ([binder_mentions], read through to [na] arguments), the holes that the domain of each
       product of its shape names, and the holes that the rest of its type names. The declared type of a constant, a
       constructor and an inductive type names no hole ([head_mentions]); a variable's declared type is read at each
       application of the variable, and names a hole only when [term] binds the variable. [None] for any other
       head. *)
    let head_type cx depth shape h args =
      let na = Array.length args in
      match Constr.kind h with
      | Constr.Rel r -> (
        C.tick st.ch 1;
        match Environ.lookup_rel r cx.dc_env with
        | exception Not_found -> None
        | decl ->
          let ty = C.lift_ch st.ch depth r (Context.Rel.Declaration.get_type decl) in
          let m = binder_mentions ~want:na st cx.dc_env depth ty in
          (* the holes that the domain of each product of [ty] names, and those that the type after the last
             product names, each product read at its own nesting, as [binder_mentions] reads them *)
          let rec dom_holes depth s ty k acc =
            C.tick st.ch 1;
            C.check_depth depth;
            match (s, Constr.kind ty) with
            | Prod_s (s1, s2), Constr.Prod (_, t1, b) ->
              dom_holes (depth + 1) s2 b (k + 1) (term_holes ~k cx depth s1 t1 :: acc)
            | _ -> (Array.of_list (List.rev acc), term_holes ~k cx depth s ty)
          in
          let doms, rest =
            match var cx r with
            | Some v when v.dv_type <> [] -> dom_holes depth v.dv_shape ty 0 []
            | Some _ | None -> ([||], [])
          in
          let m = if Array.length m < na then retry_mentions cx depth shape args ty else m in
          Some (m, doms, rest))
      | _ -> (
        match head_mentions st depth h na with
        | None -> None
        | Some m ->
          let m =
            if Array.length m >= na then m
            else
              match C.type_of st.ch cx.dc_env depth h with
              | Some ty -> retry_mentions cx depth shape args ty
              | None -> m
          in
          Some (m, [||], []))
    in
    (* the holes that the type of [t], of the shape [shape], at the nesting [depth], names under [cx]; [None] when
       that type is not read *)
    let rec type_holes cx depth shape t =
      C.tick st.ch 1;
      C.check_depth depth;
      match shape with
      | Hole k -> (
        match holes.(k) with
        | Rel_hole _ when k < Array.length masters && masters.(k) >= 0 -> Some [ masters.(k) ]
        | Nat_hole _ | Fin_hole _ | Val_hole _ | Rel_hole _ -> Some [])
      | Open_s _ -> None
      | Keep when cx.dc_lets = 0 && cx.dc_typed = 0 -> Some []
      | Keep | App_s _ | Prod_s _ | Lambda_s _ | LetIn_s _ | Proj_s _ -> (
        match Constr.kind t with
        | Constr.Rel r -> Some (match var cx r with Some v -> v.dv_type | None -> [])
        | Constr.App _ -> (
          let h, args = Constr.decompose_app t in
          let na = Array.length args in
          match head_type cx depth shape h args with
          | None -> None
          | Some (m, doms, rest) ->
            if Array.length m < na then None
            else begin
              let acc = ref rest in
              for i = na to Array.length doms - 1 do
                acc := append doms.(i) !acc
              done;
              for j = 0 to na - 1 do
                C.tick st.ch 1;
                if
                  List.exists
                    (fun i ->
                      C.tick st.ch 1;
                      i >= na)
                    m.(j)
                then acc := append (term_holes cx (depth + 1) (sarg shape j) args.(j)) !acc
              done;
              Some !acc
            end)
        | Constr.Lambda (nm, t1, b) ->
          let s1, s2 = sub2 shape in
          let cx, ty = assum cx (depth + 1) nm s1 t1 in
          Option.map (fun own -> append ty own) (type_holes cx (depth + 1) s2 b)
        | Constr.LetIn (nm, v, t1, b) ->
          let s1, s2, s3 = sub3 shape in
          type_holes (def cx (depth + 1) nm s1 v s2 t1) (depth + 1) s3 b
        | Constr.Const _ | Constr.Construct _ | Constr.Ind _ | Constr.Sort _ | Constr.Prod _ | Constr.Int _
        | Constr.Float _ | Constr.String _ ->
          Some []
        | Constr.Var _ | Constr.Meta _ | Constr.Evar _ | Constr.Cast _ | Constr.Proj _ | Constr.Case _ | Constr.Fix _
        | Constr.CoFix _ | Constr.Array _ ->
          None)
    in
    (* each hole of [xs] that is not in [ys] is dropped, one step for each hole of [xs] read *)
    let differ xs ys =
      List.iter
        (fun x ->
          C.tick st.ch 1;
          if not (mem_int st x ys) then bad.(x) <- true)
        xs
    in
    (* the holes [named] that a declared type names against those that the type of [t], at the nesting [depth],
       names, when it is read *)
    let fits cx depth named shape t =
      match type_holes cx depth shape t with
      | None -> ()
      | Some own ->
        differ named own;
        differ own named
    in
    let rec check cx depth shape t =
      C.tick st.ch 1;
      C.check_depth depth;
      if not (is_keep shape && cx.dc_lets = 0 && cx.dc_typed = 0) then
        match Constr.kind t with
        | Constr.App _ -> (
          let h, args = Constr.decompose_app t in
          let na = Array.length args in
          check cx (depth + 1) (shead shape) h;
          for j = 0 to na - 1 do
            check cx (depth + 1) (sarg shape j) args.(j)
          done;
          match head_type cx depth shape h args with
          | None -> ()
          | Some (m, doms, rest) ->
            for i = 0 to min na (Array.length m) - 1 do
              let named = ref (if i < Array.length doms then doms.(i) else rest) in
              for j = 0 to i - 1 do
                C.tick st.ch 1;
                if mem_int st i m.(j) then
                  named := append (term_holes cx (depth + 1) (sarg shape j) args.(j)) !named
              done;
              fits cx (depth + 1) !named (sarg shape i) args.(i)
            done)
        | Constr.Prod (nm, t1, b) | Constr.Lambda (nm, t1, b) ->
          let s1, s2 = sub2 shape in
          check cx (depth + 1) s1 t1;
          check (fst (assum cx (depth + 1) nm s1 t1)) (depth + 1) s2 b
        | Constr.LetIn (nm, v, t1, b) ->
          let s1, s2, s3 = sub3 shape in
          check cx (depth + 1) s1 v;
          check cx (depth + 1) s2 t1;
          fits cx (depth + 1) (term_holes cx (depth + 1) s2 t1) s1 v;
          check (def cx (depth + 1) nm s1 v s2 t1) (depth + 1) s3 b
        | Constr.Proj (_, _, c) -> check cx (depth + 1) (match shape with Proj_s s1 -> s1 | _ -> Keep) c
        | _ -> ()
    in
    check { dc_env = env; dc_vars = []; dc_lets = 0; dc_typed = 0 } depth shape term;
    if not (Array.exists Fun.id bad) then (shape, holes)
    else begin
      let index = Array.make n (-1) and kept = ref [] and next = ref 0 in
      Array.iteri
        (fun k b ->
          if not b then begin
            index.(k) <- !next;
            incr next;
            kept := holes.(k) :: !kept
          end)
        bad;
      (map_leaves st (function Hole k -> if bad.(k) then Keep else Hole index.(k) | s -> s) shape, Array.of_list (List.rev !kept))
    end
  end

(* The lemma of a hole: of its two closed Nat terms, of the values of its two Fin terms, of literal arithmetic's
   pair, or the lemma of a relevant cast itself; [None] when it is not generated; [Refused] when the kernel refuses
   it. *)
let hole_lemma st depth = function
  | Nat_hole (x, y) ->
    nat_statement st "hole_lemma (Nat_hole statement)" x y;
    eq_lemma st depth x y (nat_eq_proof st st.nat depth x y)
  | Fin_hole { sa; sd; fby; _ } ->
    nat_statement st "hole_lemma (Fin_hole statement)" sa.fval sd.fval;
    eq_lemma st depth sa.fval sd.fval
      (match fby with
      | Read v -> fin_eq_proof st depth sa.fval sd.fval v
      | Evaluated proof -> fun () -> Some proof)
  | Val_hole { va; vd; vty; vlevel; vproof; _ } ->
    val_statement st depth "hole_lemma (its statement)" vty vlevel va vd;
    eq_lemma_at st depth vty vlevel va vd (fun () -> Some vproof)
  | Rel_hole { parts; _ } -> ( match Constr.kind parts.re with Constr.Const (c, _) -> Some c | _ -> None)

(* The labels of the lemmas of a cast, in the order of its holes. *)
let lemma_labels lemmas = Array.fold_right (fun c acc -> Constant.label (Option.get c) :: acc) lemmas []

(* [arg], whose type differs from its expected type [dom] under [env] at the nesting [depth] at the holes [holes] of
   the shape [shape] ([nat_diff]), cast at each hole along its lemma, the Fin case's cast by [fin_head]
   ([sprop_transport] at an SProp argument, [rel_transport@{u}] at a relevant one), with its lemmas in the order of its
   holes; [None] when a [Rel_hole] has no [Fin_hole] to go with ([rel_masters]: only the relevant pass finds a
   [Rel_hole]), or when a lemma is refused or not generated. Any hole whose motive would put a term where its type no
   longer fits is dropped first ([drop_dependent]), and its [Rel_hole] masters computed again when any hole
   dropped. [dom] holds the second term of each hole at its place, so that each cast pays for the first terms of the
   later holes that its motive places and keeps the places of [dom] they fill as replaced. With [~own:true], [dom]
   is [arg]'s own type, which holds the first term of each hole at its place (the argument's own cast at an open
   place, [transport_arg_in]): each cast pays for the second terms (the values) of the earlier holes that its motive
   places, and keeps the first terms they replace. With no hole, or none left after [drop_dependent], [arg] itself
   and no lemma; with no hole, no step. *)
let cast_holes ?(own = false) st env depth dom shape holes fin_head arg =
  let n0 = Array.length holes in
  (* Outside the relevant pass [nat_diff] finds no Rel hole, and [masters], read only at a Rel hole, stays
     empty. *)
  let find_masters hs = if in_relevant_pass st then rel_masters st depth hs else Some [||] in
  match
    Option.bind (find_masters holes) (fun masters ->
        let shape, holes = drop_dependent st env depth masters dom shape holes in
        if Array.length holes = n0 then Some (shape, holes, masters)
        else Option.map (fun masters -> (shape, holes, masters)) (find_masters holes))
  with
  | None -> None
  | Some (_, [||], _) -> Some (arg, [||])
  | Some (shape, holes, masters) -> (
    match Array.map (hole_lemma st depth) holes with
    | exception Refused -> None
    | lemmas ->
      if Array.exists Option.is_empty lemmas then None
      else begin
        let nt = st.refs in
        (* [dom] under the motive's one, two or three binders, lifted once each for all the holes. *)
        let dom1 = lazy (C.lift_ch st.ch depth 1 dom)
        and dom2 = lazy (C.lift_ch st.ch depth 2 dom)
        and dom3 = lazy (C.lift_ch st.ch depth 3 dom) in
        (* The term at the hole [j] of the motive of the hole [k], under the motive's [n] binders, at the binder
           depth [bd] of [dom]: the hole's second term once [j] is cast (before [k]), its first (the argument's
           type's) until then; a [Rel_hole]'s follows its [Fin_hole] and, open, is lifted over the [n] binders. *)
        let side n k j bd =
          match holes.(j) with
          | Rel_hole { ra; rd; _ } -> C.liftn_ch st.ch depth n (bd + 1) (if masters.(j) < k then rd else ra)
          | (Nat_hole _ | Fin_hole _ | Val_hole _) as h -> if j < k then snd (hole_terms h) else fst (hole_terms h)
        in
        (* The term of [dom] at the place of the hole [h]. *)
        let dom_term h = if own then fst (hole_terms h) else snd (hole_terms h) in
        let hz = Context.make_annot (Name (Id.of_string "hz")) Sorts.Irrelevant in
        let z = Context.nameR (Id.of_string "z") in
        let cast p k hole =
          C.tick st.ch 1;
          let lemma = Constr.mkConstU (Option.get lemmas.(k), UVars.Instance.empty) in
          (* Each cast is built term by term, each term by a sub-builder that, with the option on, is checked by itself:
             its tree, less the terms it places that another sub-builder built and
             checked ([given]) and less the places of [dom] it pays and does not keep ([replaced]), at most the steps
             charged from its own mark. A tree the cast places is measured ([size]: its walk, charged) once, where
             the cast first meets it and before any sub-builder's mark, and its size is paid ([pay]) in the window
             of each sub-builder that places it; the terms a sub-builder places are lifted and built before its
             mark. So a window holds the sub-builder's own nodes and its payments alone, whatever the memo of sizes
             keeps, and a missing payment cannot hide in a walk or a lift. The whole cast is checked too. *)
          let size c = C.size st.ch depth c in
          let pay n = C.pay st.ch n in
          let sub ?(given = []) ?(replaced = []) ?(extra = 0) builder f =
            let m = Check.mark st.ch in
            let t = f () in
            Check.check_built builder ~given ~replaced ~extra (Check.charged_since st.ch m) t
          in
          (* The term the motive of the hole [k] puts at the hole [j] (under [n] binders, at the binder depth [bd] of
             [dom]): a term that is not [dom]'s own at that place (a later hole's term of the argument's type, with
             [own] an earlier hole's value, and a relevant cast's term), paid at its place ([kind ^ ", other"]) and
             recorded as placed, the place of [dom] it fills as replaced; any other is [dom]'s own. *)
          let other kind n j bd placed replaced =
            let place t r =
              let s = size t in
              placed := t :: !placed;
              replaced := r :: !replaced;
              sub (Printf.sprintf "cast_holes (%s, other)" kind) (fun () ->
                  pay s;
                  t)
            in
            let t = side n k j bd in
            match holes.(j) with
            | Rel_hole { rd; _ } -> place t rd
            | (Nat_hole _ | Fin_hole _ | Val_hole _) as h ->
              if (if own then j < k else j > k) then place t (dom_term h) else t
          in
          (* The cast [head pre motive x y lemma p], the motive over [bty], placed trees paid by their size: four
             nodes of its own charged (the application and the lemma, the
             lambda, the variable at the hole), and each term it places paid at its place: [head], each of [pre],
             [x], [y] ([kind ^ ", head"]), [bty] ([kind ^ ", motive"]), [dom] (the motive's body, the expected type
             with its places abstracted, a copy at each cast: [kind ^ ", body"]), and each term the motive puts at
             another hole ([other]). *)
          let along kind head pre bty x y =
            let mark = Check.mark st.ch in
            let s_head = size head in
            let s_bty = size bty in
            let s_x = size x in
            let s_y = size y in
            let s_dom = size dom in
            let s_pre = Array.map size pre in
            let placed = ref [] and replaced = ref [] and vars = ref 0 in
            let body =
              nat_fill st shape (Lazy.force dom1) 0 (fun j bd ->
                  if j = k then begin
                    incr vars;
                    replaced := dom_term hole :: !replaced;
                    Constr.mkRel (bd + 1)
                  end
                  else other kind 1 j bd placed replaced)
            in
            let body =
              (* The variable is one node at each place of the hole: the first is this window's, the others are
                 charged by [nat_fill]'s visit of each place (a hole that fills more than one place of [dom], as the
                 widths of [BitVec w] in [parameters_differ]). *)
              sub ~given:!placed ~replaced:!replaced ~extra:(max 0 (!vars - 1))
                (Printf.sprintf "cast_holes (%s, body)" kind) (fun () ->
                  C.tick st.ch 1;
                  pay s_dom;
                  body)
            in
            let motive =
              sub ~given:[ body ] (Printf.sprintf "cast_holes (%s, motive)" kind) (fun () ->
                  C.tick st.ch 1;
                  pay s_bty;
                  Constr.mkLambda (Context.anonR, bty, body))
            in
            let res =
              sub ~given:[ motive; p ] (Printf.sprintf "cast_holes (%s, head)" kind) (fun () ->
                  C.tick st.ch 2;
                  pay s_head;
                  pay s_x;
                  pay s_y;
                  Array.iter pay s_pre;
                  app head (Array.append pre [| motive; x; y; lemma; p |]))
            in
            Check.check_built (Printf.sprintf "cast_holes (%s)" kind) ~given:[ p ] (Check.charged_since st.ch mark) res
          in
          match hole with
          | Nat_hole (x, y) -> along "Nat_hole" nt.nt_transport [||] (nat_type nt) x y
          | Val_hole { va; vd; vty; vcast; _ } -> along "Val_hole" vcast [| vty |] vty va vd
          | Rel_hole _ -> p (* cast with its Fin_hole *)
          | Fin_hole { sa; sd; _ } -> (
            (* The cast's places paid before it is built, each placed tree by its size, term by term: the application
               with [fin_head] (and its universe data), the lemma,
               [va], [vd] and [proof] ("Fin_hole, head"); the motive and the lambda, their own nodes and binder
               types (the field type of [d]'s [Fin_mk] at the bound and a value, [va] in the lambda's); the motive's
               body ("Fin_hole, body"): [D], the expected type with its places abstracted, a copy at each cast, with
               [mk] at the hole ([fin_mk], its own check) and each term the motive puts at another hole ([other]). *)
            let rel = rel_slave holes masters k 0 in
            let d = Lazy.force (match rel with None -> dom2 | Some _ -> dom3) in
            let mark = Check.mark st.ch in
            let s_va = size sa.fval in
            let s_vd = size sd.fval in
            let s_prf = size sd.fprf in
            let s_dom = size dom in
            let field_type v =
              let t = fin_proof_type st depth sd v in
              (t, size t)
            in
            let fill n at_k at_rel =
              let placed = ref [] and replaced = ref [] in
              let place t r =
                placed := t :: !placed;
                replaced := r :: !replaced;
                t
              in
              let b =
                nat_fill st shape d 0 (fun j bd ->
                    if j = k then place (at_k bd) (dom_term hole)
                    else
                      match holes.(j) with
                      | Rel_hole { parts = pj; rd; _ } when masters.(j) = k -> place (at_rel pj bd) rd
                      | Nat_hole _ | Fin_hole _ | Val_hole _ | Rel_hole _ -> other "Fin_hole" n j bd placed replaced)
              in
              sub ~given:!placed ~replaced:!replaced "cast_holes (Fin_hole, body)" (fun () ->
                  pay s_dom;
                  b)
            in
            let head motive lam extra =
              sub ~given:(motive :: lam :: Array.to_list extra) "cast_holes (Fin_hole, head)" (fun () ->
                  C.tick st.ch
                    (2 + (match Constr.kind fin_head with Constr.Const (_, u) -> 1 + C.instance_size u | _ -> 1));
                  pay s_va;
                  pay s_vd;
                  pay s_prf;
                  app (app fin_head [| motive; sa.fval; sd.fval; lemma; lam |]) (Array.append extra [| sd.fprf |]))
            in
            let res =
              match rel with
              | None ->
                (* [fin_head (fun z => forall hz, D[mk z hz]) va vd lemma (fun hz => p) proof]: [mk] is [d]'s
                   constructors down to its [Fin_mk], [proof] the proof of [d]'s [Fin]. Four nodes of its own:
                   the motive's binder, [Nat] and product, the lambda's binder. *)
                let ft_z, s_ft_z = field_type (Constr.mkRel 1) in
                let ft_a, s_ft_a = field_type sa.fval in
                let body =
                  fill 2 (fun bd -> fin_mk st depth sd (Constr.mkRel (bd + 2)) (Constr.mkRel (bd + 1))) (fun _ _ ->
                      assert false)
                in
                let lp = C.lift_ch st.ch depth 1 p in
                let motive =
                  sub ~given:[ body ] "cast_holes (Fin_hole, motive)" (fun () ->
                      C.tick st.ch 3;
                      pay s_ft_z;
                      Constr.mkLambda (z, nat_type nt, Constr.mkProd (hz, ft_z, body)))
                in
                let lam =
                  sub ~given:[ lp ] "cast_holes (Fin_hole, lambda)" (fun () ->
                      C.tick st.ch 1;
                      pay s_ft_a;
                      Constr.mkLambda (hz, ft_a, lp))
                in
                head motive lam [||]
              | Some (on_a, parts) ->
                (* [fin_head (fun z => forall (e : x = z) hz, D[mk z hz, R z e hz]) va vd lemma (fun e hz => p) e_d
                   proof], [R z e hz] at each Rel hole of this one being [rel_transport@{u} M x z e f hz] for that
                   hole's cast [rel_transport@{u} M x y _ f _]: the very cast at [z = y] (but for its proofs) and its
                   term [f hz] at [z = x], by the definitional UIP of [eq]. [x] and [y] are the two values of this
                   hole; [e_d : x = vd] is [eq_refl x] when [vd] is [x] (the cast in [a]), the cast's own lemma when
                   [vd] is [y] (the cast in [d]). Its own terms: the motive's four nodes (its binder, [Nat] and its
                   two products) and its binder types, the lambda's two (its binders) and its binder types, [x = z]
                   (five nodes: the application, [eq] and its level, [Nat] and [z]; [x] paid), [x = va] (four; [x] and
                   [va] paid), [e_d] when it is [eq_refl x] (four: the application, [eq_refl] and its level, [Nat];
                   [x] paid), else the cast's lemma (paid), and each [R] (six nodes: the application,
                   [rel_transport] and its level, and three variables; [x], [M] and [f] paid). *)
                let x = parts.rx in
                let e = Context.make_annot (Name (Id.of_string "e")) Sorts.Irrelevant in
                let s_x = size x in
                let eq_xz =
                  sub "cast_holes (Fin_hole, x = z)" (fun () ->
                      C.tick st.ch 5;
                      pay s_x;
                      eq_nat nt x (Constr.mkRel 1))
                in
                let eq_xva =
                  sub "cast_holes (Fin_hole, x = va)" (fun () ->
                      C.tick st.ch 4;
                      pay s_x;
                      pay s_va;
                      eq_nat nt x sa.fval)
                in
                let e_d =
                  if on_a then
                    sub "cast_holes (Fin_hole, eq_refl x)" (fun () ->
                        C.tick st.ch 4;
                        pay s_x;
                        app (Constr.mkConstructU ((nt.nt_eq, 1), eq_inst)) [| nat_type nt; x |])
                  else
                    let s_re = size parts.re in
                    sub "cast_holes (Fin_hole, e_d)" (fun () ->
                        pay s_re;
                        parts.re)
                in
                let ft_z, s_ft_z = field_type (Constr.mkRel 2) in
                let ft_a, s_ft_a = field_type sa.fval in
                let body =
                  fill 3
                    (fun bd -> fin_mk st depth sd (Constr.mkRel (bd + 3)) (Constr.mkRel (bd + 1)))
                    (fun pj bd ->
                      let rm = C.liftn_ch st.ch depth 3 (bd + 1) pj.rmotive in
                      let rl = C.liftn_ch st.ch depth 3 (bd + 1) pj.rlam in
                      let s_m = size pj.rmotive in
                      let s_f = size pj.rlam in
                      sub "cast_holes (Rel_hole)" (fun () ->
                          C.tick st.ch 6;
                          pay s_x;
                          pay s_m;
                          pay s_f;
                          app pj.rhead [| rm; x; Constr.mkRel (bd + 3); Constr.mkRel (bd + 2); rl; Constr.mkRel (bd + 1) |]))
                in
                let motive =
                  sub ~given:[ eq_xz; body ] "cast_holes (Fin_hole, motive)" (fun () ->
                      C.tick st.ch 4;
                      pay s_ft_z;
                      Constr.mkLambda (z, nat_type nt, Constr.mkProd (e, eq_xz, Constr.mkProd (hz, ft_z, body))))
                in
                let lp = C.lift_ch st.ch depth 2 p in
                let lam =
                  sub ~given:[ eq_xva; lp ] "cast_holes (Fin_hole, lambda)" (fun () ->
                      C.tick st.ch 2;
                      pay s_ft_a;
                      Constr.mkLambda (e, eq_xva, Constr.mkLambda (hz, ft_a, lp)))
                in
                head motive lam [| e_d |]
            in
            Check.check_built "cast_holes (Fin_hole)" ~given:[ p ] (Check.charged_since st.ch mark) res)
        in
        let p = ref arg in
        Array.iteri (fun k h -> p := cast !p k h) holes;
        Some (!p, lemmas)
      end)

(* [f st env depth arg dom] on a part of [st]'s ledger of its own: each argument the pass looks at has a budget of
   its own, which [C.Out_of_budget] ends like the entry's; its steps count toward the entry's total too. An
   exception ends the pass, which then reads no budget. *)
let in_part f st env depth arg dom =
  let entry_steps = st.ch.C.steps in
  st.ch.C.steps <- budget ();
  let r = f st env depth arg dom in
  st.ch.C.steps <- entry_steps;
  r

(* Whether [h] applied to [args] ([c]) is Lean's [Decidable.decide p inst] (literal arithmetic on), closed at
   [depth]; each comparison charged. *)
let is_closed_decide st depth h args c =
  Array.length args = 2
  && (match (st.l, Constr.kind h) with Some ls, Constr.Const (k, _) -> mem_const st k ls.decides | _ -> false)
  && C.closed st.ch depth c

(* Whether [dom] is src/Lean.v's [eq] of a closed [decide p inst] and a constructor, either way round: the
   proposition of [of_decide_eq_true]'s argument, whose computation may be all behind definitions (a [decide] on a
   definition's value, which holds no literal as written, a held decision's match among them). Two steps, then
   [is_closed_decide]. *)
let decide_eq st depth dom =
  match Constr.kind dom with
  | Constr.App (h, [| _; a; b |]) when is_eq_ind st.refs h ->
    C.tick st.ch 2;
    let dec c =
      let h, args = Constr.decompose_app c in
      is_closed_decide st depth h args c
    in
    (Constr.isConstruct b && dec a) || (Constr.isConstruct a && dec b)
  | _ -> false

(* [arg], whose expected type is the SProp type [dom], at the nesting [depth] of the environment [env], cast along the
   lemmas of its holes, with the lemmas it uses; or [None] when its type differs from [dom] at no hole, or when
   [cast_holes] keeps no hole on either side ([drop_dependent] dropped them all): no cast is counted then. With an
   open place ([open_place]) [arg] is first cast along the holes of its own type's side, by motives over its type
   ([cast_holes ~own:true]), then along those of [dom]; a lemma refused or not generated on either side leaves [arg]
   as it is. The SProp pass keeps its list of lemmas ([add_lemma_id]); the relevant pass names its lemmas from its
   trace ([lemma_lists]). *)
let transport_arg_in st env depth arg dom =
  let dom = C.beta st.ch depth dom in
  if not (has_nat_from st transport_min depth dom || has_fin_site st depth dom || decide_eq st depth dom) then None
  else
    match
      Option.map
        (fun ty ->
          let a = C.beta st.ch depth ty in
          (a, nat_diff st env depth a dom))
        (C.type_of st.ch env depth arg)
    with
    | exception (Other_values | Refused) -> None
    | None | Some (_, (_, [||], None)) -> None
    | Some (a, (shape, holes, opened)) -> (
      let shape_a, holes_a = Option.default (Keep, [||]) opened in
      let cast =
        Option.bind (cast_holes ~own:true st env depth a shape_a holes_a st.refs.nt_transport arg) (fun (arg, lemmas_a) ->
            Option.map
              (fun (p, lemmas) -> (p, Array.append lemmas_a lemmas))
              (cast_holes st env depth dom shape holes st.refs.nt_transport arg))
      in
      match cast with
      | None | Some (_, [||]) -> None
      | Some (_, lemmas) as r ->
        st.count <- st.count + 1;
        if not (in_relevant_pass st) then
          Array.iter (fun c -> add_lemma_id st (Constant.label (Option.get c))) lemmas;
        r)

let transport_arg st env depth arg dom = in_part transport_arg_in st env depth arg dom

(* The gate of the relevant path at [arg], whose expected type [dom] is relevant, at the nesting [depth]: when
   src/Lean.v registers [rel_transport], [dom] holds a closed Fin place outside every run of [Nat_succ] and
   [Nat_double] ([has_fin_site ~prune:true], asked of [dom] as it is, before any beta reduction), [arg]'s type
   differs from [dom] at Fin holes only (two closed values of records of one field down to a [Fin]: the Fin case;
   no literal arithmetic), and [dom]'s sort is read ([type_level_in]): the constant [rel_transport], [dom] beta
   reduced, the shape and holes of the differences and the level of [dom]'s sort; else [None]. The detector asks
   this only ([detect_rel]); the relevant pass then asks for the lemmas of the holes ([transport_rel_in]), which
   may be refused or not generated: an argument that passes the gate may still get no cast. *)
let rel_gate st env depth arg dom =
  match st.refs.nt_rel with
  | None -> None
  | Some rel -> (
    if not (has_fin_site ~prune:true st depth dom) then None
    else
      let dom = C.beta st.ch depth dom in
      match C.type_of st.ch env depth arg with
      | None -> None
      | Some ty -> (
        match nat_diff ~lit:false st env depth (C.beta st.ch depth ty) dom with
        | exception (Other_values | Refused) -> None
        | _, [||], _ -> None
        | shape, holes, _ -> (
          if not (Array.for_all (function Fin_hole _ -> true | Nat_hole _ | Val_hole _ | Rel_hole _ -> false) holes)
          then None
          else
            match type_level_in st env depth dom with
            | None -> None
            | Some level -> Some (rel, dom, shape, holes, level))))

(* [arg], whose expected type [dom] is relevant, at the nesting [depth], in the relevant pass ([Rel_cast]): when
   it passes [rel_gate], cast by [rel_transport@{u}] ([u] the level of [dom]'s sort) along the lemma of each of its
   holes that [cast_holes] keeps ([drop_dependent]), the motive built as the Fin case's at an SProp argument, with
   the lemmas it uses; [None] when it does not pass the gate, when no hole is kept, or when a lemma is refused or
   not generated. *)
let transport_rel_in st env depth arg dom =
  match rel_gate st env depth arg dom with
  | None -> None
  | Some (rel, dom, shape, holes, level) -> (
    match cast_holes st env depth dom shape holes (Constr.mkConstU (rel, inst1 level)) arg with
    | Some (_, [||]) -> None
    | r -> r)

let transport_rel_arg st env depth arg dom = in_part transport_rel_in st env depth arg dom

(* Whether [f] applied to [args] is [Nat_succ] or [Nat_double] applied to one argument, whose declared types
   [setup] has read once to be one relevant Nat argument to Nat: such an application has no SProp argument, so
   [transport_walk] reads no type for it and peels no product. *)
let unary_nat_head st f args =
  Array.length args = 1
  && ((st.unary_succ && is_nat_succ st.refs f) || (st.unary_double && is_double_head st.refs f))

(* Whether [dom], a binder's domain in a declared type, is an inductive type or one applied ([Decidable c],
   [Fin n]): the domains the relevant path looks at (a test of [dom]'s head as declared, no walk, no step). *)
let ind_headed dom =
  match Constr.kind dom with Constr.Ind _ -> true | Constr.App (h, _) -> Constr.isInd h | _ -> false

(* In the SProp pass with a detector ([Rel_detect d]), at the relevant argument [k] of [args] (its declared domain
   [dom] under the binders of [args.(lo)] to [args.(k - 1)]): ask [rel_gate] on the detector's state [d], whose
   ledger (a fresh part of [budget ()] for each argument it looks at, a total of its own) and memos are its own, so
   that the SProp pass's charges, memos and result are those it has without the relevant path. An argument that
   passes the gate ends the detection ([Rel_found]); so does a limit of the detector's (a part, the total, the
   nesting) or a failure, silently, never the SProp pass ([Rel_off]). It asks for no lemma and writes no cache. *)
let detect_rel st d env depth args lo k dom =
  d.ch.C.steps <- budget ();
  match rel_gate d env depth args.(k) (C.subst_walk d.ch depth args lo (k - lo) dom) with
  | Some _ -> st.rel_mode <- Rel_found
  | None -> ()
  | exception (C.Out_of_budget | C.Out_of_total) -> st.rel_mode <- Rel_off
  | exception (Check.Under_charge _ as e) -> raise e
  | exception e when CErrors.noncritical e -> st.rel_mode <- Rel_off

(* Keep the place [site] of a cast the pass placed in its trace: with no detector, nothing; while a detector looks
   or after it found an argument, the place only, no step (the relevant pass pays one step per cell when it
   starts); in the relevant pass, the place with the lemmas [lemmas] of the cast, one step. *)
let record st site relevant_cast lemmas =
  match st.rel_mode with
  | Rel_off -> ()
  | Rel_detect _ | Rel_found -> st.cells <- { site; relevant_cast; cell_lemmas = [] } :: st.cells
  | Rel_cast ->
    C.tick st.ch 1;
    st.cells <- { site; relevant_cast; cell_lemmas = lemma_labels lemmas } :: st.cells

(* [args], the arguments of [f] at the nesting [depth], the application [ord] of the walk ([site]), each SProp
   argument transported where it needs it, and, at each relevant argument whose declared domain is [ind_headed],
   the relevant mode's work ([rel_mode]). [f]'s type is read by [C.type_of]; each product it goes through is
   charged, and the arguments before it are substituted into a domain only for an SProp binder or such a relevant
   one (on the detector's ledger when detecting), and into the rest where a product must be exposed. *)
let transport_args st env depth ord f args =
  let n = Array.length args in
  let out = ref args in
  let set k a =
    if !out == args then begin
      C.tick st.ch n;
      out := Array.copy args
    end;
    !out.(k) <- a
  in
  let place k relevant_cast (a, ids) =
    set k a;
    record st (Arg (ord, k)) relevant_cast ids
  in
  (* [ty] is the type of [f] applied to the arguments before [k], under the binders that take [!out.(lo)] to
     [!out.(k - 1)]. *)
  let rec loop k lo ty =
    if k < n then begin
      C.tick st.ch 1;
      match Constr.kind ty with
      | Constr.Prod (na, dom, codom) ->
        if is_irrelevant_binder na then
          Option.iter (place k false)
            (transport_arg st env depth !out.(k) (C.subst_walk st.ch depth !out lo (k - lo) dom))
        else if ind_headed dom then begin
          match st.rel_mode with
          | Rel_cast ->
            Option.iter (place k true)
              (transport_rel_arg st env depth !out.(k) (C.subst_walk st.ch depth !out lo (k - lo) dom))
          | Rel_detect d -> detect_rel st d env depth !out lo k dom
          | Rel_off | Rel_found -> ()
        end;
        loop (k + 1) lo codom
      | _ -> (
        match C.expose_prod st.ch env depth (C.subst_walk st.ch depth !out lo (k - lo) ty) with
        | Some ty -> loop k k ty
        | None -> ())
    end
  in
  Option.iter (fun ty -> loop 0 0 ty) (C.type_of st.ch env depth f);
  !out

(* A let's cast: [v], the value of a let of the binder [na] and the declared type [t], at the nesting [depth], the place
   [ord] of the walk ([site]). When the binder is irrelevant (the let's type is a proposition), [v] is transported to
   [t] where its type differs from it, as an SProp argument is to its domain ([transport_arg]: the same gate, the
   holes of [nat_diff] with literal arithmetic's closed pairs and open places, a part of its own, the same caps and
   the same payments), and the cast is kept in the trace as argument 0 of the place: the kernel converts a let's
   value's type with its declared type as it converts an argument's type with its domain, and nothing else in the
   pass reads that pair. A proof is cast whether or not it is closed, as an argument is. The value of a relevant
   let is left as it is: the let's body reads it, and a cast would change it. *)
let transport_let st env depth ord na v t =
  if not (is_irrelevant_binder na) then v
  else
    match transport_arg st env depth v t with
    | Some (v', lemmas) ->
      record st (Arg (ord, 0)) false lemmas;
      v'
    | None -> v

(* [c] at the nesting [depth] under [env], each SProp argument of an application transported where it needs it
   ([transport_args]) and each let's value where it needs it ([transport_let]), one step per node. An application of [Nat_succ] or [Nat_double] has none: a literal of the
   importer's form holds no other node, so it is the same term after the walk and is returned as it is, for the
   steps of [walk_literal] (one at a hit of its memo), not those of its chain at each place, whatever the binders
   above it; a run of [Nat_succ] that is no literal is walked in one loop to its base ([map_succ_run]), so that no
   suffix of the run is asked again whether it is a literal. *)
let rec transport_walk st env depth c =
  C.tick st.ch 1;
  C.check_depth depth;
  let walk env = transport_walk st env (depth + 1) in
  let push d = Environ.push_rel d env in
  match Constr.kind c with
  | Constr.App (f, args) when unary_nat_head st f args ->
    if walk_literal st depth c then c
    else if is_nat_succ st.refs f then map_succ_run st depth c f args.(0) (transport_walk st env)
    else
      let x = walk env args.(0) in
      if x == args.(0) then c else C.app_ch st.ch f [| x |]
  | Constr.App (f, args) ->
    let f' = walk env f in
    let walked = C.smart_map_ch st.ch (walk env) args in
    let ord = st.apps in
    st.apps <- ord + 1;
    let args' = transport_args st env depth ord f' walked in
    if f' == f && args' == args then c else C.app_ch st.ch f' args'
  | Constr.Lambda (na, t, b) ->
    let t' = walk env t in
    let b' = walk (push (Context.Rel.Declaration.LocalAssum (na, t'))) b in
    if t' == t && b' == b then c else Constr.mkLambda (na, t', b')
  | Constr.Prod (na, t, b) ->
    let t' = walk env t in
    let b' = walk (push (Context.Rel.Declaration.LocalAssum (na, t'))) b in
    if t' == t && b' == b then c else Constr.mkProd (na, t', b')
  | Constr.LetIn (na, v, t, b) ->
    let v' = walk env v in
    let t' = walk env t in
    let ord = st.apps in
    st.apps <- ord + 1;
    let v' = transport_let st env depth ord na v' t' in
    let b' = walk (push (Context.Rel.Declaration.LocalDef (na, v', t'))) b in
    if v' == v && t' == t && b' == b then c else Constr.mkLetIn (na, v', t', b')
  | Constr.Proj (p, r, c0) ->
    let c0' = walk env c0 in
    if c0' == c0 then c else Constr.mkProj (p, r, c0')
  | _ -> c

(* [body], whose declared type is [ty], with its SProp result transported to [ty] under its binders, from the
   nesting [depth]; each binder charged. *)
let rec transport_result st env depth body ty =
  C.tick st.ch 1;
  C.check_depth depth;
  match (Constr.kind body, Constr.kind ty) with
  | Constr.Lambda (na, t, b), Constr.Prod (_, _, tb) ->
    let env = Environ.push_rel (Context.Rel.Declaration.LocalAssum (na, t)) env in
    let b' = transport_result st env (depth + 1) b tb in
    if b' == b then body else Constr.mkLambda (na, t, b')
  | _ ->
    if not ((has_nat_from st transport_min depth ty || has_fin_site st depth ty) && is_proposition st.ch env depth ty)
    then body
    else
      match transport_arg st env depth body ty with
      | Some (b, lemmas) ->
        record st Result false lemmas;
        b
      | None -> body

(* Whether the entry may need the pass: [ty], [body] or the type of a global they name holds one of the
   triggers (the rows' constants, [Nat_double], which every literal from 5000 on holds) or a constant of
   type Nat of value [transport_min] or more (its declared type read first, so that only a constant of type
   Nat looks up its value); or [ty] or [body] themselves, not the types of the globals they name, hold
   [OfNat.ofNat T n i] or a constant whose declared type ends in [T], for [T] a [data_record] (the Fin case:
   [(224 : UInt8) &&& 128], [b : UInt8]), or a closed [decide p inst] ([is_closed_decide]: literal arithmetic's,
   whose proposition may compute on large literals all behind definitions). *)
let may_apply st ty body =
  let big_const depth k c =
    match C.const_decl st.ch k with
    | Some cb when is_nat_ind st.refs cb.Declarations.const_type -> (
      match value st st.nat depth c with Some v -> Z.geq v transport_min | None -> false)
    | Some _ | None -> false
  in
  (* [h] applied to [args] is [OfNat.ofNat T n i] with [T] headed by a data record. *)
  let data_ofnat h args =
    match Constr.kind h with Constr.Const (k, _) -> mem_const st k st.of_nat && ofnat_at st data_record args | _ -> false
  in
  let seen = C.globref_table () in
  let rec scan types depth c =
    C.tick st.ch 1;
    C.check_depth depth;
    match Constr.kind c with
    | Constr.Const (k, _) ->
      if Option.has_some (C.table_find st.ch st.triggers k) || big_const depth k c || (types && data_typed_const st k)
      then raise_notrace Found;
      if types then global depth (GlobRef.ConstRef k)
    | Constr.Ind (ind, _) -> if types then global depth (GlobRef.IndRef ind)
    | Constr.Construct (cs, _) -> if types then global depth (GlobRef.ConstructRef cs)
    | Constr.App (h, args) when types && (data_ofnat h args || is_closed_decide st depth h args c) ->
      raise_notrace Found
    | _ -> Constr.iter (scan types (depth + 1)) c
  and global depth g =
    if Option.is_empty (C.table_find st.ch seen g) then begin
      C.table_add st.ch seen g ();
      Option.iter (scan false (depth + 1)) (global_type st g)
    end
  in
  try
    scan true 0 ty;
    scan true 0 body;
    false
  with Found -> true

(* The export's constants of the Lean name [path]: one step for the call and one per constant of the list the
   importer returns, charged once it is returned (its length is not known before). [setup] asks for 47 fixed
   names once per entry for the SProp pass and for the relevant pass, 59 with literal arithmetic ([setup_l], 66
   once the export declares Lean's [Nat.gcd]), and
   always 47 for the detector, which runs without it; the importer builds each list from the instances it declared
   of that one name. *)
let consts ctx ch path =
  let l = ctx.consts path in
  C.tick ch (1 + List.length l);
  l

let rec resolve ctx ch = function
  | Nat_type -> Nat_type
  | Any -> Any
  | Inst (path, ps) ->
    C.tick ch 1;
    Inst (consts ctx ch path, List.map (resolve ctx ch) ps)

(* The export's constants of each name of an operation. *)
let resolve_names ctx ch names =
  { funs = consts ctx ch names.funs; classes = consts ctx ch names.classes; inst_pat = resolve ctx ch names.inst_pat }

(* Whether [ty] is one relevant Nat argument to Nat. *)
let one_relevant_nat nt ty =
  match Constr.kind ty with
  | Constr.Prod (na, d, c) -> (not (is_irrelevant_binder na)) && is_nat_ind nt d && is_nat_ind nt c
  | _ -> false

(* Lean's [x ≤ y] and [x < y] at Nat as Lean's library states them, [LE.le Nat instLENat x y] and
   [LT.lt Nat instLTNat x y]: the hypotheses of Lean's [Nat.div_eq_of_lt_le], which the gate of the [Gcd] row reads
   ([gcd_gate]). *)
let le_pat = Inst ([ "LE"; "le" ], [ Nat_type; Inst ([ "instLENat" ], []); Any; Any ])

let lt_pat = Inst ([ "LT"; "lt" ], [ Nat_type; Inst ([ "instLTNat" ], []); Any; Any ])

(* The gate of the [Gcd] row ([setup_l]): whether each lemma the row relies on is declared and states what the row
   expects. For each, by its Lean name, the export's first constant of that name ([recs], [lefts], [rights], [mods],
   [quots]: the one the certificates use, [certify_gcd], [certify_mod] and [certify_div]), its declaration read
   ([C.const_decl], one step), and its declared type compared with the statement Lean v4.34.0 gives it, up to the
   bound variables' names, the binders in the order the certificates instantiate them:
   - [Nat.gcd_rec : ∀ m n, Nat.gcd m n = Nat.gcd (n % m) m], the same [Nat.gcd] on both sides;
   - [Nat.gcd_zero_left : ∀ y, Nat.gcd 0 y = y] and [Nat.gcd_zero_right : ∀ n, Nat.gcd n 0 = n];
   - [Nat.mod_add_div : ∀ m k, m % k + k * (m / k) = m], its [+] the class function at Nat's instance (the six
     arguments [mod_statement] reads);
   - [Nat.div_eq_of_lt_le : ∀ k n m, k * n ≤ m → m < (k + 1) * n → m / n = k].
   A binder is of type [Nat]; [=] is src/Lean.v's [eq] at [Nat]; [Nat.gcd] one of the export's [funs] at two
   operands; [%], [+], [*] and [/] the operations of [st.mod_op], the [Add] and [Mul] rows and [divs] as the pass
   reads them ([is_op]: the function at two operands, or the class function at Nat's instance at six); [≤] and [<]
   Lean's at [Nat] ([le] and [lt], [pat_matches]); a literal [0] or [1] any term the reader [r] values 0 or 1
   ([value]), as the cast form of [certify_gcd_zero] reads the theorem's zero, so a closed term, since a bound
   variable has no value; each bound variable where Lean's statement has it, so that a hypothesis is independent.
   A lemma with universes of its own states none of them ([theorem_parts] reads none). Each node read is one step,
   each constant compared one ([mem_const]), and [r] is a reader of the gate's own, whose memos no later read sees.
   [Ok] the row's three theorems when all five are declared with Lean's statements; else
   [Error (missing, misstated)]: the Lean names of no constant, and those of another statement, each with Lean's as
   [gcd_off_note] prints it, both in the order above. *)
let gcd_gate st r ~funs ~divs ~le ~lt ~recs ~lefts ~rights ~mods ~quots =
  let nt = st.refs and ch = st.ch in
  let add = (find_row st Add).op_consts in
  let mul = (find_row st Mul).op_consts in
  (* the head and arguments of the node [c], one step *)
  let node c =
    C.tick ch 1;
    Constr.decompose_app c
  in
  let var i c =
    C.tick ch 1;
    match Constr.kind c with Constr.Rel j -> j = i | _ -> false
  in
  let lit n c = match value st r 0 c with Some v -> Z.equal v (Z.of_int n) | None -> false in
  (* the operation [ops] at two operands, of which [x] and [y] hold, at [arity] arguments when it is given *)
  let op ?arity ops x y c =
    let h, args = node c in
    match Constr.kind h with
    | Constr.Const (k, _)
      when (match arity with Some n -> Array.length args = n | None -> true) && is_op st ops k args ->
      let a, b = operands args in
      x a && y b
    | _ -> false
  in
  (* the head of [c] when it is one of the export's [Nat.gcd] at two operands, of which [x] and [y] hold *)
  let gcd x y c =
    let h, args = node c in
    match Constr.kind h with
    | Constr.Const (k, _) when Array.length args = 2 && mem_const st k funs && x args.(0) && y args.(1) -> Some h
    | _ -> None
  in
  (* the relation [pat] at two sides, of which [x] and [y] hold *)
  let rel pat x y c =
    let _, args = node c in
    pat_matches st pat c && x args.(2) && y args.(3)
  in
  (* the body of the product [c] when [dom] holds of its binder's type *)
  let prod dom c =
    C.tick ch 1;
    match Constr.kind c with Constr.Prod (_, d, b) when dom d -> Some b | _ -> None
  in
  let rec nats n c = if n = 0 then Some c else Option.bind (prod (is_nat_ind nt) c) (nats (n - 1)) in
  (* the two sides of [c] when it is [x = y] at Nat *)
  let eq c =
    let h, args = node c in
    if is_eq_ind nt h && Array.length args = 3 && is_nat_ind nt args.(0) then Some (args.(1), args.(2)) else None
  in
  (* the two sides of the equation under the [n] binders of type Nat of [c] *)
  let sides n c = Option.bind (nats n c) eq in
  let rec_stated ty =
    match sides 2 ty with
    | Some (x, y) -> (
      match gcd (var 2) (var 1) x with
      | Some g -> (
        match gcd (op st.mod_op (var 1) (var 2)) (var 2) y with Some g' -> C.equal ch 0 g g' | None -> false)
      | None -> false)
    | None -> false
  in
  let zero_stated ~left ty =
    match sides 1 ty with
    | Some (x, y) -> Option.has_some (if left then gcd (lit 0) (var 1) x else gcd (var 1) (lit 0) x) && var 1 y
    | None -> false
  in
  let mod_stated ty =
    match sides 2 ty with
    | Some (x, y) ->
      op ~arity:6 add (op st.mod_op (var 2) (var 1)) (op mul (var 1) (op divs (var 2) (var 1))) x && var 2 y
    | None -> false
  in
  let div_stated ty =
    let lo = rel le (op mul (var 3) (var 2)) (var 1) in
    let hi = rel lt (var 2) (op mul (op add (var 4) (lit 1)) (var 3)) in
    match Option.bind (Option.bind (Option.bind (nats 3 ty) (prod lo)) (prod hi)) eq with
    | Some (x, y) -> op divs (var 3) (var 4) x && var 5 y
    | None -> false
  in
  let verdict (name, lean, stated, ks) =
    match ks with
    | [] -> (name, lean, `Missing)
    | k :: _ -> (
      match C.const_decl ch k with
      | Some cb when mono cb && stated cb.Declarations.const_type -> (name, lean, `Stated k)
      | Some _ | None -> (name, lean, `Misstated))
  in
  let verdicts =
    List.map verdict
      [
        ("Nat.gcd_rec", "forall m n, Nat.gcd m n = Nat.gcd (n % m) m", rec_stated, recs);
        ("Nat.gcd_zero_left", "forall y, Nat.gcd 0 y = y", zero_stated ~left:true, lefts);
        ("Nat.gcd_zero_right", "forall n, Nat.gcd n 0 = n", zero_stated ~left:false, rights);
        ("Nat.mod_add_div", "forall m k, m % k + k * (m / k) = m", mod_stated, mods);
        ("Nat.div_eq_of_lt_le", "forall k n m, k * n <= m -> m < (k + 1) * n -> m / n = k", div_stated, quots);
      ]
  in
  match List.map (fun (_, _, v) -> v) verdicts with
  | [ `Stated gcd_rec; `Stated gcd_zero_left; `Stated gcd_zero_right; `Stated _; `Stated _ ] ->
    Ok { gcd_rec; gcd_zero_left; gcd_zero_right }
  | _ ->
    let missing (name, _, v) = match v with `Missing -> Some name | `Stated _ | `Misstated -> None in
    let misstated (name, lean, v) = match v with `Misstated -> Some (name, lean) | `Stated _ | `Missing -> None in
    Error (List.filter_map missing verdicts, List.filter_map misstated verdicts)

(* Literal arithmetic's view of the export at one entry, when [l_refs ()] is [Some] (in [setup], inside the stop
   handler of [transport], each read charged), read on the entry's state [st] without it ([setup]), from which it
   takes the context, the ledger, the references, the rows, the Fin case's rows and [%]: 12 fixed names more (19
   once the export declares Lean's [Nat.gcd]); the constants of the Fin case's rows of [sub_names], [shl_names],
   [lor_names] and [div_names] (found by those very names) for the [Sub], [Shl] and [Lor] rows and the [Div] form,
   those of [%] ([mod_op], which [nat_form] reads from the state for the [Rem] form), and Lean's [Nat.gcd] with its
   three certificate theorems for the [Gcd] row among the held functions when the gate passes each lemma the row
   relies on ([gcd_gate]) ([Shl] and [Lor] kept apart in [bits], gated by [bits_on]); Lean's [Bool] (the inductive
   type that ends [Decidable.decide]'s declared type, each product peeled one step, its level read from its
   arity); Lean's [Int.NonNeg] (the inductive type that heads [Int.le]'s body, each lambda peeled one step); Lean's
   [Decidable] (the inductive type that heads [Decidable.decide]'s second binder) and Lean's [False] (the codomain
   of the body of [Not], the constant that heads the field of [Decidable.isFalse]); and the function without
   universes of [Nat.pred] with its [toN_pred] proof. Each read that fails gives [None], never an exception. *)
let setup_l st lr =
  let ctx = st.ctx and ch = st.ch and nt = st.refs and rows = st.rows and mod_op = st.mod_op in
  let fin_row names = (List.find (fun row -> row.fin_spec.fin_names == names) st.fin_ops).fin_op_consts in
  let ev_rows = List.map (fun spec -> { spec; op_consts = fin_row spec.names }) ev_op_specs in
  let divs = fin_row div_names in
  let pred =
    Option.map
      (fun k ->
        let pred = Constr.mkConstU (k, UVars.Instance.empty) in
        (pred, app lr.lr_pred [| pred; refl_nat nt (nat_zero nt); lam1 nt (refl_nat nt r1) |]))
      (List.find_opt (mono_const ch) (consts ctx ch [ "Nat"; "pred" ]))
  in
  let div_thms = consts ctx ch [ "Nat"; "div_eq_of_lt_le" ] in
  let mod_thms = consts ctx ch [ "Nat"; "mod_add_div" ] in
  let or_thms = consts ctx ch [ "Nat"; "two_pow_add_eq_or_of_lt" ] in
  (* Lean's [Nat.gcd] with the lemmas its row relies on, read by name from the import's own map as the other
     theorems are (one [consts] call; seven more when the export declares [Nat.gcd]: [Nat.gcd_rec],
     [Nat.gcd_zero_left], [Nat.gcd_zero_right], and the two names each of Lean's [≤] and [<] at Nat, [le_pat] and
     [lt_pat]; its [Nat.mod_add_div] and [Nat.div_eq_of_lt_le] are [mod_thms] and [div_thms]). The gate
     ([gcd_gate]) reads the declared statement of the first constant of each of the five and checks that it is the
     one Lean v4.34.0 gives, up to the bound variables' names: [∀ m n, Nat.gcd m n = Nat.gcd (n % m) m],
     [∀ y, Nat.gcd 0 y = y], [∀ n, Nat.gcd n 0 = n], [∀ m k, m % k + k * (m / k) = m] and
     [∀ k n m, k * n ≤ m → m < (k + 1) * n → m / n = k], its [0] and [1] any term that the evaluator's reader below
     without the [Gcd] row values 0 and 1, on memos of its own. The [Gcd] row is on when each of the five is
     declared and states that ([Gcd_on]); else there is no row, and [Gcd_off] holds the names the export lacks and
     those it declares with another statement, for the line that names each ([gcd_off_note]); never a hand copy of
     a theorem. *)
  let gcd_funs = consts ctx ch gcd_names.funs in
  let gcd_rows, gcd_thms, gcd =
    match gcd_funs with
    | [] -> ([], None, Gcd_absent)
    | _ -> (
      let recs = consts ctx ch [ "Nat"; "gcd_rec" ] in
      let lefts = consts ctx ch [ "Nat"; "gcd_zero_left" ] in
      let rights = consts ctx ch [ "Nat"; "gcd_zero_right" ] in
      let le = resolve ctx ch le_pat in
      let lt = resolve ctx ch lt_pat in
      let r =
        nat_reader (rows @ ev_rows) (Some { div_op = divs; div_thms; div_lr = lr; mod_thms; or_thms; gcd_thms = None })
      in
      match gcd_gate st r ~funs:gcd_funs ~divs ~le ~lt ~recs ~lefts ~rights ~mods:mod_thms ~quots:div_thms with
      | Ok gt ->
        ( [ { spec = gcd_spec; op_consts = { funs = gcd_funs; classes = []; inst_pat = Any } } ],
          Some gt,
          Gcd_on gcd_funs )
      | Error (missing, misstated) -> ([], None, Gcd_off { funs = gcd_funs; missing; misstated; logged = false }))
  in
  let beqs = consts ctx ch [ "Nat"; "beq" ] in
  let bles = consts ctx ch [ "Nat"; "ble" ] in
  let decides = consts ctx ch [ "Decidable"; "decide" ] in
  let decide_thms = consts ctx ch [ "decide_eq_true" ] in
  let dvds = consts ctx ch [ "Dvd"; "dvd" ] in
  let instdvds = consts ctx ch [ "Nat"; "instDvd" ] in
  let int_les = consts ctx ch [ "Int"; "le" ] in
  let rec under_prods depth ty =
    C.tick ch 1;
    C.check_depth depth;
    match Constr.kind ty with Constr.Prod (_, _, b) -> under_prods (depth + 1) b | _ -> ty
  in
  let rec under_lambdas depth c =
    C.tick ch 1;
    C.check_depth depth;
    match Constr.kind c with Constr.Lambda (_, _, b) -> under_lambdas (depth + 1) b | _ -> c
  in
  let head_ind c = match Constr.kind (fst (Constr.decompose_app c)) with Constr.Ind (ind, _) -> Some ind | _ -> None in
  let bool =
    List.find_map
      (fun k ->
        match Option.bind (C.const_decl ch k) (fun cb -> head_ind (under_prods 0 cb.Declarations.const_type)) with
        | None -> None
        | Some ind -> (
          match Option.map Constr.kind (C.ind_type ch 0 ind UVars.Instance.empty) with
          | Some (Constr.Sort Sorts.Set) -> Some (ind, Univ.Level.set)
          | Some (Constr.Sort (Sorts.Type u)) -> Option.map (fun l -> (ind, l)) (Univ.Universe.level u)
          | Some _ | None -> None))
      decides
  in
  let nonneg =
    List.find_map
      (fun k ->
        match C.const_decl ch k with
        | Some cb -> Option.bind (C.def_body ch 0 UVars.Instance.empty cb) (fun b -> head_ind (under_lambdas 0 b))
        | None -> None)
      int_les
  in
  let decidable =
    List.find_map
      (fun k ->
        match Option.map (fun cb -> Constr.kind cb.Declarations.const_type) (C.const_decl ch k) with
        | Some (Constr.Prod (_, _, b)) -> (
          C.tick ch 1;
          match Constr.kind b with
          | Constr.Prod (_, d, _) -> (
            match Constr.kind (fst (Constr.decompose_app d)) with Constr.Ind (ind, u) -> Some (ind, u) | _ -> None)
          | _ -> None)
        | Some _ | None -> None)
      decides
  in
  let lfalse =
    Option.bind decidable (fun (ind, u) ->
        match Option.map Constr.kind (C.ctor_type ch 0 (ind, 1) u) with
        | Some (Constr.Prod (_, _, b)) -> (
          C.tick ch 1;
          match Constr.kind b with
          | Constr.Prod (_, d, _) -> (
            match Constr.kind (fst (Constr.decompose_app d)) with
            | Constr.Const (k, ku) -> (
              match Option.bind (C.const_decl ch k) (C.def_body ch 0 ku) with
              | Some body -> (
                match Constr.kind (under_lambdas 0 body) with Constr.Prod (_, _, cod) -> head_ind cod | _ -> None)
              | None -> None)
            | _ -> None)
          | _ -> None)
        | Some _ | None -> None)
  in
  let all_rows = rows @ ev_rows @ gcd_rows in
  let bit_rows, plain_rows = List.partition (fun row -> is_bit_op row.spec.op) all_rows in
  {
    lr;
    ev_reader = nat_reader all_rows (Some { div_op = divs; div_thms; div_lr = lr; mod_thms; or_thms; gcd_thms });
    divs;
    held = List.concat_map (fun row -> row.op_consts.funs) plain_rows @ divs.funs @ mod_op.funs;
    bits = List.concat_map (fun row -> row.op_consts.funs) bit_rows;
    beqs;
    bles;
    decides;
    decide_thms;
    dvds;
    instdvds;
    bool;
    nonneg;
    decidable;
    lfalse;
    pred;
    ctors = C.constructor_table ();
    valued = [];
    eq_values = [];
    op_classes =
      List.concat_map (fun row -> row.op_consts.classes) plain_rows @ divs.classes @ mod_op.classes;
    gcd;
  }

(* The pass at the entry [entry]: the entry's view of the export, read once and charged as the rest of its part
   (the rows' constants, the constants of the Fin case and its rows, the declared types of [Nat_succ] and
   [Nat_double], see [unary_nat_head], and, last, literal arithmetic's view when [lrefs] is [Some], read on the
   state without it, whose readers the gate of the [Gcd] row uses: [setup_l], [gcd_gate]), and empty memos. *)
let setup ctx refs lrefs ch entry ty =
  let rows = List.map (fun spec -> { spec; op_consts = resolve_names ctx ch spec.names }) op_specs in
  let fin_ops =
    List.map (fun fin_spec -> { fin_spec; fin_op_consts = resolve_names ctx ch fin_spec.fin_names }) fin_op_specs
  in
  let of_nat = consts ctx ch [ "OfNat"; "ofNat" ] in
  let inst_of_nat = consts ctx ch [ "instOfNatNat" ] in
  let triggers = C.canonical_constant_table () in
  List.iter
    (fun k -> C.table_add ch triggers k ())
    (refs.nt_double :: List.concat_map (fun row -> row.op_consts.funs @ row.op_consts.classes) rows);
  let mod_op = resolve_names ctx ch mod_names in
  let unary_succ =
    match C.ctor_type ch 0 (refs.nt_nat, 2) UVars.Instance.empty with
    | Some ty -> one_relevant_nat refs ty
    | None -> false
  in
  let unary_double =
    match C.const_type ch 0 refs.nt_double UVars.Instance.empty with
    | Some ty -> one_relevant_nat refs ty
    | None -> false
  in
  let st =
    {
      ctx;
      refs;
      ch;
      entry;
      rows;
      l = None;
      of_nat;
      inst_of_nat;
      triggers;
      mod_op;
      unary_succ;
      unary_double;
      lemma_ops = [];
      records = C.ind_table ();
      fin_consts = C.constant_table ();
      data_records = C.ind_table ();
      data_consts = C.constant_table ();
      fin_ops;
      nat = nat_reader rows None;
      fin_reader =
        { ceiling = fin_ceiling; divisor_by_value = true; rmemo = C.memo (); rconsts = C.constant_table () };
      param_reader =
        { ceiling = param_ceiling; divisor_by_value = false; rmemo = C.memo (); rconsts = C.constant_table () };
      nat_lits = C.value_table ();
      lit_memo = C.memo ();
      walk_memo = C.memo ();
      walk_lits = Array.make walk_lits_max Constr.mkProp;
      walk_lits_n = 0;
      lit_lits = Array.make walk_lits_max Constr.mkProp;
      lit_lits_n = 0;
      next = 0;
      count = 0;
      lemmas = [];
      lemma_ids = C.id_table ();
      apps = 0;
      cells = [];
      rel_mode = Rel_off;
      prop_entry = lazy (is_proposition ch ch.C.genv 0 ty);
      open_consts = C.constant_table ();
      open_ctors = C.constructor_table ();
      dep_heads = C.globref_table ();
    }
  in
  match lrefs with None -> st | Some lr -> { st with l = Some (setup_l st lr) }

(* The detector of the SProp pass [st] of an entry of type [ty], when src/Lean.v registers [rel_transport]: on a
   ledger of its own, its own part reads whether [ty] is a proposition ([is_proposition] at depth 0) and sets up a
   state of its own (literal arithmetic off: the 47 fixed names only); when [ty] is one, [st] detects
   ([Rel_detect]). A limit or a failure of that part leaves [st] as it is ([Rel_off]), and nothing is logged. *)
let start_detection ctx refs env entry ty st =
  match refs.nt_rel with
  | None -> ()
  | Some _ -> (
    let ch = C.create env ~steps:(budget ()) ~total:(total_budget ()) in
    match if is_proposition ch env 0 ty then Some (setup ctx refs None ch entry ty) else None with
    | Some d -> st.rel_mode <- Rel_detect d
    | None -> ()
    | exception e when CErrors.noncritical e -> ())

(* The order of the walk on the places of casts ([site]): the applications by their ordinals, the arguments of one
   application by their index, the whole value last. *)
let site_order a b =
  match (a, b) with
  | Result, Result -> 0
  | Result, Arg _ -> 1
  | Arg _, Result -> -1
  | Arg (o, k), Arg (o', k') -> if o <> o' then compare o o' else compare k k'

(* How many of the places of [base] (the SProp pass's casts, in the walk's order) [cells] (the relevant pass's
   casts, in the same order) casts too, the cells of [cells] that cast an SProp argument at no place of [base]
   (extra places), and how many cells of [cells] are relevant casts, one step on [ch] for each cell of either
   list. *)
let merge_sites ch base cells =
  let rec go kept extra relevant base cells =
    match (base, cells) with
    | [], [] -> (kept, List.rev extra, relevant)
    | _ :: base, [] ->
      C.tick ch 1;
      go kept extra relevant base []
    | _, c :: cells when c.relevant_cast ->
      C.tick ch 1;
      go kept extra (relevant + 1) base cells
    | [], c :: cells ->
      C.tick ch 1;
      go kept (c :: extra) relevant [] cells
    | b :: base', c :: cells' ->
      let o = site_order b.site c.site in
      if o = 0 then begin
        C.tick ch 2;
        go (kept + 1) extra relevant base' cells'
      end
      else if o < 0 then begin
        C.tick ch 1;
        go kept extra relevant base' cells
      end
      else begin
        C.tick ch 1;
        go kept (c :: extra) relevant base cells'
      end
  in
  go 0 [] 0 base cells

(* The two lemma lists of an accepted relevant pass's line: [base_ids] (the SProp pass's, as its own line prints
   them) followed by the lemmas of the [extra] SProp casts it does not name; then every other lemma of [cells], in
   the order of first use, each once. Each lemma looked at charged on [ch]. *)
let lemma_lists ch base_ids extra cells =
  let seen = C.id_table () in
  let add acc id =
    if Option.is_empty (C.table_find ch seen id) then begin
      C.table_add ch seen id ();
      id :: acc
    end
    else acc
  in
  let add_cells acc cs = List.fold_left (fun acc c -> List.fold_left add acc c.cell_lemmas) acc cs in
  let ids = add_cells (List.fold_left add [] base_ids) extra in
  let rids = add_cells [] cells in
  (List.rev ids, List.rev rids)

(* The relevant pass of the entry [entry] (the detector found an argument, and the SProp pass, whose casts are
   [base] with the lemmas [base_ids] and whose value is [saved], neither stopped nor failed): Lean's value walked
   again with the relevant casts and the SProp casts ([Rel_cast]), on a ledger of its own (the same part and total
   budgets) and with fresh memos. It pays first one step for each cell of [base]. Its value is kept when it casts
   at least one relevant argument and casts an SProp argument at each place of [base]; it may cast more.
   Otherwise ([None]) the SProp pass's result stands: silently when no relevant argument is cast; with a line when
   the pass stops (a part, the nesting, the total), fails or misses a place of [base]. *)
let relevant_pass ctx refs lrefs env entry ty body base base_ids saved =
  let k0 = List.length base in
  let ch = C.create env ~steps:(budget ()) ~total:(total_budget ()) in
  let stop msg =
    ctx.log Pp.(str "the relevant pass " ++ msg ++ str "; no relevant argument is cast");
    None
  in
  match
    let st = setup ctx refs lrefs ch entry ty in
    st.rel_mode <- Rel_cast;
    C.tick ch k0;
    let value = transport_result st env 0 (transport_walk st env 0 body) ty in
    let cells = List.rev st.cells in
    let kept, extra, relevant = merge_sites ch base cells in
    if relevant = 0 then `No_cast
    else if kept < k0 then `Keeps kept
    else
      let lemmas, relevant_lemmas = lemma_lists ch base_ids extra cells in
      `Value { value; count = st.count; lemmas; relevant; relevant_lemmas; saved }
  with
  | `No_cast -> None
  | `Value t -> Some t
  | `Keeps kept -> stop Pp.(str "keeps " ++ int kept ++ str " of the SProp pass's " ++ int k0 ++ str " cast sites")
  | exception C.Out_of_budget ->
    stop
      Pp.(
        str "stops: it needs more than " ++ int (budget ()) ++ str " steps or a nesting deeper than " ++ int C.max_depth)
  | exception C.Out_of_total -> stop Pp.(str "stops: it needs more than " ++ int (total_budget ()) ++ str " steps in total")
  | exception Check.Under_charge u -> Check.refuse u
  | exception e when CErrors.noncritical e ->
    (* A fixed text and the exception's name, as for the SProp pass. *)
    stop Pp.(str "fails (" ++ str (Printexc.exn_slot_name e) ++ str ")")

let transport ctx env ~entry ty body =
  Check.for_entry @@ fun () ->
  match refs () with
  | Some refs when registered op_specs -> (
    let lrefs = l_refs () in
    let ch = C.create env ~steps:(budget ()) ~total:(total_budget ()) in
    match
      let st = setup ctx refs lrefs ch entry ty in
      if not (may_apply st ty body) then None
      else begin
        start_detection ctx refs env entry ty st;
        Some (st, transport_result st env 0 (transport_walk st env 0 body) ty)
      end
    with
    | None -> None
    | Some (st, body') -> (
      (* The list of lemmas has one element per charged insertion of [add_lemma_id]. *)
      let lemmas = List.rev st.lemmas in
      let sprop =
        if st.count = 0 then None else Some { sprop_value = body'; sprop_count = st.count; sprop_lemmas = lemmas }
      in
      match
        match st.rel_mode with
        | Rel_found -> relevant_pass ctx refs lrefs env entry ty body (List.rev st.cells) lemmas sprop
        | Rel_off | Rel_detect _ | Rel_cast -> None
      with
      | Some _ as t -> t
      | None ->
        Option.map
          (fun s ->
            { value = s.sprop_value; count = s.sprop_count; lemmas = s.sprop_lemmas; relevant = 0;
              relevant_lemmas = []; saved = None })
          sprop)
    | exception C.Out_of_budget ->
      ctx.log
        Pp.(
          str "the transport pass stops: it needs more than " ++ int (budget ()) ++ str " steps or a nesting deeper than "
          ++ int C.max_depth ++ str "; the value is left as Lean's");
      None
    | exception C.Out_of_total ->
      ctx.log
        Pp.(
          str "the transport pass stops: it needs more than " ++ int (total_budget ())
          ++ str " steps in total; the value is left as Lean's");
      None
    | exception Check.Under_charge u -> Check.refuse u
    | exception e when CErrors.noncritical e ->
      (* A fixed text and the exception's name: the error itself may hold terms of any size. *)
      ctx.log
        Pp.(str "the transport pass fails (" ++ str (Printexc.exn_slot_name e) ++ str "); the value is left as Lean's");
      None)
  | Some _ | None -> None
