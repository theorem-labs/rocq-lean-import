(* The debug option Lean Transport Check Charges of the transport pass (see the .mli): each checked proof builder's
   tree, counted uncharged, against the steps it charged. *)

module C = LeanChargedTerm

let { Goptions.get = enabled } =
  Goptions.declare_bool_option_and_ref ~stage:Interp ~key:[ "Lean"; "Transport"; "Check"; "Charges" ] ~value:false ()

type measure = Steps_charged | Size

type under_charge = { builder : string; nodes : int; allowed : int; measure : measure }

exception Under_charge of under_charge

let refuse u =
  CErrors.user_err
    Pp.(
      str "Lean Transport Check Charges: " ++ str u.builder ++ str " built a proof of " ++ int u.nodes
      ++ str " nodes for " ++ int u.allowed ++ str " "
      ++ str (match u.measure with Steps_charged -> "steps charged" | Size -> "its size"))

(* The hash of a term for [memo]: a run of applications of a leaf (a constant or a constructor) to one argument, as
   a literal's [Nat_succ] and [Nat_double] and a binary literal's [xO] and [xI] are, read whole, each head's own hash
   mixed in, and the term the run ends at by [Hashtbl.hash]. [Hashtbl.hash] alone reads ten values among at most a
   hundred nodes, the names inside the first heads among them, so that every literal of the same few top levels, and
   every suffix of a unary one, would share one bucket, which each lookup then scans. The run is a path: reading it
   costs one visit per node however much the term is shared ([Constr.hash] would walk the whole tree). *)
let spine_hash c =
  let rec go h c =
    match Constr.kind c with
    | Constr.App (f, [| x |]) when Constr.isConst f || Constr.isConstruct f ->
      go (Hashset.Combine.combine h (Constr.hash f)) x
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
   saturating at [max_int]. *)
let tree_size =
  let add a b = if a > max_int - b then max_int else a + b in
  let rec size c =
    match Phys_table.find_opt memo c with
    | Some n -> n
    | None ->
      let n = Constr.fold (fun a x -> add a (size x)) (1 + C.universe_data c) c in
      Phys_table.add memo c n;
      n
  in
  size

let mark ch = ch.C.steps

let charged_since ch mark = mark - ch.C.steps

let check_built builder ?(given = []) ?(own = []) paid res =
  if enabled () then begin
    let nodes = List.fold_left (fun a c -> a - tree_size c) (tree_size res) (given @ own) in
    if nodes > paid then raise (Under_charge { builder; nodes; allowed = paid; measure = Steps_charged })
  end;
  res

let check_cert ch builder ?given mark size res =
  if enabled () then begin
    let nodes = tree_size res in
    if nodes > size then raise (Under_charge { builder; nodes; allowed = size; measure = Size })
  end;
  check_built builder ?given (charged_since ch mark) res
