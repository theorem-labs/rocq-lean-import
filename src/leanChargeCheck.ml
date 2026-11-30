(* The debug option Lean Transport Check Charges of the transport pass (see the .mli): each checked proof builder's
   tree, counted uncharged, against the steps it charged. *)

module C = LeanChargedTerm

let { Goptions.get = enabled } =
  Goptions.declare_bool_option_and_ref ~stage:Interp ~key:[ "Lean"; "Transport"; "Check"; "Charges" ] ~value:false ()

(* What a builder's tree is compared with: the steps it charged, or the size of the certificate it built. *)
type measure = Steps_charged | Size

(* [builder] built a tree of [nodes] nodes for [allowed] of [measure]: for [Steps_charged], its tree less the trees
   of the proofs it was given and of the outer pair's own terms it placed ([check_built]'s [given] and [own]), and
   the steps it charged plus [extra] less the trees of [replaced]; for [Size], its whole tree. *)
type under_charge = { builder : string; nodes : int; allowed : int; measure : measure }

exception Under_charge of under_charge

let refuse u =
  CErrors.user_err
    Pp.(
      str "Lean Transport Check Charges: " ++ str u.builder ++ str " built a proof of " ++ int u.nodes
      ++ str " nodes for " ++ int u.allowed ++ str " "
      ++ str (match u.measure with Steps_charged -> "steps charged" | Size -> "its size"))

(* Whether [f] applied to one argument continues a run of [spine_hash] and [tree_size]: a constant or a constructor,
   as a literal's [Nat_succ] and [Nat_double] and a binary literal's [xO] and [xI] are. *)
let run_head f = Constr.isConst f || Constr.isConstruct f

(* The hash of a term for [memo]: a run of applications of a [run_head] to one argument read whole, each head's own
   hash mixed in, and the term the run ends at by [Hashtbl.hash]. [Hashtbl.hash] alone reads ten values among at
   most a hundred nodes, the names inside the first heads among them, so that every literal of the same few top
   levels would share one bucket, which each lookup then scans. A hash costs one visit per level of the run however
   much the term is shared ([Constr.hash] would walk the whole tree), so hashing every suffix of a run of [n] levels
   would cost about [n * n] visits: [tree_size] keeps only a run's top and the term it ends at. *)
let spine_hash c =
  let rec go h c =
    match Constr.kind c with
    | Constr.App (f, [| x |]) when run_head f -> go (Hashset.Combine.combine h (Constr.hash f)) x
    | _ -> Hashset.Combine.combine h (Hashtbl.hash c)
  in
  go 0 c

module Phys_table = Hashtbl.Make (struct
  type t = Constr.t

  let equal = ( == )
  let hash = spine_hash
end)

(* The tree sizes the checks have counted in the entry, by pointer: one table, shared by every check of the entry and
   emptied at its end ([for_entry]). *)
let memo : int Phys_table.t = Phys_table.create 256

let for_entry f = Fun.protect ~finally:(fun () -> Phys_table.reset memo) f

(* The tree size of a term as [C.size] counts it (each node with its universe data), by pointer memoized in [memo],
   saturating at [max_int]. A run of [run_head] applications is walked in a loop, as [C.unary_run] walks one, and
   only its top and the term it ends at are kept: a fresh unary literal of [n] levels costs about [n] visits (two
   hashes of the top, one walk), where keeping each suffix would hash each again. *)
let tree_size =
  let add a b = if a > max_int - b then max_int else a + b in
  (* the term under the run at [c], the run's length [j] and [u] plus its heads' universe data *)
  let rec run c j u =
    match Constr.kind c with
    | Constr.App (f, [| x |]) when run_head f -> run x (j + 1) (u + C.universe_data f)
    | _ -> (c, j, u)
  in
  let rec size c =
    match Phys_table.find_opt memo c with
    | Some n -> n
    | None ->
      let n =
        match run c 0 0 with
        | b, j, u when j > 0 ->
          (* each application of the run and its head *)
          add ((2 * j) + u) (size b)
        | _ -> Constr.fold (fun a x -> add a (size x)) (1 + C.universe_data c) c
      in
      Phys_table.add memo c n;
      n
  in
  size

let mark ch = ch.C.steps

let charged_since ch mark = mark - ch.C.steps

let check_built builder ?(given = []) ?(own = []) ?(replaced = []) ?(extra = 0) paid res =
  if enabled () then begin
    let nodes = List.fold_left (fun a c -> a - tree_size c) (tree_size res) (given @ own) in
    let room = List.fold_left (fun a c -> a + tree_size c) 0 replaced in
    let allowed = paid + extra - room in
    if nodes > allowed then raise (Under_charge { builder; nodes; allowed; measure = Steps_charged })
  end;
  res

let check_cert ch builder ?given mark size res =
  if enabled () then begin
    let nodes = tree_size res in
    if nodes > size then raise (Under_charge { builder; nodes; allowed = size; measure = Size })
  end;
  check_built builder ?given (charged_since ch mark) res
