(************************************************************************)
(*         *   The Coq Proof Assistant / The Coq Development Team       *)
(*  v      *   INRIA, CNRS and contributors - Copyright 1999-2019       *)
(* <O___,, *       (see CREDITS file for the list of authors)           *)
(*   \VV/  **************************************************************)
(*    //   *    This file is distributed under the terms of the         *)
(*         *     GNU Lesser General Public License Version 2.1          *)
(*         *     (see LICENSE file for the text of the license)         *)
(************************************************************************)

open Names
open Univ
open UVars
module RelDecl = Context.Rel.Declaration
open LeanExpr

let __ () = assert false
let invalid = Constr.(mkApp (mkSet, [| mkSet |]))

let add_universe l ~lbound g =
  let g = UGraph.add_universe l ~strict:false g in
  UGraph.enforce_constraint (lbound, Le, l) g

let quickdef ~name ~types ~univs body =
  let entry = Declare.definition_entry ?types ~univs body in
  let scope = Locality.(Global ImportDefaultBehavior) in
  let kind = Decls.(IsDefinition Definition) in
  let uctx =
    UState.empty
    (* used for ubinders and hook *)
  in
  Declare.declare_entry ~name ~scope ~kind ~impargs:[] ~uctx entry

type extended_level = Level of Level.t | LSProp

type scheme_family = SchemeSProp | SchemeType

(** produce [args, recargs] inside mixed context [args/recargs] [info] is in
    reverse order, ie the head is about the last arg in application order

    examples: [] -> [],[] [false] -> [1],[] [true] -> [2],[1] [true;false] ->
    [3;2],[1] [false;true] -> [3;1],[2] [false;false] -> [2;1],[] [true;true] ->
    [4;2],[3;1] *)
let reorder_inside_core info =
  let rec aux i args recargs = function
    | [] -> (args, recargs)
    | false :: info -> aux (i + 1) (i :: args) recargs info
    | true :: info -> aux (i + 2) ((i + 1) :: args) (i :: recargs) info
  in
  aux 1 [] [] info

let reorder_inside info =
  let args, recargs = reorder_inside_core info in
  CArray.map_of_list Constr.mkRel (List.append args recargs)

let rec insert_after k ((n, t) as v) c =
  if k = 0 then Constr.mkProd (n, t, Vars.lift 1 c)
  else
    match Constr.kind c with
    | Prod (na, a, b) -> Constr.mkProd (na, a, insert_after (k - 1) v b)
    | _ -> assert false

let insert_after k (n, t) c =
  insert_after k (n, Vars.lift k t) (Vars.subst1 invalid c)

let rec reorder_outside info hyps c =
  match (info, hyps) with
  | [], [] -> (c, 0)
  | false :: info, (n, t) :: hyps ->
    let c, k = reorder_outside info hyps c in
    (Constr.mkProd (n, t, c), k + 1)
  | true :: info, (n, t) :: rhyp :: hyps ->
    let c, k = reorder_outside info hyps c in
    let c = insert_after k rhyp c in
    (Constr.mkProd (n, t, c), k + 1)
  | _ -> assert false

(** produce [forall args recargs, P (C args)] from mixed
    [forall args/recargs, P (C args)] *)
let reorder_outside info ft =
  let hyps, out = Term.decompose_prod ft in
  fst (reorder_outside (List.rev info) (List.rev hyps) out)

exception Occur

let occur_mind mind term =
  let rec occur_rec c =
    match Constr.kind c with
    | Constr.Ind ((mind', _), _) ->
      if MutInd.UserOrd.equal mind mind' then raise_notrace Occur
    | _ -> Constr.iter occur_rec c
  in
  try
    occur_rec term;
    true
  with Occur -> false

(** Build the body of a Lean-style scheme. [u] instantiates the inductive, [s]
    is [None] for the SProp scheme and [Some l] for a scheme with motive [l].

    Lean schemes differ from Coq schemes:
    - the motive universe is the first bound universe for Lean but the last for
      Coq (handled by caller)
    - Lean puts induction hypotheses after all the constructor arguments, Coq
      puts them immediately after the corresponding recursive argument. *)
let lean_scheme env ~dep mind u s =
  let mib = Global.lookup_mind mind in
  let nparams = mib.mind_nparams in
  assert (Array.length mib.mind_packets = 1);
  (* if we start using non recursive params in the translation it will
     involve reordering arguments *)
  assert (nparams = mib.mind_nparams_rec);
  let mip = mib.mind_packets.(0) in

  let body =
    let sigma = Evd.from_env env in
    let sigma, s' = match s with
      | LSProp -> sigma, EConstr.ESorts.sprop
      | Level _ ->
        let sigma, u = Evd.new_univ_level_variable UnivRigid sigma in
        sigma, EConstr.ESorts.make @@ Sorts.sort_of_univ @@ Universe.make u
    in
    let sigma, body =
      Indrec.build_induction_scheme env sigma
        ((mind, 0), EConstr.EInstance.make u)
        dep s'
    in
    let body = EConstr.Unsafe.to_constr body in
    let uctx = Evd.sort_context_set sigma in
    match s with
    | LSProp ->
      assert (UnivGen.is_empty_sort_context uctx);
      body
    | Level s ->
      let (_, us), cst = uctx in
      assert (
        Level.Set.cardinal us = 1 && PConstraints.is_empty cst);
      let v = Level.Set.choose us in
      Vars.subst_univs_level_constr
        (Sorts.QVar.Map.empty, Level.Map.singleton v s)
        body
  in

  assert (
    CArray.for_all2 Int.equal mip.mind_consnrealargs mip.mind_consnrealdecls);
  let recinfo =
    Array.mapi
      (fun i (args, _) ->
        let nargs = mip.mind_consnrealargs.(i) in
        (* skip params *)
        let args = CList.firstn nargs args in
        CList.map
          (fun arg ->
            let t = RelDecl.get_type arg in
            not (occur_mind mind t))
          args)
      mip.mind_nf_lc
  in
  let hasrec =
    (* NB: if the only recursive arg is the last arg, no need for reordering *)
    Array.exists
      (function [] -> false | _ :: info -> List.exists (fun x -> x) info)
      recinfo
  in

  if not hasrec then body
  else
    (* body := fun params P (fc : forall args/recargs, P (C args)) => ...

       becomes

       fun params P (fc : forall args, forall recargs, P (C args)) =>
       body params P (fun args/recargs, fc args recargs)
    *)
    let open Constr in
    let nlc = Array.length recinfo in
    let paramsP, inside = Term.decompose_lambda_n_assum (nparams + 1) body in
    let fcs, inside = Term.decompose_lambda_n nlc inside in
    let fcs = List.rev fcs in

    let body =
      mkApp
        (body, Array.init (nparams + 1) (fun i -> mkRel (nlc + nparams + 1 - i)))
    in
    let body =
      mkApp
        ( body,
          Array.of_list
            (CList.map_i
               (fun i (_, ft) ->
                 let info = recinfo.(i) in
                 if not (List.exists (fun x -> x) info) then mkRel (nlc - i)
                 else
                   let hyps, _ = Term.decompose_prod ft in
                   let args = reorder_inside info in
                   Term.it_mkLambda_or_LetIn
                     (mkApp (mkRel (nlc - i + List.length hyps), args))
                     (List.map (fun (n, t) -> RelDecl.LocalAssum (n, t)) hyps))
               0 fcs) )
    in

    let fcs =
      CList.map_i
        (fun i (n, ft) ->
          let info = recinfo.(i) in
          let ft = reorder_outside info ft in
          RelDecl.LocalAssum (n, ft))
        0 fcs
    in
    let fcs = List.rev fcs in
    let body =
      let open CClosure in
      let open RedFlags in
      let env = Environ.push_rel_context paramsP env in
      let env = Environ.push_rel_context fcs env in
      norm_val (create_clos_infos betaiota env) (create_tab ()) (inject body)
    in
    Term.it_mkLambda_or_LetIn (Term.it_mkLambda_or_LetIn body fcs) paramsP

let with_unsafe_univs f () =
  let flags = Global.typing_flags () in
  Global.set_typing_flags { flags with check_eliminations = false };
  try
    let v = f () in
    Global.set_typing_flags flags;
    v
  with e ->
    let e = Exninfo.capture e in
    Global.set_typing_flags flags;
    Exninfo.iraise e

(* [with_scheme_defaults f] computes [f ()], the declaration of an inductive type, with Rocq's options that make it
   declare schemes beyond its eliminators turned off: Case Analysis, Boolean Equality, Decidable Equality and
   Rewriting Schemes. Each option that was on is put back on after [f], also when [f] raises. Elimination Schemes
   and Nonrecursive Elimination Schemes stay as the user set them (README, "Rocq ids", item 8). *)
let with_scheme_defaults f =
  let on key =
    match Goptions.get_option_value key with Some get -> get () = Goptions.BoolValue true | None -> false
  in
  let set b key = Goptions.set_bool_option_value key b in
  let turned_off =
    List.filter on
      [ [ "Case"; "Analysis"; "Schemes" ]; [ "Boolean"; "Equality"; "Schemes" ];
        [ "Decidable"; "Equality"; "Schemes" ]; [ "Rewriting"; "Schemes" ] ]
  in
  List.iter (set false) turned_off;
  match f () with
  | v ->
    List.iter (set true) turned_off;
    v
  | exception e ->
    let e = Exninfo.capture e in
    List.iter (set true) turned_off;
    Exninfo.iraise e

module N = LeanName
open LeanIds

(* Rocq's [Record.Internal], under a name of its own: a push's leak check reads the dotted path
   [Record.Internal.<name>] as a host name. *)
module RecordInternal = Record.Internal

let sort_of_level = function
  | LSProp -> Sorts.sprop
  | Level u -> Sorts.sort_of_univ (Universe.make u)

let univ_of_sort = function
  | Sorts.SProp -> None
  | Prop -> assert false
  | Set -> Some Universe.type0
  | Type u | QSort (_, u) -> Some u

let sort_max (s1 : Sorts.t) (s2 : Sorts.t) =
  match (s1, s2) with
  | SProp, SProp | Prop, Prop | Set, Set -> s1
  | SProp, ((Prop | Set | Type _) as s) | ((Prop | Set | Type _) as s), SProp ->
    s
  | Prop, ((Set | Type _) as s) | ((Set | Type _) as s), Prop -> s
  | Set, Type u | Type u, Set ->
    Sorts.sort_of_univ (Univ.Universe.sup Univ.Universe.type0 u)
  | Type u, Type v -> Sorts.sort_of_univ (Univ.Universe.sup u v)
  | QSort _, _ | _, QSort _ -> assert false

(** [map] goes from lean names to universes (in practice either SProp or a named
    level): the universe parameters of the entry being translated
    ([start_uconv]). A universe name that is not one of them refuses the entry:
    the export gave the entry a level its [levelParams] do not declare. *)
let rec to_universe map = function
  | U.Prop -> Sorts.sprop
  | UNamed n -> (
    match N.Map.find_opt n map with
    | Some l -> sort_of_level l
    | None ->
      let params =
        if N.Map.is_empty map then Pp.str "none"
        else Pp.prlist_with_sep Pp.pr_comma N.pp (List.map fst (N.Map.bindings map))
      in
      CErrors.user_err
        Pp.(
          str "the universe " ++ N.pp n
          ++ str " is not a universe parameter of this entry (its parameters: " ++ params
          ++ str ")"))
  | Succ u -> Sorts.super (to_universe map u)
  | Max (a, b) -> sort_max (to_universe map a) (to_universe map b)
  | IMax (a, b) ->
    let ub = to_universe map b in
    if Sorts.is_sprop ub then ub else sort_max (to_universe map a) ub

let rec do_n f x n = if n = 0 then x else do_n f (f x) (n - 1)

(** in lean, imax(Prop+1,l)+1 <= max(Prop+1,l+1) because:
    - either l=Prop, so Prop+1 <= Prop+1
    - or Prop+1 <= l so l+1 <= l+1

    to simulate this, each named level becomes > Set and we compute maxes
    accordingly *)

let simplify_universe u =
  match Universe.repr u with
  | (l, n) :: (l', n') :: rest when Level.is_set l ->
    if n <= n' + 1 || List.exists (fun (_, n') -> n <= n' + 1) rest then
      List.fold_left
        (fun u (l, n) ->
          Universe.sup u (do_n Universe.super (Universe.make l) n))
        (do_n Universe.super (Universe.make l') n')
        rest
    else u
  | _ -> u

let simplify_sort = function
  | Sorts.Type u -> Sorts.sort_of_univ (simplify_universe u)
  | s -> s

(* Return the biggest [n] such that [Set+n <= u]. Assumes a simplified
   [u] as above. *)
let max_increment u =
  match Universe.repr u with
  | (l, n) :: rest when Level.is_set l -> n
  | l -> List.fold_left (fun m (_, n) -> max m (n + 1)) 0 l

let to_universe map u =
  let u = to_universe map u in
  simplify_sort u

(** Map from [n] to the global level standing for [Set+n] (not including n=0).
*)
let sets : Level.t Int.Map.t ref =
  Summary.ref ~name:"lean-set-surrogates" Int.Map.empty

type uconv = {
  map : extended_level N.Map.t;  (** Map from lean names to Coq universes *)
  levels : Level.t Universe.Map.t;
      (** Map from algebraic universes to levels (only levels representing an
          algebraic) *)
  graph : UGraph.t;
}

let lean_id = Id.of_string "Lean"

let { Goptions.get = lean_fancy_univs } =
  Goptions.declare_bool_option_and_ref
    ~key:[ "Lean"; "Fancy"; "Universes" ]
    ~value:true ()

let level_of_universe_core u =
  let u =
    List.map
      (fun (l, n) ->
        let open Level in
        if is_set l then "Set+" ^ string_of_int n
        else
          match name l with
          | None -> assert false
          | Some name ->
            let d, s, i = UGlobal.repr name in
            let d = DirPath.repr d in
            (match (d, i) with
            | [ name; l ], 0 when Id.equal l lean_id ->
              Id.to_string name ^ if n = 0 then "" else "+" ^ string_of_int n
            | _ -> to_string l))
      u
  in
  let s = (match u with [ _ ] -> "" | _ -> "max__") ^ String.concat "_" u in
  Level.(
    make (UGlobal.make (DirPath.make [ Id.of_string_soft s; lean_id ]) "" 0))

let level_of_universe u =
  let u = Universe.repr u in
  level_of_universe_core u

let level_of_universe u =
  if lean_fancy_univs () then level_of_universe u else UnivGen.fresh_level ()

let update_graph (l, u) (l', u') graph =
  if UGraph.check_leq graph (Universe.super u) u' then
    UGraph.enforce_constraint (l, Lt, l') graph
  else if UGraph.check_leq graph (Universe.super u') u then
    UGraph.enforce_constraint (l', Lt, l) graph
  else if UGraph.check_leq graph u u' then
    UGraph.enforce_constraint (l, Le, l') graph
  else if UGraph.check_leq graph u' u then
    UGraph.enforce_constraint (l', Le, l) graph
  else graph

let is_sets u =
  match Universe.repr u with
  | [ (u, n) ] -> if Level.is_set u then Some n else None
  | _ -> None

(** Find or add a global level for Set+n *)
let rec level_of_sets uconv n =
  if n = 0 then (uconv, Level.set)
  else
    try (uconv, Int.Map.find n !sets)
    with Not_found ->
      let uconv, p = level_of_sets uconv (n - 1) in
      let l =
        if lean_fancy_univs () then level_of_universe_core [ (Level.set, n) ]
        else UnivGen.fresh_level ()
      in
      Global.push_context_set
        (Level.Set.singleton l, UnivConstraints.singleton (p, Lt, l));
      sets := Int.Map.add n l !sets;
      let graph = add_universe l ~lbound:p uconv.graph in
      ({ uconv with graph }, l)

let to_univ_level u uconv =
  match Universe.level u with
  | Some l -> (uconv, l)
  | None ->
    (match is_sets u with
    | Some n -> level_of_sets uconv n
    | None ->
      (match Universe.Map.find_opt u uconv.levels with
      | Some l -> (uconv, l)
      | None ->
        let uconv, mset = level_of_sets uconv (max_increment u) in
        let l = level_of_universe u in
        let graph = add_universe l ~lbound:mset uconv.graph in
        let graph =
          Universe.Map.fold
            (fun u' l' graph -> update_graph (l, u) (l', u') graph)
            uconv.levels graph
        in
        let graph =
          N.Map.fold
            (fun _ l' graph ->
              match l' with
              | LSProp -> graph
              | Level l' -> update_graph (l, u) (l', Universe.make l') graph)
            uconv.map graph
        in
        let uconv =
          { uconv with levels = Universe.Map.add u l uconv.levels; graph }
        in
        (uconv, l)))

(** Definitional height, used for unfolding heuristics.

    The definitional height is the longest sequence of constant unfoldings until
    we get a term without definitions (recursors don't count). *)

let height_cache = Summary.ref ~name:"lean-heights" N.Map.empty

let rec height = function
  | Const (c, _) ->
    (try N.Map.find c !height_cache + 1
     with Not_found ->
       (* non constant, recursor, or just skipped *)
       0)
  | Bound _ | Sort _ -> 0
  | Lam (_, _, a, b) | Pi (_, _, a, b) | App (a, b) -> max (height a) (height b)
  | Let { name = _; ty; v; rest } -> max (height ty) (max (height v) (height rest))
  | Proj (_, _, c) -> height c
  | Nat _ | String _ -> 0

let height n body =
  match N.Map.find_opt n !height_cache with
  | Some h -> h
  | None ->
    let h = height body in
    height_cache := N.Map.add n h !height_cache;
    h

type instantiation = {
  ref : GlobRef.t;
  algs : Universe.t list;
      (** For each extra universe, produce the algebraic it corresponds to (the
          initial universes are replaced by the appropriate Var) *)
}

(*
Lean classifies inductives in the following way:
- inductive landing in always >Prop (even when instantiated to all Prop) -> never squashed
- inductive which has Prop instantiation:
  + no constructor -> never squashed
  + multi constructor -> always squashed
  + 1 constructor
    * no non param arguments
      -> not squashed, special reduction
      typically [eq]
    * all arguments appear in the output type
      -> not squashed, basic reduction
      no real world examples? eg [Inductive foo : nat -> Prop := bar : forall x, foo x.]
      2019 "type theory of lean" implies that there should be special reduction
      but testing says otherwise
    * some arguments don't appear in the output type, but are Prop
      -> not squashed, basic reduction
      typically [Acc], [and]
    * some non-Prop arguments (for some instantiation) don't appear in the output type
      -> squashed
      typically [exists]
    (Lean exempts no argument whose type mentions the type itself: [Acc]'s is in Prop, and [K T] for a
    [K : Prop -> Type] is not, so a type with such a field is squashed.)

Additionally, the recursor is always dependent (since Lean 4)
(this implem detail isn't in the TTofLean paper)
Special reduction also seems restricted to always-Prop types.

NB: in practice (all stdlib and mathlib) the target universe is available without reduction
(ie syntactic arity) even though the system doesn't require it.
so we can just look at it directly (we don't want to implement a reduction system)
Update: now we have correct Coq envs so we could reduce the Coq term?

Difference with Coq:
- a non-Prop instantiation of possibly Prop types will never be squashed
- non squashed possibly-Prop types at a Prop instantiation are squashed
  (unless empty or uip branch)
- we need uip for the special reduction.
  TTofLean sounds like we need an encoding with primitive records
  but testing indicates otherwise (all args in output type case).
- we will always need unsafe flags for [Acc], and possibly for [and].

Instantiating the type with all-Prop may side-effect instantiate
some other globals with Prop that won't actually be used
(assuming the inductive is not used with all-Prop)
This probably doesn't matter much, also if we start using upfront
instantiations it won't matter at all.

Primitive records:
Lean autodetects all record-capable types as having primitive
projections, and also autogenerates the eliminators.
Squashed Props with 1 ctor have primitive projections up to the first non-Prop field.
*)

type squashy = {
  maybe_prop : bool;  (** used for optim, not fundamental *)
  always_prop : bool;
      (** controls special reduction, but we just let Coq do its thing for that
      *)
  lean_squashes : bool;
      (** Self descriptive. We handle necessity of unsafe flags
          per-instantiation. *)
  from_export : bool;
      (** The export holds a recursor of the type, and its first motive agrees with [lean_squashes]
          ([export_squashes]); false when the rule alone decided. *)
}

let noprop = { maybe_prop = false; always_prop = false; lean_squashes = false; from_export = false }

let pp_squashy { maybe_prop; always_prop; lean_squashes; _ } =
  let open Pp in
  (if maybe_prop then
     if always_prop then str "is always Prop" else str "may be Prop"
   else str "is never Prop")
  ++ spc ()
  ++
  if lean_squashes then str "and is squashed by Lean"
  else str "and is not squashed by Lean"

(** How the import declared the type of a record of [record_squash]: with Rocq's elimination check on, with it off
    (Lean does not squash the type and Rocq would), or not declared by the import: the type is a constant that
    [src/Lean.v] or the user predeclared, or a definition ([ULift]). *)
type elim_check = Check_on | Check_off | Check_predeclared

(** The record of a squash decision (README, "Subsingletons"): one line for each instance [i] of an inductive type
    [n] that the import declares or binds, of the Rocq id [id] of the type at that instance. *)
let record_squash n i id (s : squashy) check =
  Feedback.msg_info
    Pp.(
      str "squash" ++ str "\t" ++ str (N.to_json n) ++ str "\t" ++ int i ++ str "\t" ++ Id.print id ++ str "\t"
      ++ str (if s.lean_squashes then "squashed" else "any-sort")
      ++ str "\t" ++ str (if s.from_export then "export-recursor" else "rule") ++ str "\t"
      ++ str (match check with Check_on -> "on" | Check_off -> "off" | Check_predeclared -> "predeclared"))

let coq_squashes graph (entry : Entries.mutual_inductive_entry) =
  let env = Global.env () in
  let env = Environ.set_universes graph env in
  let ind =
    match entry.mind_entry_inds with [ ind ] -> ind | _ -> assert false
  in
  let params = entry.mind_entry_params in
  let ty = ind.mind_entry_arity in
  let env_params = Environ.push_rel_context params env in
  let _, s = Reduction.dest_arity env_params ty in
  (* TODO merge with uip branch *)
  if not (Sorts.is_sprop s) then false
  else
    match ind.mind_entry_lc with
    | [] -> false
    | _ :: _ :: _ -> true
    | [ c ] -> (match Constr.kind c with Rel _ | App _ -> false | _ -> true)

let with_env_evm rels uconv f x =
  (* In non upfront mode,
     because we interleave defining new constants as we encounter them,
     pushing rels and handling local universes,
     we pass just the rel_context_val and merge it with the global env and the uconv here *)
  let env = Global.env () in
  let env = Environ.set_rel_context_val rels env in
  let env = Environ.set_universes uconv.graph env in
  let evd = Evd.from_env env in
  f env evd x

let to_annot rels n t uconv =
  let r =
    with_env_evm rels uconv
      (fun env evd r ->
        let r = Retyping.relevance_of_type env evd r in
        EConstr.Unsafe.to_relevance r)
      (EConstr.of_constr t)
  in
  Context.make_annot (N.to_name n) r

(* bit n of [int_of_univs univs] is 1 iff [List.nth univs n] is SProp *)
let int_of_univs =
  let rec aux i acc = function
    | [] -> (i, acc)
    | u :: rest ->
      (match univ_of_sort u with
      | None -> aux ((i * 2) + 1) acc rest
      | Some u -> aux (i * 2) (u :: acc) rest)
  in
  fun l -> aux 0 [] (List.rev l)

let univ_of_name u =
  if lean_fancy_univs () then
    let u = DirPath.make [ N.to_id u; lean_id ] in
    Level.(make (UGlobal.make u "" 0))
  else UnivGen.fresh_level ()

let start_uconv univs i =
  let uconv =
    {
      graph = Global.universes ();
      map = N.Map.empty;
      levels = Universe.Map.empty;
    }
  in
  let uconv, set1 = level_of_sets uconv 1 in
  let rec aux uconv i = function
    | [] ->
      assert (i = 0);
      uconv
    | u :: univs ->
      let map, graph =
        if i mod 2 = 0 then
          let v = univ_of_name u in
          ( N.Map.add u (Level v) uconv.map,
            add_universe v ~lbound:set1 uconv.graph )
        else (N.Map.add u LSProp uconv.map, uconv.graph)
      in
      aux { uconv with map; graph } (i / 2) univs
  in
  aux uconv i univs

let rec make_unames univs ounivs =
  match (univs, ounivs) with
  | _, [] ->
    List.map (fun u -> Name (Id.of_string_soft (Level.to_string u))) univs
  | _u :: univs, o :: ounivs -> N.to_name o :: make_unames univs ounivs
  | [], _ :: _ -> assert false

let univ_entry_gen { map; levels; graph } ounivs =
  let ounivs =
    CList.map_filter
      (fun u ->
        let v = N.Map.get u map in
        match v with LSProp -> None | Level v -> Some (u, v))
      ounivs
  in
  let ounivs, univs = List.split ounivs in
  let univs, algs =
    if Universe.Map.is_empty levels then (univs, [])
    else
      let univs = List.rev univs in
      (* add the new levels to univs, add constraints between maxes
         (eg max(a,b) <= max(a,b,c)) *)
      let univs, algs =
        Universe.Map.fold
          (fun alg l (univs, algs) -> (l :: univs, alg :: algs))
          levels (univs, [])
      in
      let univs = List.rev univs in
      (univs, algs)
  in
  let uset =
    List.fold_left (fun kept l -> Level.Set.add l kept) Level.Set.empty univs
  in
  let kept = Level.Set.add Level.set uset in
  let kept = Int.Map.fold (fun _ -> Level.Set.add) !sets kept in
  let csts = UGraph.constraints_for ~kept graph in
  let csts =
    UnivConstraints.filter
      (fun (a, _, b) -> Level.Set.mem a uset || Level.Set.mem b uset)
      csts
  in
  let unames = { quals = [||]; univs = Array.of_list (make_unames univs ounivs)} in
  let univs = Instance.of_array ([||], Array.of_list univs) in
  let uctx = UContext.make unames (univs, PConstraints.of_univs csts) in
  let subst = snd (make_instance_subst univs) in
  let algs = List.rev_map (subst_univs_level_universe subst) algs in
  (uctx, algs)

let univ_entry a b =
  let uctx, algs = univ_entry_gen a b in
  ((UState.Polymorphic_entry uctx, UnivNames.empty_binders), algs)

(* TODO restrict univs (eg [has_add : Sort (u+1) -> Sort(u+1)] can
   drop the [u] and keep only the replacement for [u+1]??

   Preserve algebraics in codomain position? *)

(* The registration key of the Lean name [n] at instance [i] (README, "Rocq ids", item 7), and the name the
   "is predeclared" messages print: the key after "lean.". *)
let predeclared_key n i = (N.registration_key n i, Id.of_string (N.registration_name n i))

(* The suffixes of a registration after the key of a name and instance: [legacy_suffix] for a pre-4.17 record of a
   predeclared type ([UInt32] and [Char] on the legacy path: [get_predeclared_uint32], [get_predeclared_char] and the
   rows of [predeclared_inds]); [cumul_suffix] for an inductive type predeclared as a cumulative definition and its
   parts ([get_predeclared_ind_as_def], [cumul_part_ref], [bindings]). *)
let legacy_suffix = ".legacy"
let cumul_suffix = ".cumul"

(* The predeclared lookups below read the registrations with
   [Rocqlib.lib_ref_opt]: a name that is not registered is not predeclared, and
   no handler can mistake another failure of the lookup (a [Control.Timeout] of
   the Lean Entry Timeout) for a missing registration. *)
let get_predeclared_ind_suffixed indn suffix n i =
  if N.equal n (N.append_list N.anon indn) then
    let key, ind_name = predeclared_key n i in
    let reg = key ^ suffix in
    match Rocqlib.lib_ref_opt reg with
    | None -> None
    | Some (IndRef (ind, 0)) -> Some (ind_name, ind)
    | Some _ ->
      CErrors.user_err
        Pp.(
          str "Bad registration for "
          ++ str reg
          ++ str " expected an inductive.")
  else None

let get_predeclared_ind indn n i = get_predeclared_ind_suffixed indn "" n i

let ctor_first_field_head (ctors : (N.t * LeanExpr.expr) list) : N.t option =
  let open LeanExpr in
  match ctors with
  | [ (_, ty) ] ->
    let rec head = function
      | App (a, _) -> head a
      | Const (n, _) -> Some n
      | _ -> None
    in
    (match ty with Pi (_, _, field_ty, _) -> head field_ty | _ -> None)
  | _ -> None

(** Like [get_predeclared_ind] but looks for an inductive predeclared as a
    definition (using [cumul_suffix] on the registration). Returns the
    ConstRef of the predeclared definition. *)
let get_predeclared_ind_as_def indn n i =
  if N.equal n (N.append_list N.anon indn) then
    let key, ind_name = predeclared_key n i in
    let reg = key ^ cumul_suffix in
    match Rocqlib.lib_ref_opt reg with
    | None -> None
    | Some (ConstRef c) -> Some (ind_name, c)
    | Some _ ->
      CErrors.user_err
        Pp.(
          str "Bad registration for "
          ++ str reg
          ++ str " expected a constant.")
  else None

let get_predeclared_def defn n i =
  if N.equal n (N.append_list N.anon defn) then
    let reg, def_name = predeclared_key n i in
    match Rocqlib.lib_ref_opt reg with
    | None -> None
    | Some (ConstRef c) -> Some (def_name, c)
    | Some _ ->
      CErrors.user_err
        Pp.(
          str "Bad registration for " ++ str reg ++ str " expected a constant.")
  else None

type predeclared_ind_kind = Eq | Nat | Nat_le | Or | And | Fin | UInt32 | BitVec | Char
type predeclared_def_kind = UInt32_size | Nat_isValidChar | Nat_pow
type predeclared_ind_as_def_kind = ULift_cumul

(* The path of the export being imported, with its Lean version on the new
   path. [do_input] sets it from the parser before it declares each entry:
   what [LeanParseNdjson.path] read from the NDJSON metadata; the legacy path
   for the old text format. An instance that [ensure_exists] declares later is
   declared on the path saved with its entry (see [on_path]). *)
let current_path = ref LeanParseNdjson.Legacy

let on_new_path () =
  match !current_path with LeanParseNdjson.New _ -> true | LeanParseNdjson.Legacy -> false

(* [on_path path f] computes [f ()] with [path] as the current path, then puts
   back the path it replaced, whether [f] returns or raises. *)
let on_path path f =
  let outer = !current_path in
  current_path := path;
  match f () with
  | v ->
    current_path := outer;
    v
  | exception e ->
    current_path := outer;
    Exninfo.iraise (Exninfo.capture e)

(* The paths a row of the predeclared tables below applies on: both, or only
   the legacy path (the new path imports that entry from the export, as Lean
   defines it). *)
type predeclared_paths = Both_paths | Legacy_path_only

let on_current_path = function
  | Both_paths -> true
  | Legacy_path_only -> not (on_new_path ())

(* Fin-headed ctor -> pre-4.17 [legacy_suffix] record; otherwise default. *)
let get_predeclared_uint32 ~ctors indh n i =
  let try_suffixed suffix = get_predeclared_ind_suffixed indh suffix n i in
  match ctor_first_field_head ctors with
  | Some head when N.equal head (N.append_list N.anon [ "Fin" ]) ->
    (match try_suffixed legacy_suffix with
     | Some _ as r -> r
     | None -> try_suffixed "")
  | _ -> try_suffixed ""

let get_predeclared_char ~uint32_is_legacy indh n i =
  let try_suffixed suffix = get_predeclared_ind_suffixed indh suffix n i in
  if uint32_is_legacy then
    match try_suffixed legacy_suffix with
    | Some _ as r -> r
    | None -> try_suffixed ""
  else try_suffixed ""

(* The rows of the predeclared inductive types: the kind, the Lean name, the paths the row applies on and, for each
   registration the row's lookup may read (the key of the name and instance, with a suffix: [""], and [legacy_suffix]
   too for [UInt32] and [Char], see [get_predeclared_uint32] and [get_predeclared_char]), the last components of the
   Lean names of the constructors of the type it holds, in order. The import binds an export's constructors in order,
   whatever their names; these names, Lean's, are for [bindings] (README, "Rocq ids", item 10). ci/build-9.2-cut.sh
   (predeclared_members) reads the Lean name of each row of this table, of [predeclared_inds_as_def] and of
   [predeclared_defs]: each table a list opening on a line that holds only "[", one row per line. *)
let predeclared_inds =
  [
    (Eq, [ "Eq" ], Both_paths, [ ("", [ "refl" ]) ]);
    (Nat, [ "Nat" ], Both_paths, [ ("", [ "zero"; "succ" ]) ]);
    (Nat_le, [ "Nat"; "le" ], Both_paths, [ ("", [ "refl"; "step" ]) ]);
    (Or, [ "Or" ], Both_paths, [ ("", [ "inl"; "inr" ]) ]);
    (And, [ "And" ], Both_paths, [ ("", [ "intro" ]) ]);
    (Fin, [ "Fin" ], Both_paths, [ ("", [ "mk" ]) ]);
    (UInt32, [ "UInt32" ], Legacy_path_only, [ ("", [ "ofBitVec" ]); (legacy_suffix, [ "mk" ]) ]);
    (BitVec, [ "BitVec" ], Legacy_path_only, [ ("", [ "ofFin" ]) ]);
    (Char, [ "Char" ], Legacy_path_only, [ ("", [ "mk" ]); (legacy_suffix, [ "mk" ]) ]);
  ]

(* The rows of [predeclared_inds] that apply on the current path to the Lean name [n], each with the lookup of the
   predeclared inductive type for that name at instance [i], which reads a registration only when it is called (see
   [get_predeclared_ind_some]). *)
let get_predeclared_ind_any ?(ctors = []) ?(uint32_is_legacy = false) n i =
  List.filter_map
    (fun (indk, indh, paths, _) ->
      if on_current_path paths && N.equal n (N.append_list N.anon indh) then
        let lookup () =
          match indk with
          | UInt32 -> get_predeclared_uint32 ~ctors indh n i
          | Char -> get_predeclared_char ~uint32_is_legacy indh n i
          | Eq | Nat | Nat_le | Or | And | Fin | BitVec -> get_predeclared_ind indh n i
        in
        Some (indk, indh, lookup)
      else None)
    predeclared_inds

let get_predeclared_ind_some ~ctors ~uint32_is_legacy n i =
  match
    List.filter_map
      (fun (indk, indh, lookup) -> lookup () |> Option.map (fun x -> (indk, indh, x)))
      (get_predeclared_ind_any ~ctors ~uint32_is_legacy n i)
  with
  | [] -> None
  | [ x ] -> Some x
  | _ :: _ :: _ ->
    CErrors.user_err
      Pp.(str "Multiple predeclared inductive types for " ++ N.pp n)

(* The inductive types predeclared as definitions, with a cumulative registration ([get_predeclared_ind_as_def]): the
   kind and the Lean name. *)
let predeclared_inds_as_def =
  [
    (ULift_cumul, [ "ULift" ]);
  ]

let get_predeclared_ind_as_def_any n i =
  List.filter_map
    (fun (k, h) ->
      get_predeclared_ind_as_def h n i |> Option.map (fun x -> (k, h, x)))
    predeclared_inds_as_def

let get_predeclared_ind_as_def_some n i =
  match get_predeclared_ind_as_def_any n i with
  | [] -> None
  | [ x ] -> Some x
  | _ :: _ :: _ ->
    CErrors.user_err
      Pp.(str "Multiple predeclared ind-as-def constants for " ++ N.pp n)

(* What a name the import binds to a constant of LeanImport is in Lean (README, "Rocq ids", item 10): [Bound_ctor k],
   the constructor at position [k] of its type. *)
type bound_kind = Bound_type | Bound_ctor of int | Bound_rec | Bound_def | Bound_quot

(* The parts of an inductive type predeclared as a definition that the import binds with it at instance i
   ([declare_ind]), each with what [bindings] lists it as ([None]: not listed), the last component of its Lean name,
   its instance, the suffix of its registration after [cumul_suffix] ([cumul_part_ref]), and the index of the first
   of the two universes Lean gives it (1 for the scheme with a Type motive, whose motive's universe comes first): the
   constructor [up] (the import binds the export's constructor, whatever its name), [down], and the schemes of [rec]
   at j = 2i (a Type motive) and 2i + 1 (an SProp motive). [bindings] does not list [down]: an export that uses
   [ULift.down] defines it, and declares it under its own id after the binding (README, "Rocq ids", item 10). *)
let cumul_parts i =
  [
    (Some (Bound_ctor 0), "up", i, "", 0);
    (None, "down", i, "", 0);
    (Some Bound_rec, "rec", 2 * i, "", 1);
    (Some Bound_rec, "rec", (2 * i) + 1, ".ind", 0);
  ]

(* The constant registered for the part [last] of [cumul_parts] of the predeclared [n] at instance [i], with its
   [suffix] ([Rocqlib.lib_ref]: a missing registration fails), the one lookup of [declare_ind] and [bindings]. *)
let cumul_part_ref n i last suffix =
  Rocqlib.lib_ref (N.registration_key (N.append n last) i ^ cumul_suffix ^ suffix)

(* The rows of the predeclared definitions: the kind, the Lean name and the paths the row applies on. *)
let predeclared_defs =
  [
    (UInt32_size, [ "UInt32"; "size" ], Legacy_path_only);
    (Nat_isValidChar, [ "Nat"; "isValidChar" ], Legacy_path_only);
    (Nat_pow, [ "Nat"; "pow" ], Legacy_path_only);
  ]

let get_predeclared_def_any n i =
  List.filter_map
    (fun (defk, defh, paths) ->
      if not (on_current_path paths) then None
      else get_predeclared_def defh n i |> Option.map (fun x -> (defk, defh, x)))
    predeclared_defs

let get_predeclared_def_some n i =
  match get_predeclared_def_any n i with
  | [] -> None
  | [ x ] -> Some x
  | _ :: _ :: _ ->
    CErrors.user_err Pp.(str "Multiple predeclared constants for " ++ N.pp n)

(* let get_predeclared_eq n i = get_predeclared_ind "eq" n i *)
let mk_char_prim = "Char.mk.reflective_prim"
let mk_char_prim_legacy = "Char.legacy.mk.reflective_prim"

let lookup_char_prim_ref () =
  match Rocqlib.lib_ref_opt ("lean." ^ mk_char_prim) with
  | Some c -> c
  | None -> Rocqlib.lib_ref ("lean." ^ mk_char_prim_legacy)

(*
Register Nat_isValidChar as lean.Nat_isValidChar.
Register reflective_Char_mk_prim as lean.Char.mk.reflective_prim. *)
let nat_double = "Nat_double"

(** For each name, the instantiation with all non-sprop univs should always be
    declared, but the instantiations with SProp may be lazily declared. We
    expect small instance lengths (experimentally at most 4 in the stdlib) so we
    represent instantiations as bit fields, bit n is 1 iff universe n is
    instantiated by SProp. *)
let declared : instantiation Int.Map.t N.Map.t ref =
  Summary.ref ~name:"lean-declared-instances" N.Map.empty

(* The library that wrote a value of the importer's state (see [merge]). *)
type origin = DirPath.t

(* An entry of an export, the path (with the Lean version) of that export, the library that imported it, the keys of
   its fields decided when it was saved ([decide_keys_now]; [None] but for a type with one constructor and no index),
   and [refused_at_save]: whether the key conflict refused the entry where it was saved ([key_conflict_refusal] at
   instance 0, with the saving module's records then), as it refuses its declaration there without lazy mode; lazy
   mode saves the entry undeclared, marked, and a use of it at instance 0 is refused exactly when it is marked
   ([exempt]), a later export line of its name too in an import without lazy mode ([add_entry]'s duplicate guard).
   [add_entry] saves it, and [ensure_exists] declares its instances on that path, also when an entry of a later export
   asks for one. The mark is a field of the entry's binding in [entries], written once by [add_entry] with the rest of
   the entry: a load replaces a binding whole ([merge]), and a leaf holds each binding it holds whole ([leaf_maps]
   writes a changed binding with its value), so no load and no leaf separates an entry from its mark. *)
type saved_entry = {
  entry : entry;
  path : LeanParseNdjson.path;
  lib : origin;
  decided : key array option;
  refused_at_save : bool;
}

let entries : saved_entry N.Map.t ref = Summary.ref ~name:"lean-entries" N.Map.empty

let squash_info : squashy N.Map.t ref =
  Summary.ref ~name:"lean-squash-info" N.Map.empty

let add_declared n i inst =
  declared :=
    N.Map.update n
      (function
        | None -> Some (Int.Map.singleton i inst)
        | Some m -> Some (Int.Map.add i inst m))
      !declared

(* The instantiation [declared] holds for the Lean name [n] at instance [i]. *)
let declared_at n i = Option.bind (N.Map.find_opt n !declared) (Int.Map.find_opt i)

(* S -> the library that fixed the keys of S's fields, and the key of each field, in order ([keys_of]). Saved with
   the library and merged on load ([merge]). *)
let field_keys : (origin * key array) N.Map.t ref = Summary.ref ~name:"lean-field-keys" N.Map.empty

(* S.f -> (S, m), for each field keyed by name: what [field_keys] gives, by the projection's Lean name. Not saved:
   [set_keys] rebuilds it whenever it writes [field_keys], also on load. *)
let proj_keys : (N.t * int) N.Map.t ref = Summary.ref ~name:"lean-proj-keys" N.Map.empty

(* The one writer of [field_keys] and [proj_keys]: S's names in [proj_keys] are replaced by those of [keys]
   ([proj_keys] is the one map that loses a key, being rebuilt from [field_keys]). *)
let set_keys s dp keys =
  let drop pk = function ByName sf -> N.Map.remove sf pk | ByIndex -> pk in
  let pk =
    match N.Map.find_opt s !field_keys with Some (_, old) -> Array.fold_left drop !proj_keys old | None -> !proj_keys
  in
  let _, pk =
    Array.fold_left
      (fun (m, pk) -> function ByName sf -> (m + 1, N.Map.add sf (s, m) pk) | ByIndex -> (m + 1, pk))
      (0, pk) keys
  in
  proj_keys := pk;
  field_keys := N.Map.add s (dp, keys) !field_keys

(* The keys of S the state holds, with the library of each: those fixed at S's first declaration ([field_keys]),
   else those S's saved entry decided, which that declaration fixes (README, "Rocq ids", item 9). *)
let held_keys s =
  match N.Map.find_opt s !field_keys with
  | Some _ as keys -> keys
  | None -> (
    match N.Map.find_opt s !entries with Some { lib; decided = Some keys; _ } -> Some (lib, keys) | _ -> None)

(* For the Lean name S.f, when the keys S holds key its field m by name: S's entry, m, and those keys. A field is
   keyed by name only when its name is one string component, so S.f's last component is it. *)
let by_name_field sf =
  match N.split_last sf with
  | Some (s, N.Str _) -> (
    match (N.Map.find_opt s !entries, held_keys s) with
    | Some { entry = Ind ind; _ }, Some ((_, keys) as held) ->
      Option.map
        (fun m -> (ind, m, held))
        (CArray.findi (fun _ -> function ByName x -> N.equal x sf | ByIndex -> false) keys)
    | _ -> None)
  | Some (_, N.Num _) | None -> None

(* What a key conflict of S is: two libraries fixed the keys of S differently ([field_keys]), or saved entries of S
   whose keys differ ([saved_entry.decided]), or the first holds the entry [sf], not in projection form, for S's
   [field], which the second's keys key by name, S being a record at instance 0 ([nonproj_conflict]), or the importer
   not deciding whether S is one, the type of S's field [unread] being one it cannot read. *)
type key_conflict_kind =
  | Fixed_keys
  | Decided_keys
  | Nonproj_entry of { sf : N.t; field : int }
  | Undecided_record of { sf : N.t; field : int; unread : int }

(* S -> the library whose keys or entry were replaced, the library whose keys hold, the names S.f either keys by
   name or holds as an entry, and the kind of the first conflict a merge met for S (see [merge]). An import then
   refuses S at a new instance ([keys_of]) and an entry of these names ([key_conflict_check]), but not instance 0 of
   an exempt name, whose saved entry is not marked ([exempt]): without lazy mode the library of that entry
   declared it when it saved it, so the import declares it from the entry, as then (README, "Rocq ids", item 9); in
   lazy mode in the importing module, which refuses it when it holds its id already ([refuse_taken]: S.f's id held by
   the projection of S declared there, or the projection's id of S held by S.f declared there), where without lazy
   mode the entry's own module declared it. *)
type key_conflict = {
  replaced : origin;
  holding : origin;
  names : N.Set.t;
  kind : key_conflict_kind;
}

let key_conflicts : key_conflict N.Map.t ref = Summary.ref ~name:"lean-key-conflicts" N.Map.empty

(* The conflict record of S that names the Lean name [n] (an S.f of its names), with S. *)
let conflict_naming n =
  match N.split_last n with
  | Some (s, N.Str _) -> (
    match N.Map.find_opt s !key_conflicts with Some c when N.Set.mem n c.names -> Some (s, c) | Some _ | None -> None)
  | Some (_, N.Num _) | None -> None

(* Whether [i] is 0 and [n] has a saved entry, in this module or in a loaded library, that is not marked
   ([saved_entry.refused_at_save]), whichever library saved it and whichever load brought it. *)
let unmarked_at_0 n i =
  i = 0 && match N.Map.find_opt n !entries with Some e -> not e.refused_at_save | None -> false

(* Whether instance [i] of the Lean name [n] is exempt (see [key_conflict]): instance 0 of S or of a name S.f of a
   conflict record of S, when its saved entry is not marked ([unmarked_at_0]). *)
let exempt n i = unmarked_at_0 n i && (N.Map.mem n !key_conflicts || Option.has_some (conflict_naming n))

(* n -> i -> (the replaced constant, the holding one): a load replaced the constant of (n, i) by a different one
   from a library that never loaded the replaced one's (see [merge]); [Lean Print Ids] lists it. *)
let instance_conflicts : (GlobRef.t * GlobRef.t) Int.Map.t N.Map.t ref =
  Summary.ref ~name:"lean-instance-conflicts" N.Map.empty

(* The refusal of a key conflict of S of kind [kind], between the libraries [replaced] and [holding], whose keys
   hold; also the refusal of check (B) at save ([check_saved_field]) and the head of the merge's warning for an entry
   conflict ([key_conflict_recorder]). *)
let keys_conflict_msg s ~replaced ~holding kind =
  let differently how =
    Pp.(
      str "the field keys of " ++ N.pp s ++ str " were " ++ str how ++ str " differently in " ++ DirPath.print replaced
      ++ str " and in " ++ DirPath.print holding ++ str " (whose keys hold)")
  in
  let entry sf m =
    Pp.(
      str "the entry " ++ N.pp sf ++ str " of " ++ DirPath.print replaced
      ++ str " is not in projection form, and the keys of " ++ N.pp s ++ str " from " ++ DirPath.print holding
      ++ str " key its field " ++ int m ++ str " by name")
  in
  match kind with
  | Fixed_keys -> differently "fixed"
  | Decided_keys -> differently "decided"
  | Nonproj_entry { sf; field } -> entry sf field
  | Undecided_record { sf; field; unread } ->
    Pp.(
      entry sf field ++ str "; " ++ N.pp s
      ++ str ", a proposition, is a record at instance 0 only if every field is a proof"
      ++ str ", and the importer cannot infer whether the type of its field " ++ int unread ++ str " is a proposition")

(* Check (k)'s test: the conflict record of S that refuses an entry named S.f ([n]), for a field of S whose keys are
   in conflict ([conflict_naming]), at instance [i], unless its saved entry is unmarked at instance 0
   ([unmarked_at_0]), which makes such a name [exempt]; with S. *)
let key_conflict_refusal n i = if unmarked_at_0 n i then None else conflict_naming n

(* Check (k) of [name_for] (also the first step of [declare_def], and of [add_entry]'s duplicate guard outside lazy
   mode): [key_conflict_refusal]'s refusal; [add_entry] marks an entry that this test refuses where it is saved
   ([saved_entry.refused_at_save]). *)
let key_conflict_check n i =
  Option.iter
    (fun (s, c) -> CErrors.user_err (keys_conflict_msg s ~replaced:c.replaced ~holding:c.holding c.kind))
    (key_conflict_refusal n i)

(* The Lean type of the constant [n] and its universe parameters, from its saved entry; [None] for a quotient or a
   name with no entry (a constructor, a recursor). *)
let lean_type_of n =
  match N.Map.find_opt n !entries with
  | Some { entry = (Def { ty; univs; _ } | Ax { ty; univs; _ }); _ } -> Some (ty, univs)
  | Some { entry = Ind ind; _ } ->
    Some (List.fold_right (fun (bk, x, t) b -> Pi (bk, x, t, b)) ind.params ind.ty, ind.univs)
  | Some { entry = Quot _; _ } | None -> None

(* The predeclared inductive type the import binds the inductive type [ind] to at instance [i]
   ([get_predeclared_ind_some]), read with [ind]'s constructors, by which the [UInt32] row picks its registration
   ([get_predeclared_uint32]), and with whether UInt32 is bound at instance 0 to its [legacy_suffix] registration, by
   which the [Char] row picks its own ([get_predeclared_char]): [declare_ind]'s lookup, and [predeclared_at_0]'s on
   S's saved entry. When [UInt32] has not yet been declared (lazy instantiation), its saved inductive entry in
   [!entries] is read on its saved path the same way. *)
let predeclared_ind_of (ind : ind) i =
  let uint32_is_legacy =
    N.equal ind.name (N.append_list N.anon [ "Char" ])
    &&
    let uname = N.append_list N.anon [ "UInt32" ] in
    match Rocqlib.lib_ref_opt (N.registration_key uname 0 ^ legacy_suffix) with
    | None -> false
    | Some legacy_ref -> (
      match declared_at uname 0 with
      | Some { ref = uint32_ref; _ } -> Names.GlobRef.CanOrd.equal uint32_ref legacy_ref
      | None -> (
        match N.Map.find_opt uname !entries with
        | Some { path; entry = Ind uind; _ } ->
          on_path path (fun () ->
              match get_predeclared_ind_some ~ctors:uind.ctors ~uint32_is_legacy:false uname 0 with
              | Some (UInt32, _, (_, mind)) -> Names.GlobRef.CanOrd.equal (GlobRef.IndRef (mind, 0)) legacy_ref
              | Some _ | None -> false)
        | Some { entry = Def _ | Ax _ | Quot _; _ } | None -> false))
  in
  get_predeclared_ind_some ~ctors:ind.ctors ~uint32_is_legacy ind.name i

(* Whether the import binds S at instance 0, on the path of S's saved entry, to a type of LeanImport ([And] and
   [Fin]; [BitVec], [Char] and [UInt32] on the legacy path; [ULift] with its cumulative registration): then no key of
   S reaches [proj_keys], the projections keep their library names, and an entry S.f is declared under its own id.
   The binding is read as [declare_ind] reads it, on S's saved inductive entry ([predeclared_ind_of]): a UInt32 whose
   first field is a Fin is bound to its [legacy_suffix] registration, and a Char to its own while UInt32 is bound to
   that registration, each before the registration without the suffix, so a session that registers only the
   [legacy_suffix] one binds the type all the same. A name whose saved entry is no inductive type is bound to none. *)
let predeclared_at_0 s =
  match N.Map.find_opt s !entries with
  | Some { path; entry = Ind ind; _ } ->
    on_path path (fun () ->
        Option.has_some (predeclared_ind_of ind 0) || Option.has_some (get_predeclared_ind_as_def_some s 0))
  | Some { entry = Def _ | Ax _ | Quot _; _ } | None -> false

(* Check (B)'s test (README, "Rocq ids", item 9), the one test of [check_saved_field] and [check_b]: the entry [e]
   named [sf], for field [m] of S ([ind]) keyed by name, conflicts with those keys when it is not in projection form,
   S is not predeclared at instance 0 ([predeclared_at_0]), and S is a record at instance 0 ([LeanIds.record_at_0],
   read on the Lean entries, with no instance), or the importer cannot decide whether S is one; the kind of that
   conflict, else [None]. *)
let nonproj_conflict (ind : ind) sf m e =
  if is_projection_of ind m e || predeclared_at_0 ind.name then None
  else
    match record_at_0 ~type_of:lean_type_of ind with
    | Record -> Some (Nonproj_entry { sf; field = m })
    | Undecided k -> Some (Undecided_record { sf; field = m; unread = k })
    | No_record -> None

(* The label of a constant, inductive type or constructor. *)
let label_of_ref = function
  | GlobRef.ConstRef c -> Id.to_string (Constant.label c)
  | GlobRef.IndRef (mind, k) -> Id.to_string (Global.lookup_mind mind).mind_packets.(k).mind_typename
  | GlobRef.ConstructRef ((mind, k), j) -> Id.to_string (Global.lookup_mind mind).mind_packets.(k).mind_consnames.(j - 1)
  | GlobRef.VarRef id -> Id.to_string id

(* The full path of a global reference, its module included (its label when the name table has no path for it). *)
let path_of_ref r =
  match Nametab.path_of_global r with p -> Libnames.string_of_path p | exception Not_found -> label_of_ref r

let pr_path_of_ref r = Pp.str (path_of_ref r)

(* The projection constant of field [m] of [s] at instance [i], found as the translation of a Lean [Proj] finds a
   projection ([to_constr]): through the kernel's projections for a primitive record, through the registered
   structure for a non-primitive one; [None] when [s] is not declared at [i] or is no record there. *)
let projection_of s i m =
  match declared_at s i with
  | Some { ref = GlobRef.IndRef ind; _ } -> (
    let env = Global.env () in
    let mib, mip = Inductive.lookup_mind_specif env ind in
    match mip.mind_record with
    | Declarations.PrimRecord { projections; _ } when m < Array.length projections ->
      let p, _ = Declareops.inductive_make_projection ind mib ~proj_arg:m in
      let c = Projection.Repr.constant p in
      if Environ.mem_constant c env then Some c else None
    | Declarations.FakeRecord when Structures.Structure.mem env ind ->
      Option.flatten (List.nth_opt (Structures.Structure.find_projections env ind) m)
    | Declarations.PrimRecord _ | Declarations.FakeRecord | Declarations.NotRecord -> None)
  | _ -> None

(* What holds the Rocq id [id] of the current module, for the refusal of an object whose id is taken: the
   constant the import declared for the object [id] names, else the module's own declaration. *)
let holder id =
  match N.of_rocq_id id with
  | Some (N.Obj (n, i)) -> (
    match declared_at n i with Some { ref; _ } -> pr_path_of_ref ref | None -> Pp.str "by this module")
  | Some (N.Field _ | N.Lemma _) | None -> Pp.str "by this module"

(* Check (a) of README, "Rocq ids", item 8: the Rocq id [id] of [what] at instance [i] is refused when it is already
   declared in the current module, with a message that names what holds it. *)
let refuse_taken id what i =
  if Global.exists_objlabel id then
    CErrors.user_err
      Pp.(
        str "the Rocq id " ++ Id.print id ++ str " of " ++ what ++ str " at instance " ++ int i
        ++ str " is already declared in this module (" ++ holder id ++ str ")")

(* The Rocq id of the Lean name [n] at instance [i] (README, "Rocq ids"), after three checks, each refusing the
   entry with its message: (k) [key_conflict_check]; (b) n is S.f for a field of S keyed by name and S has that
   projection at [i] (an entry that reaches here is not that projection: a definition in projection form was bound
   to it before, see [bound_projection]); (a) [refuse_taken]. An exempt instance 0 ([exempt]) skips (k) and
   (b), which without lazy mode ran when the module saved the entry, before the merge that brought what they would
   now meet; (a) reads this module alone. The import never renames. *)
let name_for n i =
  let id = N.rocq_id n i in
  key_conflict_check n i;
  (match N.Map.find_opt n !proj_keys with
  | Some (s, m) when not (exempt n i) -> (
    match projection_of s i m with
    | Some p ->
      CErrors.user_err
        Pp.(
          str "the Rocq id " ++ Id.print id ++ str " of " ++ N.pp n ++ str " at instance " ++ int i
          ++ str " is kept for the projection " ++ pr_path_of_ref (GlobRef.ConstRef p) ++ str " of field " ++ int m
          ++ str " of " ++ N.pp s ++ str " at instance " ++ int i)
    | None -> ())
  | Some _ | None -> ());
  refuse_taken id (N.pp n) i;
  id

(* The checks of the projections of the record S (the Lean name [n]) at instance [i], before S is declared there,
   each refusing S with its message (README, "Rocq ids", item 8), for each field [m] of key [key] and projection id
   [id] of [fields], in order: (c) an entry S.f at [i], of this or of a loaded module, holds the id of the
   projection keyed by name, skipped at an exempt instance 0 of S as (b) is ([name_for]); (a) [refuse_taken]. *)
let check_projection_ids n i fields =
  let exempt = exempt n i in
  List.iter
    (fun (m, key, id) ->
      let what =
        match key with
        | ByName sf ->
          (match declared_at sf i with
          | Some { ref; _ } when not exempt ->
            CErrors.user_err
              Pp.(
                str "the Rocq id " ++ Id.print id ++ str " of the projection of field " ++ int m ++ str " of "
                ++ N.pp n ++ str " at instance " ++ int i ++ str " is held by " ++ N.pp sf ++ str " at instance "
                ++ int i ++ str " (" ++ pr_path_of_ref ref ++ str ")")
          | Some _ | None -> ());
          N.pp sf
        | ByIndex -> Pp.(str "of field " ++ int m ++ str " of " ++ N.pp n)
      in
      refuse_taken id Pp.(str "the projection " ++ what) i)
    fields

let to_univ_level' u uconv =
  match to_universe uconv.map u with
  | SProp -> (uconv, LSProp)
  | Type u | QSort (_, u) ->
    let uconv, u = to_univ_level u uconv in
    (uconv, Level u)
  | Set -> (uconv, Level Level.set)
  | Prop -> assert false

let empty_env = Environ.empty_rel_context_val
let default_proj_id = Id.of_string "default_proj_id"

type error_mode = Skip | Stop | Fail

let { Goptions.get = error_mode } =
  let print = function Skip -> "Skip" | Stop -> "Stop" | Fail -> "Fail" in
  let interp = function
    | "Skip" -> Skip
    | "Stop" -> Stop
    | "Fail" -> Fail
    | s ->
      CErrors.user_err Pp.(str "Unknown error mode " ++ qstring s ++ str ".")
  in
  Goptions.declare_interpreted_string_option_and_ref ~stage:Interp
    ~key:[ "Lean"; "Error"; "Mode" ]
    ~value:Fail interp print ()

exception MissingQuot

let { Goptions.get = skip_missing_quot } =
  Goptions.declare_bool_option_and_ref ~stage:Interp
    ~key:[ "Lean"; "Skip"; "Missing"; "Quotient" ]
    ~value:true ()

let error_mode = function
  | MissingQuot when skip_missing_quot () -> Skip
  | _ -> error_mode ()

module ZMap = CMap.Make (Z)

let nat_ints = ref ZMap.empty
let max_known_int = ref (Z.pred Z.zero)

let one_more_int nat =
  let i = Z.succ !max_known_int in
  let c =
    if Z.equal i Z.zero then Constr.mkConstructU ((nat, 1), UVars.Instance.empty)
    else
      let cpred = ZMap.get !max_known_int !nat_ints in
      Constr.(
        mkApp (mkConstructU ((nat, 2), UVars.Instance.empty), [| cpred |]))
  in
  nat_ints := ZMap.add i c !nat_ints;
  max_known_int := i

(* A literal below [LeanNatTransport.max_nat_int] is [Nat_succ] applied [i]
   times to [Nat_zero], each predecessor the literal [i - 1] (kept in
   [nat_ints]); from it on, the form [LeanNatTransport.large_literal] builds
   (shared with the transport pass, whose evaluation writes the literals it
   computes in the same form). *)
let nat_int nat double i =
  assert (Z.leq Z.zero i);
  if Z.leq LeanNatTransport.max_nat_int i then LeanNatTransport.large_literal nat double i
  else begin
    while Z.lt !max_known_int i do
      one_more_int nat
    done;
    ZMap.get i !nat_ints
  end

(* The code points of the string literal [s], in order. Lean's strings are
   well-formed UTF-8 (no overlong form, no surrogate, nothing above U+10FFFF,
   no sequence cut short): a literal that is not is refused, on either path. *)
let code_points s =
  let rec rev_code_points i acc =
    if i >= String.length s then acc
    else
      let d = String.get_utf_8_uchar s i in
      if not (Uchar.utf_decode_is_valid d) then
        CErrors.user_err
          Pp.(str "String literal is not well-formed UTF-8 at byte " ++ int i ++ str ".")
      else
        rev_code_points (i + Uchar.utf_decode_length d)
          (Uchar.to_int (Uchar.utf_decode_uchar d) :: acc)
  in
  List.rev (rev_code_points 0 [])

let mk_char mkChar (c : int) =
  Constr.(mkApp (mkChar, [| mkInt (Uint63.of_int c) |]))

let mk_list list uinst ty l =
  let cNil = Constr.(mkApp (mkConstructU ((list, 1), uinst), [| ty |])) in
  let cCons = Constr.mkConstructU ((list, 2), uinst) in
  let rec mk_list_rec l =
    match l with
    | [] -> cNil
    | hd :: tl -> Constr.mkApp (cCons, [| ty; hd; mk_list_rec tl |])
  in
  mk_list_rec l

let mk_string char string list char_uinst mkChar s =
  let chars = List.map (mk_char mkChar) (code_points s) in
  let ls = mk_list list char_uinst char chars in
  Constr.(mkApp (mkConstructU ((string, 1), UVars.Instance.empty), [| ls |]))

(* On the new path, a string literal is translated as the term Lean's kernel
   unfolds it to ([string_lit_to_constructor], Lean v4.25.0
   src/kernel/inductive.cpp:1200-1211): the string constructor applied to the
   list [List.cons.{0} Char (Char.ofNat c)] ... [List.nil.{0} Char] of the
   literal's code points [c], each a natural number literal ([Char.ofNat] is
   set at line 1233). The constructor is [String.mk] up to Lean 4.25.x (v4.25.0
   line 1226) and [String.ofList] from 4.26.0 on (v4.26.0 line 1226): the
   export's [lean.version], [version], chooses. [to_constr] translates the term
   like any other Lean term, so it uses the export's own constructor, [List],
   [Char] and [Char.ofNat]. *)
let string_lit_expr version s =
  let const path us = Const (N.append_list N.anon path, us) in
  let char = const [ "Char" ] [] in
  (* [U.Prop] is Lean's universe level 0, as in the exports. *)
  let list_ctor k = App (const [ "List"; k ] [ U.Prop ], char) in
  let cons rest c =
    App (App (list_ctor "cons", App (const [ "Char"; "ofNat" ] [], LeanParseShared.nat_lit (Z.of_int c))), rest)
  in
  let string_ctor = if version < (4, 26, 0) then [ "String"; "mk" ] else [ "String"; "ofList" ] in
  App (const string_ctor [], List.fold_left cons (list_ctor "nil") (List.rev (code_points s)))

(* The Rocq term of the instantiation [inst] at the Rocq universes [univs] of
   the Lean universes that are not SProp (see [int_of_univs]): its [algs] are
   instantiated with them. *)
let instance_term inst univs uconv =
  let subst l =
    let u =
      match Level.var_index l with
      | None -> Universe.make l
      | Some n -> List.nth univs n
    in
    Some u
  in
  let extra =
    List.map
      (fun alg -> simplify_universe (UnivSubst.subst_univs_universe subst alg))
      inst.algs
  in
  let univs = List.concat [ univs; extra ] in
  let uconv, univs =
    CList.fold_left_map (fun uconv u -> to_univ_level u uconv) uconv univs
  in
  let u = Instance.of_array ([||], Array.of_list univs) in
  (uconv, Constr.mkRef (inst.ref, u))

(* The check of an entry of the export bound to a predeclared constant
   ([check_predeclared_def], [check_predeclared_ind], on either path): the
   entry is translated as the importer translates any entry, at the universes
   [start_uconv] gives its instance, and the predeclared constant is taken at
   the same universes, as [instantiate] takes it. A difference refuses the
   entry, with a message that names the entry, the predeclared constant and
   the difference. *)

(* The universes of an entry with the Lean universes [univs] at instance [i],
   and the Rocq universes a predeclared constant is taken at for it. *)
let predeclared_univs univs i =
  let uconv = start_uconv univs i in
  (uconv, snd (int_of_univs (List.map (fun u -> to_universe uconv.map (U.UNamed u)) univs)))

(* Refuse the entry [name] of the export, bound to the predeclared [ref]. *)
let refuse_predeclared name ref difference =
  CErrors.user_err
    Pp.(
      str "The export's " ++ N.pp name ++ str " does not agree with the predeclared "
      ++ Printer.pr_global ref ++ str ": " ++ difference ++ str ".")

(* Run [f ()] under [CErrors.noncritical]; rewrap a noncritical failure with
   [header] on its own line so [missing NAME] stays at column zero. *)
let check_bound_step header f =
  try f ()
  with e when CErrors.noncritical e ->
    let e = Exninfo.capture e in
    CErrors.user_err Pp.(header ++ fnl () ++ CErrors.iprint e)

let refuse_predeclared_exn name ref what e =
  CErrors.user_err
    Pp.(
      str "The export's " ++ N.pp name ++ str " does not agree with the predeclared "
      ++ Printer.pr_global ref ++ str ": " ++ what ++ str ":" ++ fnl () ++ CErrors.iprint e)

let check_predeclared_step name ref what f =
  try f ()
  with e when CErrors.noncritical e ->
    let e = Exninfo.capture e in
    refuse_predeclared_exn name ref what e

(* Kernel-check [ty] as a type in [env], preserving its relevance-checked judgment. *)
let kernel_check_type env ty = Typeops.infer_type env ty

(* Kernel-check [body] against the checked type judgment [tj] in [env],
   returning the relevance-checked value judgment. *)
let kernel_check_value env body tj =
  let j = Typeops.infer env body in
  Typeops.check_cast env j Constr.DEFAULTcast tj;
  j

(* The concrete-universe instance of [inst] at [rocq_univs], with its live
   environment and type. *)
let predeclared_instance uconv rocq_univs inst =
  let uconv, c = instance_term inst rocq_univs uconv in
  let env = Environ.set_universes uconv.graph (Global.env ()) in
  let evd = Evd.from_env env in
  (uconv, env, c, EConstr.to_constr evd (Retyping.get_type_of env evd (EConstr.of_constr c)))

(* The type of the predeclared [inst] at the Rocq universes [rocq_univs], with
   the environment to compare it in. *)
let predeclared_type uconv rocq_univs inst =
  let uconv, env, _, ty = predeclared_instance uconv rocq_univs inst in
  (uconv, env, ty)

(* Kernel-check [export] as a type, then compare it with the type of the
   predeclared [inst] by conversion, refusing the entry [name] bound to [pred]
   when [export] does not type-check or differs. Returns the updated universe
   state and checked type judgment so callers checking a value reuse it. *)
let compare_predeclared_type_judgment ~name ~pred uconv rocq_univs ~what_conv what export inst =
  let uconv, env, predeclared = predeclared_type uconv rocq_univs inst in
  let tj =
    check_predeclared_step name pred
      Pp.(what ++ str " is not well typed")
      (fun () -> kernel_check_type env export)
  in
  let export = tj.Environ.utj_val in
  match Conversion.conv env predeclared export with
  | Ok () -> (uconv, tj)
  | Error () ->
    let pr = Printer.pr_constr_env env (Evd.from_env env) in
    refuse_predeclared name pred
      Pp.(
        what_conv ++ spc () ++ pr export ++ spc () ++ str "is not convertible with" ++ spc ()
        ++ pr predeclared ++ str ", the type of " ++ Printer.pr_global inst.ref)

let compare_predeclared_type ~name ~pred uconv rocq_univs ~what_conv what export inst =
  fst (compare_predeclared_type_judgment ~name ~pred uconv rocq_univs ~what_conv what export inst)

(* Kernel-check the inductive type [export] of [name], then compare it with the
   type of the predeclared [inst] it is bound to, and refuse the entry when it
   does not type-check or differs. The parameters and indices are compared by
   conversion, and the sort exactly: the export's sort, the importer's
   translation of the sort Lean gives the type, must be the one the predeclared
   type stands for. src/Lean.v declares in [Set] the types Lean declares in
   [Type], so a type predeclared in [Set] accepts only the translation of Lean's
   [Type] ([Type@{Set+1}], see [level_of_sets]); a type predeclared in [SProp],
   or at the universes of the entry (as [ULift], predeclared as a definition),
   accepts only its own sort. *)
let compare_predeclared_arity ~name uconv rocq_univs export inst =
  let refuse difference = refuse_predeclared name inst.ref difference in
  let uconv, env, predeclared = predeclared_type uconv rocq_univs inst in
  let tj =
    check_predeclared_step name inst.ref (Pp.str "its type is not well typed") (fun () ->
        kernel_check_type env export)
  in
  let export = tj.Environ.utj_val in
  let evd = Evd.from_env env in
  let export_binders, export_sort = Reduction.dest_arity env export in
  let binders, sort = Reduction.dest_arity env predeclared in
  let in_prop binders = Term.it_mkProd_or_LetIn Constr.mkProp binders in
  if Result.is_error (Conversion.conv env (in_prop binders) (in_prop export_binders)) then begin
    let pr = Printer.pr_constr_env env evd in
    refuse
      Pp.(
        str "its type" ++ spc () ++ pr export ++ spc ()
        ++ str "does not have the parameters and indices of" ++ spc () ++ pr predeclared
        ++ str ", the type of " ++ Printer.pr_global inst.ref)
  end;
  let pr_sort = Printer.pr_sort ~universes:true evd in
  let uconv, expected, rule =
    match sort with
    | Sorts.Set ->
      let uconv, lean_type = to_univ_level' (U.Succ U.Prop) uconv in
      let expected = sort_of_level lean_type in
      ( uconv,
        expected,
        Pp.(
          str "a type predeclared in Set accepts only " ++ pr_sort expected
          ++ str ", the importer's translation of Lean's Type") )
    | _ ->
      ( uconv,
        sort,
        Pp.(
          Printer.pr_global inst.ref ++ str " is in " ++ pr_sort sort
          ++ str ", and a predeclared type accepts only its own sort") )
  in
  match Conversion.conv env (Constr.mkSort expected) (Constr.mkSort export_sort) with
  | Ok () -> uconv
  | Error () -> refuse Pp.(str "its type is in the sort " ++ pr_sort export_sort ++ str ", but " ++ rule)

(* The translation of an inductive type of the export ([translate_ind]): its
   parameters (innermost first), its arity in their context, the indices and
   sort of that arity, and its constructors with their types in the context
   [tr_ctor_env] of the type itself and its parameters. *)
type translated_ind = {
  tr_params : Constr.rel_context;
  tr_arity : Constr.types;
  tr_sort : Sorts.t;
  tr_ctor_env : Environ.rel_context_val;
  tr_ctors : (N.t * Constr.types) list;
}

let lcnt = ref 0

(* The line of the import's output about the entry [name] of the current line: "line N: NAME", followed by
   ": MSG" when [msg] is given. *)
let line_msg ?msg name =
  Feedback.msg_info
    Pp.(
      str "line " ++ int !lcnt ++ str ": " ++ N.pp name
      ++ match msg with None -> mt () | Some msg -> str ": " ++ msg)

(* The constants of every declared instance of the export's entry [path]. *)
let lean_consts path =
  match N.Map.find_opt (N.append_list N.anon path) !declared with
  | None -> []
  | Some m ->
    Int.Map.fold (fun _ { ref; _ } acc -> match ref with GlobRef.ConstRef c -> c :: acc | _ -> acc) m []

(* What the transport pass reads of the importer's state, for the entry [name]: the export's constants, a
   way to declare a lemma and a way to log a line about the entry. *)
let nat_transport_context name =
  {
    LeanNatTransport.consts = lean_consts;
    declare =
      (fun id ty c ->
        quickdef ~name:id ~types:(Some ty)
          ~univs:(UState.Polymorphic_entry UContext.empty, UnivNames.empty_binders)
          c);
    log = (fun msg -> line_msg ~msg name);
  }

(* The entries S.f not in projection form that the parse-only pass of the export being imported found
   ([ids_pass]; [decide_keys_now] reads it). *)
let current_nonproj = ref N.Set.empty

(* The rule of README, "Rocq ids", item 9, first half: the keys of the fields [fields] of [ind] are decided when
   [add_entry] saves [ind]'s entry, whatever the instantiation mode, from the pass of [ind]'s own export
   ([current_nonproj]) and the entries of the exports imported before it ([entries], in this module or in a loaded
   one); the entry keeps them ([saved_entry.decided]). *)
let decide_keys_now (ind : ind) fields =
  decide_keys ind fields ~nonproj:(fun sf m ->
      N.Set.mem sf !current_nonproj
      ||
      match N.Map.find_opt sf !entries with
      | Some { entry; _ } -> not (is_projection_of ind m entry)
      | None -> false)

(* The rule's second half: S's first declaration, at any instance and during any export, fixes the keys its saved
   entry holds ([decided]) in [field_keys], and every later declaration of S reads them there; refused at instance
   [i] when S has a key conflict ([key_conflicts]), but at an exempt instance 0 ([exempt]), which has the keys
   its saved entry decided: no keys were fixed when the module saved it, which, without lazy mode, fixed these. *)
let keys_of s i ~decided =
  let exempt = exempt s i in
  match (N.Map.find_opt s !key_conflicts, N.Map.find_opt s !field_keys) with
  | Some c, _ when not exempt -> CErrors.user_err (keys_conflict_msg s ~replaced:c.replaced ~holding:c.holding c.kind)
  | _, Some (_, keys) -> if exempt then decided else keys
  | _, None ->
    set_keys s (Lib.library_dp ()) decided;
    decided

let rec to_constr =
  let open Constr in
  let ( >>= ) x f uconv =
    let uconv, x = x uconv in
    f x uconv
  in
  let get_uconv uconv = (uconv, uconv) in
  let ret x uconv = (uconv, x) in
  let to_annot env n t u = (u, to_annot env n t u) in
  let push_rel = Environ.push_rel_context_val in
  fun env -> function
    | Bound i -> ret (mkRel (i + 1))
    | Sort univ ->
      to_univ_level' univ >>= fun u -> ret (mkSort (sort_of_level u))
    | Const (n, univs) -> instantiate n univs
    | App (a, b) ->
      to_constr env a >>= fun a ->
      to_constr env b >>= fun b -> ret (mkApp (a, [| b |]))
    | Let { name; ty; v; rest } ->
      to_constr env ty >>= fun ty ->
      to_annot env name ty >>= fun name ->
      to_constr env v >>= fun v ->
      to_constr (push_rel (LocalDef (name, v, ty)) env) rest >>= fun rest ->
      ret (mkLetIn (name, v, ty, rest))
    | Lam (_bk, n, a, b) ->
      to_constr env a >>= fun a ->
      to_annot env n a >>= fun n ->
      to_constr (push_rel (LocalAssum (n, a)) env) b >>= fun b ->
      ret (mkLambda (n, a, b))
    | Pi (_bk, n, a, b) ->
      to_constr env a >>= fun a ->
      to_annot env n a >>= fun n ->
      to_constr (push_rel (LocalAssum (n, a)) env) b >>= fun b ->
      ret (mkProd (n, a, b))
    | Proj (lean_ind, field, c) ->
      to_constr env c >>= fun c ->
      get_uconv >>= fun uconv ->
      (* we retype to get the ind, because otherwise we need the lean
       univs for instantiation
       This means we ignore the lean_ind in the Proj data. *)
      let c =
        with_env_evm env uconv
          (fun env evd () ->
            let tc = Retyping.get_type_of env evd (EConstr.of_constr c) in
            let tc =
              Reductionops.whd_all env evd tc
            in
            let tc_head, args = EConstr.decompose_app evd tc in
            match EConstr.kind evd tc_head with
            | Constr.Ind _ ->
              (* Standard inductive: use normal projection *)
              let ind, u =
                Constr.destInd (EConstr.Unsafe.to_constr tc_head)
              in
              let mib, mip = Inductive.lookup_mind_specif (Global.env()) ind in
              begin
                match mip.mind_record with
                | PrimRecord infos ->
                  let p, r =
                    Declareops.inductive_make_projection ind mib ~proj_arg:field
                  in
                  (* unfolded?? *)
                  mkProj (Projection.make p false, r, c)
                | FakeRecord when Structures.Structure.mem env ind ->
                  (* Non-primitive record (see [declare_ind]): apply its
                     projection constant to the parameters and [c]. *)
                  begin
                    match
                      List.nth_opt
                        (Structures.Structure.find_projections env ind)
                        field
                    with
                    | Some (Some p) ->
                      let params = Array.map EConstr.Unsafe.to_constr args in
                      mkApp (mkConstU (p, u), Array.append params [| c |])
                    | Some None | None ->
                      CErrors.user_err
                        Pp.(
                          str "no projection " ++ int field ++ str " for "
                          ++ N.pp lean_ind)
                  end
                | NotRecord | FakeRecord ->
                  if
                    mip.mind_relevance
                    == EConstr.Unsafe.to_relevance EConstr.ERelevance.irrelevant
                  then
                    CErrors.user_err
                      Pp.(str "TODO projection for non record Prop inductive")
                  else
                    CErrors.user_err
                      Pp.(str "cannot project non record " ++ N.pp lean_ind)
              end
            | _ ->
              (* Type is not an inductive (e.g., transparent cumulative ULift).
                 Projection is the identity. *)
              c)
          ()
      in
      ret c
    | Nat s ->
      (* [nat_ints] is not synchronized so ensure Nat is instantiated *)
      instantiate (N.append N.anon "Nat") [] >>= fun nat ->
      let nat, _ = Constr.destInd nat in
      get_uconv >>= fun uconv ->
      let double =
        with_env_evm env uconv
          (fun env evd () ->
            let _, p =
              Evd.fresh_global env evd (Rocqlib.lib_ref ("lean." ^ nat_double))
            in
            EConstr.to_constr evd p)
          ()
      in
      ret (nat_int nat double (Z.of_string s))
    | String s -> (
      match !current_path with
      | LeanParseNdjson.New version -> to_constr env (string_lit_expr version s)
      | LeanParseNdjson.Legacy ->
        (* instantiate (N.append N.anon "Char") [] >>= fun char -> *)
        (* let (_, charu) = Constr.destInd char in *)
        instantiate (N.append N.anon "String") [] >>= fun string ->
        let string, _ = Constr.destInd string in
        instantiate (N.append (N.append N.anon "String") "mk") []
        >>= fun string_mk ->
        get_uconv >>= fun uconv ->
        let list, char =
          with_env_evm env uconv
            (fun env evd () ->
              let ty =
                Retyping.get_type_of env evd (EConstr.of_constr string_mk)
              in
              let _, list_char, _ = EConstr.destProd evd ty in
              let list, char =
                match EConstr.destApp evd list_char with
                | list, [| char |] -> (list, char)
                | _ ->
                  CErrors.user_err
                    Pp.(
                      str "Invalid type for string constructor: "
                      ++ Printer.pr_type_env env evd (EConstr.to_constr evd ty)
                      ++ str " ("
                      ++ Printer.pr_type_env env evd
                           (EConstr.to_constr evd list_char)
                      ++ str " should be an application of list to char)")
              in
              (EConstr.to_constr evd list, EConstr.to_constr evd char))
            ()
        in
        (* instantiate (N.append N.anon "List") [] >>= fun list -> *)
        let list, _ = Constr.destInd list in
        get_uconv >>= fun uconv ->
        let mkChar =
          with_env_evm env uconv
            (fun env evd () ->
              let _, mkChar =
                Evd.fresh_global env evd (lookup_char_prim_ref ())
              in
              EConstr.to_constr evd mkChar)
            ()
        in
        ret (mk_string char string list UVars.Instance.empty mkChar s))

and instantiate n univs uconv =
  assert (List.length univs < Sys.int_size);
  (* TODO what happens when is_large_elim and the motive is instantiated with Prop? *)
  let univs = List.map (to_universe uconv.map) univs in
  let i, univs = int_of_univs univs in
  instance_term (ensure_exists n i) univs uconv

and ensure_exists n i =
  match declared_at n i with
  | Some inst -> inst
  | None ->
    (* TODO can we end up asking for a ctor or eliminator before
       asking for the inductive type? *)
    (* if i = 0 then CErrors.user_err Pp.(N.pp n ++ str " was not instantiated!"); *)
    (* assert (not (upfront_instances ())); *)
    match N.Map.find_opt n !entries with
    | Some { entry; path; decided; _ } ->
      on_path path (fun () ->
          match entry with
          | Def def -> declare_def def i
          | Ax ax -> declare_ax ax i
          | Ind ind -> declare_ind ind ~decided i
          | Quot _ -> CErrors.user_err Pp.(str "quot must be predeclared"))
    | None -> CErrors.user_err Pp.(str "missing " ++ N.pp n)

(* Check the definition [def] of the export against the predeclared constant
   [pred] the importer binds it to at instance [i]: its declared type is
   kernel-checked and compared by conversion, and its value is translated and
   kernel-checked against that checked type without requiring equality with the
   retained predeclared body. *)
and check_predeclared_def ({ name; ty; body; univs } : def) i (pred : instantiation) =
  let uconv, rocq_univs = predeclared_univs univs i in
  let uconv, ty = to_constr empty_env ty uconv in
  let uconv, tj =
    let what = Pp.str "its declared type" in
    compare_predeclared_type_judgment ~name ~pred:pred.ref uconv rocq_univs ~what_conv:what what ty pred
  in
  check_predeclared_step name pred.ref (Pp.str "its value does not have its declared type")
    (fun () ->
      let uconv, body = to_constr empty_env body uconv in
      let env = Environ.set_universes uconv.graph (Global.env ()) in
      ignore (kernel_check_value env body tj))

(* Check the inductive type [ind] of the export against the predeclared [pred]
   the importer binds it to at instance [i], translated as [declare_ind]
   translates a new inductive type ([translate_ind]): its parameter count
   ([nparams], [None] for a type predeclared as a definition), its type (see
   [compare_predeclared_arity]), its constructor count and each constructor's
   type, by conversion, against the predeclared constructors [pred_ctors] in
   order. *)
and check_predeclared_ind (ind : ind) i ~nparams ~ctors:pred_ctors (pred : instantiation) =
  let count what export predeclared =
    if export <> predeclared then
      refuse_predeclared ind.name pred.ref
        Pp.(
          str "the export gives it " ++ int export ++ str " " ++ str what
          ++ str ", the predeclared one has " ++ int predeclared)
  in
  Option.iter (count "parameters" (List.length ind.params)) nparams;
  let uconv, rocq_univs = predeclared_univs ind.univs i in
  let uconv, t = translate_ind uconv ind in
  let uconv =
    compare_predeclared_arity ~name:ind.name uconv rocq_univs
      (Term.it_mkProd_or_LetIn t.tr_arity t.tr_params)
      pred
  in
  count "constructors" (List.length ind.raw_ctors) (List.length pred_ctors);
  let uconv, ind_term = instance_term pred rocq_univs uconv in
  let env_ind =
    Environ.push_rel_context_val
      (LocalAssum
         ( Context.make_annot (N.to_name ind.name) (Sorts.relevance_of_sort t.tr_sort),
           Term.it_mkProd_or_LetIn t.tr_arity t.tr_params ))
      empty_env
  in
  ignore
    (List.fold_left2
       (fun uconv (cname, raw_cty) cinst ->
         let uconv, cty =
           check_predeclared_step ind.name pred.ref
             Pp.(str "the type of its constructor " ++ N.pp cname ++ str " is not well typed")
             (fun () ->
               to_constr env_ind (LeanParseShared.replace_ind ind.name 0 raw_cty) uconv)
         in
         let cty = Vars.subst1 ind_term cty in
         compare_predeclared_type ~name:ind.name ~pred:pred.ref uconv rocq_univs
           ~what_conv:Pp.(str "the type of its constructor " ++ N.pp cname ++ str ",")
           Pp.(str "the type of its constructor " ++ N.pp cname)
           cty cinst)
       uconv ind.raw_ctors pred_ctors)

(* The projection function S.f of the export, bound to S's projection [p] at
   instance [i] (README, "Rocq ids", item 5): kernel-check [ty] as a type,
   compare it to [p]'s type, translate and kernel-check [body] against [ty],
   and require the checked concrete value to convert to [p] before binding. *)
and bind_projection n i univs uconv ty body s p =
  let s_inst = ensure_exists s i in
  let p_inst = { ref = GlobRef.ConstRef p; algs = s_inst.algs } in
  let rocq_univs = snd (int_of_univs (List.map (fun u -> to_universe uconv.map (U.UNamed u)) univs)) in
  let uconv, env_ty, p_term, p_ty = predeclared_instance uconv rocq_univs p_inst in
  let header =
    Pp.(str "the definition " ++ N.pp n ++ str " cannot be bound to the projection " ++ pr_path_of_ref p_inst.ref ++ str ":")
  in
  let tj = check_bound_step header (fun () -> kernel_check_type env_ty ty) in
  let ty = tj.Environ.utj_val in
  (match Conversion.conv env_ty p_ty ty with
  | Ok () -> ()
  | Error () ->
    CErrors.user_err
      Pp.(
        str "the definition " ++ N.pp n ++ str " is the projection " ++ pr_path_of_ref p_inst.ref
        ++ str " but its type is not the projection's type"));
  let env_body, body_val =
    check_bound_step header (fun () ->
        let uconv, body = to_constr empty_env body uconv in
        let env_body = Environ.set_universes uconv.graph (Global.env ()) in
        let j = kernel_check_value env_body body tj in
        (env_body, j.Environ.uj_val))
  in
  match Conversion.conv env_body p_term body_val with
  | Ok () ->
    add_declared n i p_inst;
    p_inst
  | Error () ->
    CErrors.user_err
      Pp.(
        str "the definition " ++ N.pp n ++ str " cannot be bound to the projection " ++ pr_path_of_ref p_inst.ref
        ++ str " because its value is not convertible with the projection")

(* The projection the definition [def] is, at instance [i]: [proj_keys] keys its name by name for field [m] of
   [s], its Lean value is in projection form for them, and [s] has that projection at [i]. *)
and bound_projection n i (def : def) =
  match N.Map.find_opt n !proj_keys with
  | Some (s, m) -> (
    match N.Map.find_opt s !entries with
    | Some { entry = Ind ind; _ } when is_projection_of ind m (Def def) ->
      Option.map (fun p -> (s, p)) (projection_of s i m)
    | _ -> None)
  | None -> None

and declare_def ({ name = n; ty; body; univs; } as def) i =
  key_conflict_check n i;
  let declare_with_strategy ref algs =
    let () =
      let c = match ref with GlobRef.ConstRef c -> c | _ -> assert false in
      let height = height n body in
      Global.set_strategy (Conv_oracle.EvalConstRef c) (Level (-height))
    in
    let inst = { ref; algs } in
    let () = add_declared n i inst in
    inst
  in
  match get_predeclared_def_some n i with
  | Some ((UInt32_size | Nat_isValidChar | Nat_pow), _, (def_name, c)) ->
    (* Hack to let the user predeclare some constants
       TODO make a more general Register-like API? *)
    Feedback.msg_info Pp.(Id.print def_name ++ str " is predeclared");
    let ref = GlobRef.ConstRef c in
    check_predeclared_def def i { ref; algs = [] };
    declare_with_strategy ref []
  | None -> (
      let uconv = start_uconv univs i in
      let uconv, ty = to_constr empty_env ty uconv in
      match bound_projection n i def with
      | Some (s, p) -> bind_projection n i univs uconv ty body s p
      | None ->
      let uconv, body = to_constr empty_env body uconv in
      let id = name_for n i in
      let transported =
        if not (on_new_path ()) then None
        else
          LeanNatTransport.transport (nat_transport_context n)
            (Environ.set_universes uconv.graph (Global.env ()))
            ~entry:id ty body
      in
      let univs, algs = univ_entry uconv univs in
      let declare body =
        try quickdef ~name:id ~types:(Some ty) ~univs body
        with e ->
          let e = Exninfo.capture e in
          (* The term and its type are printed for a failure of the term, not
             for a critical exception such as the [Control.Timeout] of the
             Lean Entry Timeout, which ends the entry at once. *)
          if CErrors.noncritical (fst e) then
            Feedback.msg_info
              Pp.(
                str "Failed with" ++ fnl ()
                ++ Printer.pr_constr_env (Global.env ())
                     (Evd.from_env (Global.env ()))
                     body
                ++ fnl () ++ str ": "
                ++ Printer.pr_constr_env (Global.env ())
                     (Evd.from_env (Global.env ()))
                     ty);
          Exninfo.iraise e
      in
      (* The transported value, when the pass changes it, is declared first. A value the kernel refuses is logged
         at once, and the next value goes to the kernel instead: after a value with relevant casts, the SProp
         pass's value when that pass changed the value, else Lean's own value; after the SProp pass's value,
         Lean's own value. When that is refused too, the entry fails with Lean's error, as without the pass. Only
         a refusal is caught: a limit of the entry (the Lean Entry Timeout, the Lean Entry Memory Limit) is a
         critical exception that ends the entry. The kernel's error about a refused value is printed only when that
         value has at most [LeanChargedTerm.print_bound] nodes. *)
      let log_accepted count lemmas relevant relevant_lemmas =
        let ids l = Pp.(prlist_with_sep (fun () -> str ", ") Id.print l) in
        line_msg n
          ~msg:
            Pp.(
              int count ++ str " argument(s) transported (" ++ ids lemmas ++ str ")"
              ++ (if relevant > 0 then
                    str "; " ++ int relevant ++ str " relevant argument(s) cast (" ++ ids relevant_lemmas ++ str ")"
                  else mt ()))
      in
      let log_refused what value next e =
        line_msg n
          ~msg:
            (if LeanChargedTerm.printable [ value ] then
               Pp.(
                 str what ++ str " is refused (" ++ CErrors.print e ++ str "); " ++ str next
                 ++ str " goes to the kernel instead")
             else
               Pp.(
                 str what ++ str " is refused by the kernel (it has more than " ++ int LeanChargedTerm.print_bound
                 ++ str " nodes: the kernel's error is not printed); " ++ str next ++ str " goes to the kernel instead"))
      in
      (* The SProp pass's value [value], then Lean's. *)
      let try_sprop value count lemmas =
        match quickdef ~name:id ~types:(Some ty) ~univs value with
        | ref ->
          log_accepted count lemmas 0 [];
          ref
        | exception e when CErrors.noncritical e ->
          log_refused "the transported value" value "Lean's value" e;
          declare body
      in
      let ref =
        match transported with
        | None -> declare body
        | Some { LeanNatTransport.value; count; lemmas; relevant = 0; _ } -> try_sprop value count lemmas
        | Some { LeanNatTransport.value; count; lemmas; relevant; relevant_lemmas; saved } -> (
          match quickdef ~name:id ~types:(Some ty) ~univs value with
          | ref ->
            log_accepted count lemmas relevant relevant_lemmas;
            ref
          | exception e when CErrors.noncritical e -> (
            match saved with
            | Some { LeanNatTransport.sprop_value; sprop_count; sprop_lemmas } ->
              log_refused "the relevant pass's value" value "the SProp pass's value" e;
              try_sprop sprop_value sprop_count sprop_lemmas
            | None ->
              log_refused "the relevant pass's value" value "Lean's value" e;
              declare body))
      in
      declare_with_strategy ref algs)

and declare_ax { name = n; ty; univs } i =
  let uconv = start_uconv univs i in
  let uconv, ty = to_constr empty_env ty uconv in
  let univs, algs = univ_entry uconv univs in
  let entry = Declare.(ParameterEntry (parameter_entry ~univs ty)) in
  let c =
    Declare.declare_constant ~name:(name_for n i)
      ~kind:Decls.(IsAssumption Definitional)
      entry
  in
  let inst = { ref = GlobRef.ConstRef c; algs } in
  let () = add_declared n i inst in
  inst

and to_params uconv params =
  let acc, params =
    CList.fold_left_map
      (fun (env, uconv) (_bk, p, ty) ->
        let uconv, ty = to_constr env ty uconv in
        let d = RelDecl.LocalAssum (to_annot env p ty uconv, ty) in
        let env = Environ.push_rel_context_val d env in
        ((env, uconv), d))
      (empty_env, uconv) params
  in
  (acc, List.rev params)

(* The translation of the inductive type [ind] at the universes [uconv], as
   [declare_ind] declares it and [check_predeclared_ind] checks it: the
   parameters, then the arity in their context, then each constructor's type
   in the context of the type itself and its parameters. *)
and translate_ind uconv ({ name; params; ty; ctors; _ } : ind) =
  let (env_params, uconv), params = to_params uconv params in
  let uconv, arity = to_constr env_params ty uconv in
  let _, sort =
    Reduction.dest_arity
      (Environ.set_rel_context_val env_params
         (Environ.set_universes uconv.graph (Global.env ())))
      arity
  in
  let env_ind =
    Environ.push_rel_context_val
      (LocalAssum
         ( Context.make_annot (N.to_name name) (Sorts.relevance_of_sort sort),
           Term.it_mkProd_or_LetIn arity params ))
      empty_env
  in
  let ctor_env = Context.Rel.fold_outside Environ.push_rel_context_val params ~init:env_ind in
  let uconv, ctors =
    CList.fold_left_map
      (fun uconv (cname, cty) ->
        let uconv, cty = to_constr ctor_env cty uconv in
        (uconv, (cname, cty)))
      uconv ctors
  in
  ( uconv,
    {
      tr_params = params;
      tr_arity = arity;
      tr_sort = sort;
      tr_ctor_env = ctor_env;
      tr_ctors = ctors;
    } )

(* [decided]: the keys decided for [ind]'s entry ([decide_keys_now]; the saved entry's [decided] once [add_entry]
   saved it), which [keys_of] fixes; a type with keys is a record when Rocq can make it one. *)
and declare_ind ({ name = n; ctors; univs; _ } as ind) ~decided i =
  (* Handle inductives predeclared as definitions (e.g., ULift with cumulativity).
     We check if there's a cumul registration for this specific instance. *)
  match get_predeclared_ind_as_def_some n i with
  | Some (ULift_cumul, _, (def_name, c)) ->
    Feedback.msg_info Pp.(Id.print def_name ++ str " is predeclared (cumulative)");
    (* The Rocq cumul definitions take four universes [r s s1 rs1] where
       [s1] stands for Lean's [s+1] and [rs1] for Lean's [max(r+1, s+1)].
       Lean provides two universes [r; s], so we supply two [algs] that
       synthesise the missing two on every use.  For [ULift.rec] at scheme
       j = 2*i (motive non-SProp), Lean also provides [motive] as the first
       universe, shifting [r] and [s] to positions 1 and 2 in [Level.var].
       For [ULift.rec] at j = 2*i+1 (motive SProp), [motive] is filtered
       out by [int_of_univs] so the indices match the non-rec case. *)
    let algs_of r_idx s_idx =
      let r = Universe.make (Level.var r_idx) in
      let s = Universe.make (Level.var s_idx) in
      [ Universe.super s; Universe.sup (Universe.super r) (Universe.super s) ]
    in
    let inst = { ref = GlobRef.ConstRef c; algs = algs_of 0 1 } in
    (* The parts of [cumul_parts], each with the universes of its first universe index. *)
    let parts =
      List.map
        (fun (kind, last, j, suffix, r) ->
          (kind, N.append n last, j, { ref = cumul_part_ref n i last suffix; algs = algs_of r (r + 1) }))
        (cumul_parts i)
    in
    let up = List.filter_map (function (Some (Bound_ctor _), _, _, part) -> Some part | _ -> None) parts in
    check_predeclared_ind ind i ~nparams:None ~ctors:up inst;
    add_declared n i inst;
    List.iter
      (fun (kind, m, j, part) ->
        match kind with
        (* The export's constructor (Lean's [ULift.up]), bound to ULift_up_cumul. *)
        | Some (Bound_ctor _) -> List.iter (fun (cname, _) -> add_declared cname j part) ctors
        | _ -> add_declared m j part)
      parts;
    record_squash n i def_name (N.Map.get n !squash_info) Check_predeclared;
    inst
  | None ->
  (* Check the entry against the predeclared [mind] the importer binds it to. *)
  let check_predeclared_mind mind =
    let mib = Global.lookup_mind mind in
    let pred_ctors =
      List.init (Array.length mib.mind_packets.(0).mind_consnames) (fun k ->
          { ref = GlobRef.ConstructRef ((mind, 0), k + 1); algs = [] })
    in
    check_predeclared_ind ind i ~nparams:(Some mib.mind_nparams) ~ctors:pred_ctors
      { ref = GlobRef.IndRef (mind, 0); algs = [] }
  in
  (* The export's constructors, bound in order to those of the inductive type. *)
  let cnames = List.map fst ctors in
  let mind, algs, ind_name, univs, squashy, check =
    match predeclared_ind_of ind i with
    | Some (Eq, _, (ind_name, mind)) ->
      (* Hack to let the user predeclare eq and quot before running Lean Import
         TODO make a more general Register-like API? *)
      Feedback.msg_info Pp.(Id.print ind_name ++ str " is predeclared");
      check_predeclared_mind mind;
      let squashy =
        { maybe_prop = true; always_prop = true; lean_squashes = false; from_export = false }
      in
      let univs =
        match i with
        | 0 ->
          UContext.make
            { quals = [||]; univs =  [| Name (Id.of_string "u") |]}
            ( Instance.of_array ([||], [| univ_of_name (N.append N.anon "u") |]),
              PConstraints.empty )
        | 1 -> UContext.empty
        | _ -> assert false
      in
      (mind, [], ind_name, univs, squashy, Check_predeclared)
    | Some
        ( (Nat | Nat_le | Or | And | Fin | UInt32 | BitVec | Char),
          _,
          (ind_name, mind) ) ->
      (* Hack to let the user predeclare various types before running Lean Import
         TODO make a more general Register-like API? *)
      (* this case is for the ones without universes*)
      Feedback.msg_info Pp.(Id.print ind_name ++ str " is predeclared");
      check_predeclared_mind mind;
      let squashy = N.Map.get n !squash_info in
      (mind, [], ind_name, UContext.empty, squashy, Check_predeclared)
    | None ->
      let uconv = start_uconv univs i in
      let ( uconv,
            {
              tr_params = params;
              tr_arity = ty;
              tr_sort = sort;
              tr_ctor_env = env_ind_params;
              tr_ctors;
            } ) =
        translate_ind uconv ind
      in
      let ctys = List.map snd tr_ctors in
      let graph = uconv.graph in
      let univs, algs = univ_entry_gen uconv univs in
      let ind_name = name_for n i in
      let record, fields, ctys =
        match (decided, ctys) with
        | Some decided, [ cty ] ->
          cty
          |> with_env_evm env_ind_params uconv (fun env evm cty ->
                 let fields, codom =
                   Reductionops.whd_decompose_prod env evm
                     (EConstr.of_constr cty)
                 in
                 (* Field m (counted from 0 after the parameters) gets its key from S's keys ([keys_of]), one per
                    field of the Lean constructor; [fields] holds the Rocq binders, the last field first. *)
                 let nfields = List.length fields in
                 let refuse_count what count =
                   CErrors.user_err
                     Pp.(
                       str "the " ++ str what ++ str " of " ++ N.pp n ++ str " has " ++ int count
                       ++ str " fields, its translation " ++ int nfields)
                 in
                 if Array.length decided <> nfields then refuse_count "constructor" (Array.length decided);
                 let keys = keys_of n i ~decided in
                 if Array.length keys <> nfields then refuse_count "field keys" (Array.length keys);
                 (* Each binder named by its projection's id, and (m, key, id) of each field, the last first. *)
                 let fields, ids =
                   List.split
                     (List.mapi
                        (fun k (na, t) ->
                          let m = nfields - 1 - k in
                          let id = match keys.(m) with ByName sf -> N.rocq_id sf i | ByIndex -> N.field_id n m i in
                          Feedback.msg_info
                            Pp.(
                              str "line " ++ int !lcnt ++ str ": " ++ Id.print ind_name ++ str ".(field)."
                              ++ Id.print id);
                          (({ na with Context.binder_name = Names.Name id }, t), (m, keys.(m), id)))
                        fields)
                 in
                 let cty' = EConstr.it_mkProd codom fields in
                 let cty' = EConstr.Unsafe.to_constr cty' in
                 (* A recursive single-constructor inductive cannot admit
                    eta, so the kernel rejects the primitive-record
                    encoding. Fall through to plain Inductive in that case. *)
                 let npars = List.length params in
                 let is_recursive =
                   let rec walk k c =
                     match Constr.kind c with
                     | Constr.Prod (_, t, body) ->
                       (not (Vars.noccurn k t)) || walk (k + 1) body
                     | _ -> false
                   in
                   walk (npars + 1) cty'
                 in
                 let has_relevant_field =
                   List.exists
                     (fun (na, _) ->
                       na.Context.binder_relevance
                       == EConstr.ERelevance.relevant)
                     fields
                 in
                 (* A record's projections are checked before S is declared, the first field first, and before the
                    constructors' ids. *)
                 match (fields, Sorts.is_sprop sort, is_recursive) with
                 | [], true, _ -> (None, [], ctys)
                 | _ :: _, false, false ->
                   (* Rocq gives eta to a primitive record outside SProp
                      only when it has a relevant field (or when universe
                      checking is off, which the import never does), and the
                      eliminator it builds from the projections of a
                      primitive record needs eta. A record outside SProp
                      whose fields are all SProp is therefore declared as a
                      non-primitive record: its projections and eliminator
                      are matches. *)
                   check_projection_ids n i (List.rev ids);
                   ( Some
                       (if has_relevant_field then Some [| default_proj_id |]
                        else None),
                     fields,
                     [ cty' ] )
                 | [], false, _ -> (None, [], ctys)
                 | _ :: _, true, false ->
                   if not has_relevant_field then begin
                     check_projection_ids n i (List.rev ids);
                     (Some (Some [| default_proj_id |]), fields, [ cty' ])
                   end
                   else (None, [], ctys)
                 | _ :: _, _, true -> (None, [], ctys))
        | _ -> (None, [], ctys)
      in
      (* The constructors' ids, after the field keys (which a refusal of the entry undoes with the rest). *)
      let cids = List.map (fun c -> name_for c i) cnames in
      let entry finite =
        {
          Entries.mind_entry_params = params;
          mind_entry_record = record;
          mind_entry_finite = finite;
          mind_entry_inds =
            [
              {
                mind_entry_typename = ind_name;
                mind_entry_arity = ty;
                mind_entry_consnames = cids;
                mind_entry_lc = ctys;
              };
            ];
          mind_entry_private = None;
          mind_entry_universes = Polymorphic_ind_entry univs;
          mind_entry_variance = None;
        }
      in
      let squashy = N.Map.get n !squash_info in
      let coq_squashes =
        if squashy.maybe_prop then coq_squashes graph (entry Finite) else false
      in
      (* Rocq's elimination check stays on unless Rocq would squash a type that Lean does not. *)
      let checked = squashy.lean_squashes || not coq_squashes in
      let mind =
        (* Rocq declares the eliminators of the type itself (their labels are among the eight of README, "Rocq
           ids", item 8), and no other scheme: [with_scheme_defaults] turns off the options that add some, and no
           [All] scheme is asked for. *)
        let act finite =
          with_scheme_defaults (fun () ->
              DeclareInd.declare_mutual_inductive_with_eliminations ~all_depth:0 (entry finite)
                (* the ubinders API is kind of shit here *)
                (UState.Polymorphic_entry UContext.empty, UnivNames.empty_binders)
                [])
        in
        (* The type is declared [BiFinite] when the kernel accepts that (a
           non-recursive type), else [Finite]. A critical exception, such as
           the [Control.Timeout] of the Lean Entry Timeout, is not a refusal
           of [BiFinite]: it ends the entry. *)
        let act () =
          try act BiFinite with e when CErrors.noncritical e -> act Finite
        in
        if checked then act () else with_unsafe_univs act ()
      in
      assert (
        squashy.lean_squashes
        || (Global.lookup_mind mind).mind_packets.(0).mind_squashed == None);
      (* Declare projections if the inductive is a record *)
      let () =
        match record with
        | Some ids ->
          let inhabitant_id = ind_name in
          let kind = Decls.StructureComponent in
          let proj_flags =
            List.map
              (fun _ ->
                {
                  Record.Data.pf_coercion = None;
                  pf_instance = None;
                  pf_canonical = false;
                })
              fields
          in
          let implfs = List.map (fun _ -> []) fields in
          let projs =
            RecordInternal.declare_projections (mind, 0) ~kind ~inhabitant_id
              proj_flags implfs
          in
          (* The kernel keeps no projections for a non-primitive record:
             register them as a structure, so that [to_constr] finds the
             projection constant of a Lean [Proj]. *)
          (match ids with
           | None ->
             RecordInternal.declare_structure_entry
               (Structures.Structure.make (Global.env ()) (mind, 0) projs)
           | Some _ -> ())
        | None -> ()
      in
      (mind, algs, ind_name, univs, squashy, if checked then Check_on else Check_off)
  in
  let () = record_squash n i ind_name (N.Map.get n !squash_info) check in

  (* add ind and ctors to [declared] *)
  let inst = { ref = GlobRef.IndRef (mind, 0); algs } in
  let () = add_declared n i inst in
  let () =
    CList.iteri
      (fun cnum cname ->
        add_declared cname i
          { ref = GlobRef.ConstructRef ((mind, 0), cnum + 1); algs })
      cnames
  in

  (* elim *)
  let make_scheme fam =
    let u =
      if fam = SchemeSProp then LSProp
      else
        let u =
          if lean_fancy_univs () then
            let u = DirPath.make [ Id.of_string "motive"; lean_id ] in
            Level.(make (UGlobal.make u "" 0))
          else UnivGen.fresh_level ()
        in
        Level u
    in
    let env = Environ.push_context ~strict:true univs (Global.env ()) in
    let env =
      match u with
      | LSProp -> env
      | Level u ->
        Environ.push_context_set ~strict:false (Univ.ContextSet.singleton u) env
    in
    let inst, uentry =
      let inst = UContext.instance univs in
      let csts = UContext.constraints univs in
      let { quals = qnames; univs = unames} = UContext.names univs in
      let uentry =
        match u with
        | LSProp -> UState.Polymorphic_entry univs
        | Level u ->
          UState.Polymorphic_entry
            (UContext.make
               {quals = qnames; univs = Array.append [| Name (Id.of_string "motive") |] unames}
               ( Instance.of_array
                   ([||], Array.append [| u |] (snd (Instance.to_array inst))),
                 csts ))
      in
      (inst, uentry)
    in
    (* lean 4 change: always dep? was not squashy.always_prop*)
    (lean_scheme env ~dep:true mind inst u, uentry)
  in
  let nrec = N.append n "rec" in
  let elims = if squashy.lean_squashes then [ SchemeSProp ] else [ SchemeType; SchemeSProp ] in

  (* A scheme is Lean's recursor [nrec] at instance [j]: its id is id(n.rec, j) (README, "Rocq ids", item 5). *)
  let declare_one_scheme sort =
    let j =
      if squashy.lean_squashes then i
      else if sort == SchemeType then 2 * i
      else (2 * i) + 1
    in
    let id = name_for nrec j in
    let body, uentry = make_scheme sort in
    let elim =
      quickdef ~name:id ~types:None
        ~univs:(uentry, UnivNames.empty_binders)
        body
      (* TODO implicits? *)
    in
    (* TODO AFAICT Lean reduces recursors eagerly, but ofc only when applied to a ctor
       Can we simulate that with strategy better than by leaving them at the default strat? *)
    let liftu l =
      let u =
        match Level.var_index l with
        | None -> Universe.make l (* Set *)
        | Some i -> Universe.make (Level.var (i + 1))
      in
      Some u
    in
    let algs =
      if sort = SchemeSProp then algs
      else List.map (UnivSubst.subst_univs_universe liftu) algs
    in
    let elim = { ref = elim; algs } in
    add_declared nrec j elim
  in
  (* A scheme refused in Error Mode Skip (its id taken, see [name_for]) is skipped with the refusal's message, which
     names the id and what holds it. *)
  let () =
    List.iter
      (fun x ->
        try declare_one_scheme x
        with e when CErrors.noncritical e && error_mode e = Skip ->
          Feedback.msg_info Pp.(str "Skipping scheme: " ++ CErrors.print e))
      elims
  in
  inst

(** Generate and add the squashy info *)
let squashify { name = n; params; ty; ctors; univs; _ } =
  let uconvP =
    (* NB: if univs = [] this is just instantiation 0 *)
    start_uconv univs ((1 lsl List.length univs) - 1)
  in
  let (env_paramsP, uconvP), paramsP = to_params uconvP params in
  let uconvP, tyP = to_constr env_paramsP ty uconvP in
  let envP =
    Environ.push_rel_context paramsP
      (Environ.set_universes uconvP.graph (Global.env ()))
  in
  let _, sortP = Reduction.dest_arity envP tyP in
  if not (Sorts.is_sprop sortP) then noprop
  else
    let uconvT = start_uconv univs 0 in
    let (env_paramsT, uconvT), paramsT = to_params uconvT params in
    let uconvT, tyT = to_constr env_paramsT ty uconvT in
    let envT =
      Environ.set_rel_context_val env_paramsT
        (Environ.set_universes uconvT.graph (Global.env ()))
    in
    let _, sortT = Reduction.dest_arity envT tyT in
    let always_prop = Sorts.is_sprop sortT in
    match ctors with
    | [] -> { maybe_prop = true; always_prop; lean_squashes = false; from_export = false }
    | _ :: _ :: _ -> { maybe_prop = true; always_prop; lean_squashes = true; from_export = false }
    | [ (_, ctor) ] ->
      let envT =
        Context.Rel.fold_outside Environ.push_rel_context_val paramsT
          ~init:
            (Environ.push_rel_context_val
               (LocalAssum
                  ( Context.make_annot (N.to_name n)
                      (Sorts.relevance_of_sort sortT),
                    Term.it_mkProd_or_LetIn tyT paramsT ))
               empty_env)
      in
      let uconvT, ctorT = to_constr envT ctor uconvT in
      let envT =
        Environ.set_rel_context_val envT
          (Environ.set_universes uconvT.graph (Global.env ()))
      in
      let args, out = Reduction.whd_decompose_prod envT ctorT in
      let forced =
        (* NB dest_prod returns [out] in whnf *)
        let _, outargs = Constr.decompose_app out in
        Array.fold_left
          (fun forced arg ->
            match Constr.kind arg with
            | Rel i -> Int.Set.add i forced
            | _ -> forced)
          Int.Set.empty outargs
      in
      let sigma = Evd.from_env envT in
      let nargs = List.length args in
      let lean_squashes, _, _ =
        Context.Rel.fold_outside
          (fun d (squashed, i, envT) ->
            let squashed =
              if squashed then true
              else if Int.Set.mem (nargs - i) forced then false
              else
                (* Lean's [elim_only_at_universe_zero] (src/kernel/inductive.cpp) squashes the type for any field
                   after the parameters whose type is not in Prop and is no argument of the result type. It exempts
                   no field whose type mentions the type: [K T] with [K : Prop -> Type] is such a field. *)
                let t = RelDecl.get_type d in
                not
                  (EConstr.ESorts.is_sprop sigma
                     (Retyping.get_sort_of envT sigma (EConstr.of_constr t)))
            in

            (squashed, i + 1, Environ.push_rel d envT))
          args ~init:(false, 0, envT)
      in
      (* TODO translate to use non recursively uniform params (fix extraction)*)
      { maybe_prop = true; always_prop; lean_squashes; from_export = false }

(* Whether Lean's own recursor lets the type eliminate only into Prop ([Some true]) or into any sort ([Some false]),
   as the export's recursor [n.rec] gives it: its first motive ranges over [Prop], or over a universe parameter of
   the recursor's own, which Lean's kernel adds to the type's. [None] when the export gives no such recursor (a text
   export, or an entry that holds none). A motive over another sort is refused: Lean's kernel makes no such
   recursor. *)
let export_squashes (ind : ind) =
  match List.find_opt (fun r -> N.equal r.rec_name (N.append ind.name "rec")) ind.recs with
  | None | Some { rec_motive = None; _ } -> None
  | Some { rec_motive = Some U.Prop; _ } -> Some true
  | Some { rec_motive = Some (U.UNamed u); _ } when not (List.exists (N.equal u) ind.univs) -> Some false
  | Some { rec_name; _ } ->
    CErrors.user_err
      Pp.(
        str "the first motive of the export's recursor " ++ N.pp rec_name
        ++ str " ranges over neither Prop nor a universe parameter of the recursor's own: " ++ N.pp ind.name
        ++ str " is refused")

let pp_elim_only_prop only_prop = Pp.str (if only_prop then "only into Prop" else "into any sort")

(* [squashify] computes Lean v4.34.0's rule ([elim_only_at_universe_zero]). Where the export gives Lean's own
   recursor of the type, the two must agree: a type on which they differ is refused, and the message names it. *)
let squashify ind =
  let s = squashify ind in
  let from_export =
    match export_squashes ind with
    | Some e when not (Bool.equal e s.lean_squashes) ->
      CErrors.user_err
        Pp.(
          str "the export's recursor of " ++ N.pp ind.name ++ str " lets it eliminate " ++ pp_elim_only_prop e
          ++ str ", but Lean v4.34.0's rule (elim_only_at_universe_zero) lets it eliminate "
          ++ pp_elim_only_prop s.lean_squashes ++ str ": " ++ N.pp ind.name ++ str " is refused")
    | Some _ -> true
    | None -> false
  in
  squash_info := N.Map.add ind.name { s with from_export } !squash_info

(* pairs of (name * number of univs) *)
let quots = [ ("", 1); ("mk", 1); ("lift", 2); ("ind", 1) ]

(* The Lean name of the quotient's entry [x] of [quots] for the quotient [q], and the constant registered for it at
   instance [i] ([Rocqlib.lib_ref]: a missing registration fails), the one lookup of [declare_quot] and [bindings]. *)
let quot_entry q x = if CString.is_empty x then q else N.append q x
let quot_ref lean i =
  Rocqlib.lib_ref ("lean." ^ N.to_lean_string lean ^ if i = 0 then "" else "_inst" ^ string_of_int i)

let declare_quot quot_name =
  let () =
    List.iter
      (fun (n, nunivs) ->
        let rec loop i =
          if i = 1 lsl nunivs then ()
          else
            let lean = quot_entry quot_name n in
            let ref = quot_ref lean i in
            let () = add_declared lean i { ref; algs = [] } in
            loop (i + 1)
        in
        loop 0)
      quots
  in
  Feedback.msg_info Pp.(str "quot registered")

let declare_quot quot_name =
  if Rocqlib.has_ref "lean.Quot" then declare_quot quot_name else raise MissingQuot

let { Goptions.get = just_parse } =
  Goptions.declare_bool_option_and_ref
    ~key:[ "Lean"; "Just"; "Parsing" ]
    ~value:false ()

(* with this off: best line 23000 in stdlib
   stack overflow

   update: got fixed by e9e637de26 (distinguish names foo.bar and foo_bar)
*)
let { Goptions.get = upfront_instances } =
  Goptions.declare_bool_option_and_ref
    ~key:[ "Lean"; "Upfront"; "Instantiation" ]
    ~value:false ()

let { Goptions.get = lazy_instances } =
  Goptions.declare_bool_option_and_ref
    ~key:[ "Lean"; "Lazy"; "Instantiation" ]
    ~value:false ()

let declare_instances act univs =
  let stop = if upfront_instances () then 1 lsl List.length univs else 1 in
  let rec loop i =
    if i = stop then ()
    else
      let () = act i in
      loop (i + 1)
  in
  if not (lazy_instances ()) then loop 0

let declare_def def =
  declare_instances (fun i -> ignore (declare_def def i)) def.univs

let declare_ax ax =
  declare_instances (fun i -> ignore (declare_ax ax i)) ax.univs

let declare_ind ind ~decided =
  let () = squashify ind in
  declare_instances (fun i -> ignore (declare_ind ind ~decided i)) ind.univs

let entry_name = function
| Quot name | Def { name } | Ax { name } | Ind { name } -> name

(* Whether [n] is bound by a row of the predeclared table that dispatches
   between two Rocq records ([get_predeclared_uint32], [get_predeclared_char]):
   on the legacy path, such an entry may legitimately be emitted twice, the
   second [#IND] flipping the dispatch to the other record, and it is declared
   again. Those rows apply on the legacy path only: on the new path a repeated
   [UInt32] or [Char] is a duplicate like any other entry. The answer comes
   from the rows alone: no registration is read, since which record the entry
   binds depends on its constructors, which [declare_ind] reads. *)
let is_predeclared_dispatch_name n =
  List.exists
    (function
      | (UInt32 | Char), _, _ -> true
      | (Eq | Nat | Nat_le | Or | And | Fin | BitVec), _, _ -> false)
    (get_predeclared_ind_any n 0)

(* Check (B) at save (README, "Rocq ids", item 9): the entry S.f is refused when the keys S holds ([held_keys]), from
   whatever library, key its field m by name and [nonproj_conflict] finds a conflict (a record at instance 0, or one
   the importer cannot decide). Without lazy mode, with S declared at instance 0, [name_for] has refused a record's
   entry already. So the instantiation mode changes no outcome, and no library that loads this module meets such an
   entry. *)
let check_saved_field name entry =
  match by_name_field name with
  | Some (ind, m, (dp, _)) -> (
    match nonproj_conflict ind name m entry with
    | Some kind -> CErrors.user_err (keys_conflict_msg ind.name ~replaced:(Lib.library_dp ()) ~holding:dp kind)
    | None -> ())
  | None -> ()

(* Duplicate entries can occur when lean4export is invoked with multiple
   roots that share a transitive dependency: the shared declaration is
   emitted once per root, and an export imported after another, in this module
   or in a loaded library, repeats the declarations they share. The guard skips
   such an entry (a marked one, outside lazy mode, only if the key conflict's
   test passes, below): declaring it again would overwrite the Lean->Rocq map
   (corrupting downstream references) or be refused, its id being taken. The
   import uses the constant of the library that declared it. *)
let add_entry entry =
  let name = entry_name entry in
  match N.Map.find_opt name !entries with
  | Some { lib; _ } when not (is_predeclared_dispatch_name name) ->
    (* A marked entry ([saved_entry.refused_at_save]) stands for the refusal of its declaration without lazy mode,
       where no entry was saved, so a later line of the name is declared and is refused there, by the key conflict's
       test when nothing before it fails. Outside lazy mode the guard runs that test first ([key_conflict_check] at
       instance 0, which an unmarked entry passes: [unmarked_at_0]). A lazy import keeps the skip; README,
       "Rocq ids", item 9 claims parity only for an import without lazy mode. *)
    if not (lazy_instances ()) then key_conflict_check name 0;
    Feedback.msg_warning
      Pp.(
        str "Skipping duplicate declaration for " ++ N.pp name
        ++
        if DirPath.equal lib (Lib.library_dp ()) then str " (already declared earlier in the export)."
        else str " (already declared in " ++ DirPath.print lib ++ str ").")
  | _ ->
    (* Whether the key conflict refuses the entry here ([key_conflict_check]'s test at instance 0, before it is saved),
       as it refuses its declaration without lazy mode. *)
    let refused_at_save = Option.has_some (key_conflict_refusal name 0) in
    let decided =
      match entry with
      | Quot quot_name ->
        declare_quot quot_name;
        None
      | Def def ->
        declare_def def;
        None
      | Ax ax ->
        declare_ax ax;
        None
      | Ind ind ->
        let decided = Option.map (decide_keys_now ind) (record_fields ind) in
        declare_ind ind ~decided;
        decided
    in
    check_saved_field name entry;
    entries :=
      N.Map.add name { entry; path = !current_path; lib = Lib.library_dp (); decided; refused_at_save } !entries

let rec is_arity = function
  | Sort _ -> true
  | Pi (_, _, _, b) -> is_arity b
  | _ -> false

let { Goptions.get = print_squashes } =
  Goptions.declare_bool_option_and_ref
    ~key:[ "Lean"; "Print"; "Squash"; "Info" ]
    ~value:false ()

type parser_state =
  | OldParser of LeanParse.parsing_state
  | NdjsonParser of LeanParseNdjson.parsing_state

type input_state = {
  pstate : parser_state;
  skips : int;
}

let pp_parser_state = function
  | OldParser state -> LeanParse.pp_state state
  | NdjsonParser state -> LeanParseNdjson.pp_state state

let finish state =
  let max_univs, cnt =
    N.Map.fold
      (fun _ { entry; _ } (m, cnt) ->
        match entry with
        | Ax { univs } | Def { univs } | Ind { univs } ->
          let l = List.length univs in
          (max m l, cnt + (1 lsl l))
        | Quot _ -> (max m 1, cnt + 2))
      !entries (0, 0)
  in
  let nonarities =
    N.Map.fold
      (fun _ { entry; _ } cnt ->
        match entry with
        | Ax _ | Def _ | Quot _ -> cnt
        | Ind ind -> if is_arity ind.ty then cnt else cnt + 1)
      !entries 0
  in
  let squashes =
    if not (print_squashes ()) then Pp.mt ()
    else
      N.Map.fold
        (fun n s pp -> Pp.(pp ++ fnl () ++ N.pp n ++ spc () ++ pp_squashy s))
        !squash_info
        Pp.(mt ())
  in
  Feedback.msg_info
    Pp.(
      fnl () ++ fnl () ++ str "Done!" ++ fnl () ++ str "- "
      ++ int (N.Map.cardinal !entries)
      ++ str " entries (" ++ int cnt ++ str " possible instances)"
      ++ (if N.Map.exists (fun _ { entry; _ } -> match entry with Quot _ -> true | _ -> false) !entries then
            str " (including quot)."
          else str ".")
      ++ fnl () ++
      pp_parser_state state.pstate ++
      (if state.skips > 0 then str "Skipped " ++ int state.skips ++ fnl ()
       else mt ())
      ++ str "Max universe instance length "
      ++ int max_univs ++ str "." ++ fnl () ++ int nonarities
      ++ str " inductives have non syntactically arity types."
      ++ squashes)

let prtime t0 t1 =
  let diff = System.time_difference t0 t1 in
  if diff > 1.0 then
    Feedback.msg_info
      Pp.(
        str "line " ++ int !lcnt ++ str " took "
        ++ System.fmt_time_difference t0 t1)

let timeout = ref None

let () =
  Goptions.declare_int_option
    {
      optdepr = None;
      optstage = Interp;
      optkey = [ "Lean"; "Line"; "Timeout" ];
      optread = (fun () -> !timeout);
      optwrite = (fun x -> timeout := x);
    }

exception TimedOut

(* Lean Entry Timeout: how many seconds declaring one entry may take, unset by
   default. An entry still being declared then is refused with
   [EntryTimedOut]. *)
let entry_timeout = ref None

let () =
  LeanNatTransport.declare_positive_int_option
    ~key:[ "Lean"; "Entry"; "Timeout" ] ~unit:"seconds" entry_timeout

(* Lean Entry Memory Limit: by how many GiB declaring one entry may grow the
   major heap above its size at the entry's start, unset by default. An entry
   that grows it more is stopped and refused with [EntryMemoryLimit] (see
   [watching_memory]). *)
let entry_memory_limit = ref None

let () =
  LeanNatTransport.declare_positive_int_option
    ~key:[ "Lean"; "Entry"; "Memory"; "Limit" ] ~unit:"GiB" entry_memory_limit

(* The refusals of an entry stopped by a limit: the limit, and the size of the
   major heap at the entry's start, in MiB. *)
exception EntryTimedOut of int * int
exception EntryMemoryLimit of int * int

let () =
  let heap_at_start mib = Pp.(str "; major heap at the entry's start: " ++ int mib ++ str " MiB") in
  CErrors.register_handler (function
    | EntryTimedOut (n, mib) ->
      Some Pp.(str "Timed out after " ++ int n ++ str " s (Lean Entry Timeout)" ++ heap_at_start mib)
    | EntryMemoryLimit (n, mib) ->
      Some
        Pp.(
          str "Memory limit of " ++ int n ++ str " GiB reached (Lean Entry Memory Limit)"
          ++ heap_at_start mib)
    | _ -> None)

(* The size of the major heap, in words. *)
let heap_words () = (Gc.quick_stat ()).Gc.heap_words

let words_per_mib = (1 lsl 20) / (Sys.word_size / 8)

(* [n] GiB in words, or [max_int] when that does not fit an [int]. *)
let gib_words n =
  let per_gib = 1024 * words_per_mib in
  if n > max_int / per_gib then max_int else n * per_gib

(* What [watching_memory] found while an entry was being declared. *)
type memory_watch = {
  mutable stopped_at : float option;
      (** when the heap was first found over the limit, in wall-clock seconds *)
  mutable raised : bool;  (** whether [watching_memory] raised [Sys.Break] *)
}

(* How often OCaml's memory profiler samples the allocations of an entry under
   a memory limit: once per about 800 KB allocated. *)
let memory_sampling_rate = 1e-5

(* A removed alarm: the value of a watch's alarm until the watch creates its
   own, so that storing that alarm allocates nothing (see [watching_memory]). *)
let no_alarm =
  let alarm = Gc.create_alarm ignore in
  Gc.delete_alarm alarm;
  alarm

(* [watching_memory ~limit ~start w f x] computes [f x], the declaration of an
   entry with a starting major heap of [start] words. It stops the entry
   once the heap has grown by more than [limit] words.

   The watch measures the net growth of the major heap, which the whole
   process shares, at the ends of major collections: a GC alarm, run at the
   end of each one, reads the heap's size. Once that has grown past the limit,
   the alarm records the time in [w.stopped_at] and does nothing else: it
   allocates nothing after that record and raises nothing. The entry stops at
   the next sampled allocation of its own thread (below), so it can pass its
   limit by what the heap grows until the next collection ends and then until
   that sample; no fixed bound holds.

   The entry is stopped with [Sys.Break], which [CErrors.noncritical] does not
   cover, so no [with e when CErrors.noncritical e] handler between the kernel
   and [do_input] swallows it. Rocq's own interrupt flag, [Control.interrupt],
   was not enough on Rocq 07e45e36 and OCaml 4.14.2. In one trial, an alarm set
   the flag when RLI434.boundedVal._proof_1 in dumps/lean434/memory_twice.ndjson
   grew the heap by 1 GiB, 5.0 s into the entry. The reduction in this case
   did not poll the flag. The entry ran to its 30 s timeout with 8151 MiB of
   heap growth and the flag still set.

   An allocation callback of OCaml's memory profiler, [Gc.Memprof], raises
   [Sys.Break] instead. After the mark, each sampled allocation of the
   declaring thread raises it until [f x] ends.
   Allocations of other threads are never interrupted, and [Control.interrupt]
   is neither set nor cleared. On the same toolchain, a 1 GiB limit stopped
   both proofs in the fixture. The first stopped in the same millisecond as
   the mark (4.968 s into the entry, heap 1344 MiB from 108 MiB). In a trial
   with a second thread allocating throughout, that thread was not interrupted.

   The importer never takes over or stops a profiler it did not start.
   If one is already active, or if [Gc.Memprof.start] fails for another
   reason, the importer refuses the entry before declaring it.

   The watch allocates everything it needs before it acquires the alarm and
   then the profiler, and one release covers every exit, an exception during
   that startup included. The release first disables both callbacks, then
   removes the alarm, then stops the profiler if this watch started it, so the
   alarm is gone even if stopping the profiler raises. The
   alarm is stored over [no_alarm] and the profiler marked as started right
   after each call returns, with no allocation in between, so no asynchronous
   exception can arrive between acquiring either and the release knowing of
   it. *)
let watching_memory ~limit ~start w f x =
  let owner = Thread.id (Thread.self ()) in
  let active = ref true in
  let alarm = ref no_alarm in
  let profiling = ref false in
  let check_heap () =
    if !active && Option.is_empty w.stopped_at && heap_words () - start > limit then
      w.stopped_at <- Some (Unix.gettimeofday ())
  in
  let stop _ =
    if !active && Option.has_some w.stopped_at && Thread.id (Thread.self ()) = owner then begin
      w.raised <- true;
      raise Sys.Break
    end
    else None
  in
  let tracker = { Gc.Memprof.null_tracker with Gc.Memprof.alloc_minor = stop; alloc_major = stop } in
  let release () =
    active := false;
    Gc.delete_alarm !alarm;
    if !profiling then begin
      profiling := false;
      Gc.Memprof.stop ()
    end
  in
  let watch () =
    alarm := Gc.create_alarm check_heap;
    (match ignore (Gc.Memprof.start ~sampling_rate:memory_sampling_rate ~callstack_size:0 tracker) with
    | () -> profiling := true
    | exception Failure msg ->
      CErrors.user_err
        Pp.(
          str "Lean Entry Memory Limit cannot watch this entry, which is not declared: OCaml's memory profiler (Gc.Memprof) did not start ("
          ++ str msg ++ str ")."));
    f x
  in
  match watch () with
  | v ->
    release ();
    v
  | exception e ->
    release ();
    Exninfo.iraise (Exninfo.capture e)

(* [in_time ~start_mib n f x] computes [f x] under the Lean Entry Timeout of
   [n] s; [start_mib] is the size of the major heap at the entry's start, in
   MiB, for the refusal. *)
let in_time ~start_mib n f x =
  match Control.timeout (float_of_int n) f x with
  | Ok v -> v
  | Error info -> Exninfo.iraise (EntryTimedOut (n, start_mib), info)

(* Keep an observed outer [Control.Timeout] or [Sys.Break] not raised by
   the watch. If asynchronous exceptions replace each other during unwinding,
   only the surviving exception is visible here. A [Sys.Break] from the
   watch does not show whether an independent interrupt also occurred. *)
let add_entry_limited entry =
  match (!entry_timeout, !entry_memory_limit) with
  | None, None -> add_entry entry
  | Some n, None -> in_time ~start_mib:(heap_words () / words_per_mib) n add_entry entry
  | timeout, Some gib ->
    let start = heap_words () in
    let start_mib = start / words_per_mib in
    let t0 = Unix.gettimeofday () in
    let w = { stopped_at = None; raised = false } in
    let watched = watching_memory ~limit:(gib_words gib) ~start w add_entry in
    let scoped_timer = ref None in
    let remaining () = (Unix.getitimer Unix.ITIMER_REAL).it_value in
    let declare () =
      match timeout with
      | None -> watched entry
      | Some n when Sys.os_type = "Unix" || Sys.os_type = "Cygwin" ->
        let before = Unix.gettimeofday () in
        let outer = remaining () in
        (* [Control.unix_timeout] leaves an earlier timer in place. Compare
           a lower bound on its deadline with an upper bound on the deadline
           inside the scope. If they overlap, do not infer timer ownership. *)
        in_time ~start_mib n
          (fun entry ->
            let left = remaining () in
            let deadline = Unix.gettimeofday () +. left in
            scoped_timer := Some (deadline, outer = 0. || deadline < before +. outer);
            watched entry)
          entry
      | Some n -> in_time ~start_mib n watched entry
    in
    (* The watch ends before [Control.timeout] restores a timer it replaced. *)
    let memory_limit_reached info = Exninfo.iraise (EntryMemoryLimit (gib, start_mib), info) in
    (match declare () with
    | () ->
      (* The limit was passed, but the entry ended before a sample stopped it. *)
      if Option.has_some w.stopped_at then memory_limit_reached Exninfo.null
    | exception e ->
      let ((e, info) as exn) = Exninfo.capture e in
      let deadline_passed at n =
        match !scoped_timer with
        | Some (deadline, _) -> at >= deadline
        | None -> at >= t0 +. float_of_int n
      in
      (match (w.stopped_at, e) with
      | None, _ -> Exninfo.iraise exn
      | Some at, EntryTimedOut (n, _) when deadline_passed at n -> Exninfo.iraise exn
      | Some _, Control.Timeout -> Exninfo.iraise exn
      | Some _, Sys.Break when not w.raised -> Exninfo.iraise exn
      | Some at, Sys.Break ->
        (* An allocation callback can replace an entry timeout with its break.
           Infer the earlier time limit only for a known entry timer. *)
        (match (timeout, !scoped_timer) with
        | Some n, Some (deadline, true) when at >= deadline ->
          Exninfo.iraise (EntryTimedOut (n, start_mib), info)
        | _ -> memory_limit_reached info)
      | Some _, _ -> memory_limit_reached info))

(* The line [l] of an export read by the parser of its format: the parser's next state and what the line gives. A
   declaration line is announced ([line N: NAME]) unless [~announce:false] (the parse-only pass, [run_pass]). *)
let parse_line ?announce ~lcnt pstate l =
  match pstate with
  | OldParser ps ->
    let ps, action = LeanParse.do_line ?announce ~lcnt ps l in
    (OldParser ps, action)
  | NdjsonParser ps ->
    let ps, action = LeanParseNdjson.do_line ?announce ~lcnt ps l in
    (NdjsonParser ps, action)

(* Parse the line [l]: for its metadata, names, levels and expressions only
   when [prefix], a line before the first line to import (see [import]); the
   old text format reads nothing from such a line. *)
let do_line ~prefix state l =
  let do_line () =
    match state.pstate with
    | OldParser _ when prefix -> (state, None)
    | NdjsonParser pstate when prefix ->
      ({ state with pstate = NdjsonParser (LeanParseNdjson.do_prefix_line pstate ~lcnt:!lcnt l) }, None)
    | pstate ->
      let pstate, oentry = parse_line ~lcnt:!lcnt pstate l in
      ({ state with pstate }, oentry)
  in
  match !timeout with
  | None -> do_line ()
  | Some t ->
    (match Control.timeout (float_of_int t) do_line () with
    | Ok v -> v
    | Error info -> Exninfo.iraise (TimedOut, info))

let do_line ~prefix state l =
  let t0 = System.get_time () in
  match do_line ~prefix state l with
  | state ->
    let t1 = System.get_time () in
    prtime t0 t1;
    state
  | exception e ->
    let e = Exninfo.capture e in
    (if fst e <> TimedOut then
       let t1 = System.get_time () in
       prtime t0 t1);
    Exninfo.iraise e

let before_from = function None -> false | Some from -> !lcnt < from
let freeze () = (Lib.Interp.freeze (), Summary.Interp.freeze_summaries ())

let unfreeze (lib, sum) =
  Lib.Interp.unfreeze lib;
  Summary.Interp.unfreeze_summaries sum

(* The refusal of the current line [l]: [name] is what the line declares, [e]
   why it is refused. *)
let refusal ~name l e =
  Pp.(
    str "Error at line " ++ int !lcnt ++ str " (for " ++ name ++ str ")"
    ++ str (": " ^ l)
    ++ fnl () ++ CErrors.iprint e)

(* The name of a refused line that declares no entry the parser read. *)
let line_name () = Pp.(str "line-" ++ int !lcnt)

(* Whether failing to parse a line refuses it. The Lean Line Timeout's
   [TimedOut] and the asynchronous exceptions (an outer [Timeout], an
   interrupt) end the import instead. *)
let refuses_line = function
  | TimedOut -> false
  | e -> not (CErrors.is_async e)

let rec do_input state ~from ~until ch =
  if until = Some !lcnt then begin
    close_in ch;
    finish state;
    state
  end
  else
    match input_line ch with
    | exception End_of_file ->
      close_in ch;
      finish state;
      if not (until = None) then CErrors.user_err Pp.(str "unexpected EOF!");
      state
    | l ->
      (match do_line ~prefix:(before_from from) state l with
      | exception LeanParseNdjson.Refused { state = pstate; entry; error } ->
        let name = match entry with Some n -> N.pp n | None -> line_name () in
        refuse { state with pstate = NdjsonParser pstate } ~from ~until ch
          (fst error) (refusal ~name l error)
      | exception LeanParse.Refused { state = pstate; error } ->
        refuse { state with pstate = OldParser pstate } ~from ~until ch
          (fst error) (refusal ~name:(line_name ()) l error)
      | exception e when refuses_line e ->
        let e = Exninfo.capture e in
        refuse state ~from ~until ch (fst e) (refusal ~name:(line_name ()) l e)
      | state, oentry ->
        (match (just_parse (), oentry) with
        | true, _ | false, None ->
          incr lcnt;
          do_input state ~from ~until ch
        | false, Some (Nota _) ->
          (* notations not yet implemented *)
          incr lcnt;
          do_input state ~from ~until ch
        | false, Some (Entry entry) ->
          (* The path (with the Lean version) the export's metadata gave before
             its first entry. *)
          current_path :=
            (match state.pstate with
            | OldParser _ -> LeanParseNdjson.Legacy
            | NdjsonParser pstate -> LeanParseNdjson.path pstate);
          (* freeze is actually pretty costly, so make sure we don't run it for non sideffect lines. *)
          let st = freeze () in
          let started = Unix.gettimeofday () in
          (match add_entry_limited entry with
          | () ->
            incr lcnt;
            do_input state ~from ~until ch
          | exception e ->
            (* Every exception refuses the entry, an asynchronous one too: the
               Lean Entry Timeout reaches here as [EntryTimedOut], the Lean
               Entry Memory Limit as [EntryMemoryLimit], and an outer
               [Timeout] or an interrupt that fires while the entry is being
               declared refuses it like any other error (see Lean Error Mode
               in README.md). *)
            let e = Exninfo.capture e in
            let stopped = Unix.gettimeofday () in
            let msg = refusal ~name:(N.pp (entry_name entry)) l e in
            unfreeze st;
            (* without this unfreeze, the global state.declared and the
               global env are out of sync *)
            (* An entry stopped by a limit can leave a large heap: compact it
               now that the entry's state is undone, so that the space it held
               is given back before the next entry. The two lines around the
               compaction give the time from the entry's start to its stop and
               the time of the compaction, which comes after the stop.
               They read "line N: NAME, MSG": the ", ", not [line_msg]'s ": ",
               keeps them apart from the transport pass's lines about the
               entry, "line N: NAME: MSG". *)
            (match fst e with
            | EntryTimedOut _ | EntryMemoryLimit _ ->
              let stop_line msg =
                Feedback.msg_info
                  Pp.(str "line " ++ int !lcnt ++ str ": " ++ N.pp (entry_name entry) ++ str ", " ++ msg)
              in
              let seconds t = Pp.str (Printf.sprintf "%.3f" t) in
              let heap = heap_words () / words_per_mib in
              stop_line
                Pp.(
                  str "stopped " ++ seconds (stopped -. started) ++ str " s after it started; heap " ++ int heap
                  ++ str " MiB");
              let before = Unix.gettimeofday () in
              Gc.compact ();
              stop_line
                Pp.(
                  str "heap compacted in " ++ seconds (Unix.gettimeofday () -. before) ++ str " s, to "
                  ++ int (heap_words () / words_per_mib) ++ str " MiB")
            | _ -> ());
            refuse state ~from ~until ch (fst e) msg)))

(* The Error Mode's answer to the refusal [msg] of the current line, refused
   because of [exn]. *)
and refuse state ~from ~until ch exn msg =
  match error_mode exn with
  | Skip ->
    Feedback.msg_info Pp.(str "Skipping: " ++ msg);
    incr lcnt;
    do_input { state with skips = state.skips + 1 } ~from ~until ch
  | Stop ->
    close_in ch;
    finish state;
    Feedback.msg_info msg;
    state
  | Fail ->
    close_in ch;
    finish state;
    CErrors.user_err msg

(* The text parser's state of each text export imported in this module or in a loaded library, by the digest of
   the file's content ([Digest.file]): a range import continues the earlier ranges of the same file, and a library
   loaded in between that imported other text exports does not replace it. Saved and merged like the other maps
   (see [merge]). *)
let text_states : LeanParse.parsing_state CString.Map.t ref = Summary.ref ~name:"lean-text-states" CString.Map.empty

(* The first line of the file [f] that is not blank. *)
let first_non_empty_line f =
  let rec first ch =
    match input_line ch with l -> if String.trim l = "" then first ch else Some l | exception End_of_file -> None
  in
  LeanParseShared.with_channel (open_in f) first

(* Whether [f] is an NDJSON export (else a text export), as its first line that is not blank tells. *)
let is_ndjson f = match first_non_empty_line f with Some l -> LeanParseNdjson.is_ndjson_line l | None -> false

(* The state the pass starts from: a fresh state of the file's format. [Lean Ids Pass] starts from it too. *)
let ids_pass_start f =
  if is_ndjson f then NdjsonParser LeanParseNdjson.empty_state else OldParser LeanParse.empty_state

(* The parse-only pass of an export (README, "Rocq ids", item 9): the number of lines of [f] and its entries in
   order, each with what the pass keeps of it ([pass_entry_of]). It reads every line of the file with the
   importer's own parsers ([parse_line]), from [start], printing nothing ([~announce:false]); a line it cannot
   parse it skips, going on with the state the refusal carries, as the import does ([do_input]). It counts its own
   lines, writes no global state and declares and resolves nothing. *)
let run_pass start f =
  let read state lcnt l =
    match parse_line ~announce:false ~lcnt state l with
    | r -> r
    | exception LeanParseNdjson.Refused { state = ps; _ } -> (NdjsonParser ps, None)
    | exception LeanParse.Refused { state = ps; _ } -> (OldParser ps, None)
    | exception e when refuses_line e -> (state, None)
  in
  let rec go ch state lcnt acc =
    match input_line ch with
    | exception End_of_file -> (lcnt - 1, List.rev acc)
    | l ->
      let state, action = read state lcnt l in
      let acc =
        match action with Some (Entry e) -> (entry_name e, pass_entry_of e) :: acc | Some (Nota _) | None -> acc
      in
      go ch state (lcnt + 1) acc
  in
  LeanParseShared.with_channel (open_in f) (fun ch -> go ch start 1 [])

(* The pass's result for each export of the session, by the MD5 digest of its content: a function of the file's
   bytes alone, so not a [Summary.ref] and not saved. *)
let pass_cache : (Digest.t, N.Set.t) Hashtbl.t = Hashtbl.create 17

(* The digest of [f] and the pass's result for it, from the cache or by the pass on the whole file. *)
let ids_pass f =
  let digest = Digest.file f in
  match Hashtbl.find_opt pass_cache digest with
  | Some nonproj -> (digest, nonproj)
  | None ->
    let _, entries = run_pass (ids_pass_start f) f in
    let nonproj = nonproj_of (pass_by_name entries) in
    Hashtbl.add pass_cache digest nonproj;
    (digest, nonproj)

(* The importer's own warning category, and the warning of a conflict met when a library is loaded. *)
let import_category = CWarnings.create_category ~name:"lean-import" ()
let warn_conflict = CWarnings.create ~name:"lean-import-conflict" ~category:import_category (fun msg -> msg)

(* The module of a constant, inductive type or constructor. *)
let modpath_of_ref = function
  | GlobRef.ConstRef c -> Constant.modpath c
  | GlobRef.IndRef ind -> Ind.modpath ind
  | GlobRef.ConstructRef c -> Construct.modpath c
  | GlobRef.VarRef _ -> Lib.current_mp ()

(* The library of a constant, inductive type or constructor. *)
let origin_of_ref r = ModPath.dp (modpath_of_ref r)

(* The library of the predeclared constants and of the import's helpers. *)
let lean_lib = Libnames.dirpath_of_string "LeanImport.Lean"

(* Whether [r] belongs to the importer's own libraries ([lean_lib] and the rest of LeanImport): a predeclared or
   helper object the import binds, which keeps its library name, no id of the function (README, "Rocq ids"). *)
let in_lean_import r = Libnames.is_dirpath_prefix_of (Libnames.pop_dirpath lean_lib) (origin_of_ref r)

(* The libraries in the transitive closure of the dependencies of the loaded library [l].
   [Safe_typing.deps_of_library] lists only the roots of l's dependencies (a library is no root once a later one
   depends on it: safe_typing.ml:689-692, 1716-1720; library.ml:747-755), so the closure walks each root's own
   list. Every dependency of a library whose leaves load is already loaded, and [Library.library_compiled] reads
   it (library.ml:142-144: the library is registered in the synterp phase before its leaves replay in the
   interp phase). Memoized for [l] and the digest [digests] gives it ([Library.content_digests], which covers its
   dependencies, transitively), so a closure is not reused after a backtrack past [Require l] and a rebuilt
   l.vo. Only the warnings and the instance records depend on it ([merge]): the merged values, the key records
   and the refusals do not. *)
let closure_memo : (Digest.t * DirPath.Set.t) DirPath.Map.t ref = ref DirPath.Map.empty

let rec closure digests l =
  let digest = digests l in
  match (digest, DirPath.Map.find_opt l !closure_memo) with
  | Some d, Some (d0, s) when Digest.equal d d0 -> s
  | _ ->
    let roots = Array.map fst (Safe_typing.deps_of_library (Library.library_compiled l)) in
    let s =
      Array.fold_left (fun s d -> DirPath.Set.union (DirPath.Set.add d s) (closure digests d)) DirPath.Set.empty roots
    in
    Option.iter (fun d -> closure_memo := DirPath.Map.add l (d, s) !closure_memo) digest;
    s

(* The importer's saved maps, as a leaf holds them ([lean_obj]). *)
type maps = {
  m_text_states : LeanParse.parsing_state CString.Map.t;
  m_sets : Level.t Int.Map.t;
  m_declared : instantiation Int.Map.t N.Map.t;
  m_entries : saved_entry N.Map.t;
  m_squash_info : squashy N.Map.t;
  m_heights : int N.Map.t;
  m_field_keys : (origin * key array) N.Map.t;
  m_key_conflicts : key_conflict N.Map.t;
  m_instance_conflicts : (GlobRef.t * GlobRef.t) Int.Map.t N.Map.t;
}

let empty_maps =
  {
    m_text_states = CString.Map.empty;
    m_sets = Int.Map.empty;
    m_declared = N.Map.empty;
    m_entries = N.Map.empty;
    m_squash_info = N.Map.empty;
    m_heights = N.Map.empty;
    m_field_keys = N.Map.empty;
    m_key_conflicts = N.Map.empty;
    m_instance_conflicts = N.Map.empty;
  }

let current_maps () =
  {
    m_text_states = !text_states;
    m_sets = !sets;
    m_declared = !declared;
    m_entries = !entries;
    m_squash_info = !squash_info;
    m_heights = !height_cache;
    m_field_keys = !field_keys;
    m_key_conflicts = !key_conflicts;
    m_instance_conflicts = !instance_conflicts;
  }

(* The saved maps as the current library's previous leaf left them: [import] takes them after it adds the leaf,
   whose merge rebuilt the maps, so that later writes share their structure, and the next leaf holds the bindings
   that differ from these ([leaf_maps]). Empty at the start of a library, after the load of another library
   ([merge]) and at a module's first import ([import]): the next leaf then holds every binding. A [Summary.ref],
   restored with the maps. *)
let last_leaf = Summary.ref ~name:"lean-last-leaf" empty_maps

(* The module path of the current library's previous leaf. *)
let last_leaf_mp : ModPath.t option ref = Summary.ref ~name:"lean-last-leaf-mp" None

(* A leaf: the library that wrote it, and the bindings of the maps that changed since that library's previous
   leaf, or all of them ([last_leaf]). *)
type leaf = { lib : origin; maps : maps }

let names_of_keys keys =
  Array.fold_left (fun s -> function ByName sf -> N.Set.add sf s | ByIndex -> s) N.Set.empty keys

(* The union of two maps of Lean names, [f] giving the value of a name both hold. *)
let union_n f a b = N.Map.union (fun k x y -> Some (f k x y)) a b

(* The key conflict record [head] with the names of [other] joined in. *)
let join_conflict head other = { head with names = N.Set.union other.names head.names }

(* The test of a conflict met loading the library [l]: whether [l] saw, transitively, the library [d] of the value
   it replaces: [l] is [d] or the current unit (its own leaves: [cache], [End M]), or [d] is in the closure of
   [l]'s dependencies ([closure]). *)
let saw_of l =
  let digests = lazy (Library.content_digests ()) in
  fun d ->
    DirPath.equal l d || DirPath.equal l (Lib.library_dp ()) || DirPath.Set.mem d (closure (Lazy.force digests) l)

(* [declared] merged with the [declared] of a leaf of the library [l]: the leaf's constant of (n, i) replaces the one
   there, and a different one, when [l] never saw the replaced one's library, is recorded in [instance_conflicts]
   and warned. *)
let merge_declared ~l ~saw incoming =
  declared :=
    union_n
      (fun n a b ->
        Int.Map.union
          (fun i x y ->
            (if not (GlobRef.CanOrd.equal x.ref y.ref) then
               let lx = origin_of_ref x.ref in
               if not (saw lx) then begin
                 instance_conflicts :=
                   N.Map.update n
                     (fun r -> Some (Int.Map.add i (x.ref, y.ref) (Option.default Int.Map.empty r)))
                     !instance_conflicts;
                 warn_conflict
                   Pp.(
                     str "Lean name " ++ N.pp n ++ str " at instance " ++ int i ++ str ": " ++ pr_path_of_ref x.ref
                     ++ str " (" ++ DirPath.print lx ++ str ") is replaced by " ++ pr_path_of_ref y.ref ++ str " ("
                     ++ DirPath.print l ++ str "); the two libraries never loaded each other")
               end);
            Some y)
          a b)
      !declared incoming

(* The recorder of the key conflicts of one merge, loading the library [l]: [key_conflict s ~replaced ~holding ~names
   ~kind ~warn] records in [key_conflicts] that the keys of S conflict, between the libraries [replaced] and
   [holding] (the first pair this merge meets for S, with its [kind]), on the names S.f [names] and those S's record
   already holds (each of them refused later, [key_conflict_check], but at instance 0 when its saved entry is not
   marked, [exempt]); and it warns when [warn], once per S. *)
let key_conflict_recorder l =
  let recorded = ref N.Set.empty in
  fun s ~replaced ~holding ~names ~kind ~warn ->
    let c = { replaced; holding; names; kind } in
    let c =
      match N.Map.find_opt s !key_conflicts with
      | Some c0 -> if N.Set.mem s !recorded then join_conflict c0 c else join_conflict c c0
      | None -> c
    in
    key_conflicts := N.Map.add s c !key_conflicts;
    if warn && not (N.Set.mem s !recorded) then begin
      let conflict =
        match kind with
        | Fixed_keys ->
          Pp.(
            str "the field keys of " ++ N.pp s ++ str " from " ++ DirPath.print replaced ++ str " and from "
            ++ DirPath.print holding ++ str " differ")
        | Decided_keys ->
          Pp.(
            str "the field keys of " ++ N.pp s ++ str " decided in " ++ DirPath.print replaced ++ str " and in "
            ++ DirPath.print holding ++ str " differ")
        | Nonproj_entry _ | Undecided_record _ -> keys_conflict_msg s ~replaced ~holding kind
      in
      warn_conflict
        Pp.(
          conflict ++ str " ("
          ++ prlist_with_sep (fun () -> str ", ") N.pp (N.Set.elements names)
          ++ str "), met loading " ++ DirPath.print l ++ str "; " ++ DirPath.print holding
          ++ str "'s hold; the two libraries never loaded each other")
    end;
    recorded := N.Set.add s !recorded

(* Two keys of S met by a merge: those of the library [dp0] replaced by the different ones of the library [dp], a
   key conflict of kind [kind] on the names either keys by name, warned when the leaf's library never saw [dp0]. *)
let record_differing_keys ~saw ~key_conflict ~kind s (dp0, keys0) (dp, keys) =
  key_conflict s ~replaced:dp0 ~holding:dp
    ~names:(N.Set.union (names_of_keys keys0) (names_of_keys keys))
    ~kind ~warn:(not (saw dp0))

(* [field_keys] merged with the [field_keys] of a leaf: the leaf's keys of S replace those there, and different
   keys are a key conflict ([record_differing_keys]). *)
let merge_field_keys ~saw ~key_conflict incoming =
  N.Map.iter
    (fun s (dp, keys) ->
      match N.Map.find_opt s !field_keys with
      | Some (_, keys0) when keys0 = keys -> ()
      | Some old ->
        record_differing_keys ~saw ~key_conflict ~kind:Fixed_keys s old (dp, keys);
        set_keys s dp keys
      | None -> set_keys s dp keys)
    incoming

(* Check (B), after a merge: the keys it changed (those of [field_keys], and those of the saved entries of the types
   no library declared yet) against the merged entries, the entries it changed against the keys the state holds
   ([by_name_field]). A hit, an entry S.f of one library and S's field keyed by name by another, is a key conflict
   of the kind [nonproj_conflict] gives, the test of [check_saved_field]. *)
let check_b ~saw ~key_conflict ~changed_keys ~changed_entries =
  let conflict (ind : ind) m sf (e : saved_entry) (dp, keys) ~warn =
    if not (DirPath.equal e.lib dp) then
      Option.iter
        (fun kind ->
          key_conflict ind.name ~replaced:e.lib ~holding:dp ~names:(N.Set.add sf (names_of_keys keys)) ~kind ~warn)
        (nonproj_conflict ind sf m e.entry)
  in
  let check_keys s ((_, keys) as held) =
    match N.Map.find_opt s !entries with
    | Some { entry = Ind ind; _ } ->
      Array.iteri
        (fun m -> function
          | ByName sf ->
            Option.iter
              (fun (e : saved_entry) -> conflict ind m sf e held ~warn:(not (saw e.lib)))
              (N.Map.find_opt sf !entries)
          | ByIndex -> ())
        keys
    | Some _ | None -> () (* keys come only with S's saved inductive entry *)
  in
  N.Map.iter check_keys changed_keys;
  N.Map.iter
    (fun s (e : saved_entry) ->
      match e.decided with
      | Some keys when not (N.Map.mem s !field_keys) -> check_keys s (e.lib, keys)
      | Some _ | None -> ())
    changed_entries;
  N.Map.iter
    (fun sf (e : saved_entry) ->
      match by_name_field sf with
      | Some (ind, m, ((dp, _) as held)) -> conflict ind m sf e held ~warn:(not (saw dp))
      | None -> ())
    changed_entries

(* Merge a leaf into the importer's state (README, "Rocq ids", item 9): every map key by key, a value of the leaf
   replacing the one there. Rocq loads a library after its dependencies, so a library's own values replace theirs;
   between two libraries that never loaded each other, the one loaded later holds. A different value replaced by
   a library [l] that never saw, transitively, the library of the replaced one is a conflict: for a constant of
   [declared], recorded in [instance_conflicts] and warned ([merge_declared]); for field keys (two libraries fixed
   the keys of S differently, [merge_field_keys]; or saved entries of S whose keys differ, [replaced_keys] below; or
   one keys a field of S by name and the other holds an entry S.f for it, [check_b]), recorded in [key_conflicts]
   in every case and warned by the same test, once per S. An equal value changes nothing. One exception for the
   saved entries ([kept_out]): a marked entry of the leaf ([saved_entry.refused_at_save]) does not replace an
   unmarked entry of its name there, and an unmarked one replaces a marked one, since without lazy mode the leaf's
   library refused that entry when it saved it and holds no entry of that name; two entries of one mark keep the
   order above. At [cache] time (the leaf of the current import) nothing changes. *)
let merge { lib = l; maps = lm } =
  let saw = saw_of l in
  (* Whether the leaf's entry [y] stays out of the state, which holds [x] for its name: [y] is marked and [x] not. *)
  let kept_out (x : saved_entry) (y : saved_entry) = y.refused_at_save && not x.refused_at_save in
  (* The entries and keys this merge changes, for check (B), and the keys of the saved entries of S it replaces by
     an entry of S of other keys, read before it. An entry kept out of the state ([kept_out]) changes nothing, so
     check (B) does not read it: a marked S.f not in projection form, saved by a library whose keys of S, read from a
     saved entry of S, key that field by index, would otherwise meet keys of the loader that key it by name (row
     X-lazy-kept-out). *)
  let changed_entries =
    N.Map.filter
      (fun n (e : saved_entry) ->
        match N.Map.find_opt n !entries with
        | Some e0 -> not (DirPath.equal e0.lib e.lib || kept_out e0 e)
        | None -> true)
      lm.m_entries
  in
  let changed_keys =
    N.Map.filter
      (fun s (_, keys) -> match N.Map.find_opt s !field_keys with Some (_, keys0) -> keys0 <> keys | None -> true)
      lm.m_field_keys
  in
  let replaced_keys =
    N.Map.fold
      (fun s (e : saved_entry) acc ->
        match (N.Map.find_opt s !entries, e.decided) with
        | Some { lib; decided = Some keys0; _ }, Some keys when keys0 <> keys ->
          N.Map.add s ((lib, keys0), (e.lib, keys)) acc
        | _ -> acc)
      changed_entries N.Map.empty
  in
  merge_declared ~l ~saw lm.m_declared;
  entries := union_n (fun _ x y -> if kept_out x y then x else y) !entries lm.m_entries;
  let key_conflict = key_conflict_recorder l in
  merge_field_keys ~saw ~key_conflict lm.m_field_keys;
  N.Map.iter
    (fun s (old, now) -> record_differing_keys ~saw ~key_conflict ~kind:Decided_keys s old now)
    replaced_keys;
  sets := Int.Map.union (fun _ _ y -> Some y) !sets lm.m_sets;
  squash_info := union_n (fun _ _ y -> y) !squash_info lm.m_squash_info;
  height_cache := union_n (fun _ _ y -> y) !height_cache lm.m_heights;
  text_states := CString.Map.union (fun _ _ y -> Some y) !text_states lm.m_text_states;
  (* A record of the leaf replaces the one there, the names of both joined ([join_conflict]). *)
  key_conflicts := union_n (fun _ c0 c -> join_conflict c c0) !key_conflicts lm.m_key_conflicts;
  instance_conflicts :=
    union_n (fun _ a b -> Int.Map.union (fun _ _ y -> Some y) a b) !instance_conflicts lm.m_instance_conflicts;
  check_b ~saw ~key_conflict ~changed_keys ~changed_entries;
  if not (DirPath.equal l (Lib.library_dp ())) then last_leaf := empty_maps

(* The importer's state as library objects: [import] adds a leaf at the end of each import, written in the .vo
   (Keep) and merged into the state ([merge]) when it is added and when the library is loaded, also at the end of
   a module (its kept leaves). The Summary.refs it merges into are frozen and unfrozen in memory only. rocqchk reads
   the object with the rest of the .vo, and its reader (checker/analyze.ml of the cut) reads an OCaml custom block
   only when it is an Int64 (identifier "_j"). Zarith writes a number of 2^62 or more as a custom block with code
   0x18 (CODE_CUSTOM_LEN), which that reader refuses with "Unhandled code 0018" (verified by
   tests/rocqchk_literal_over.v). So the object holds no Zarith number: a natural literal is the decimal string of
   its value ([LeanExpr.Nat], written by [LeanParseShared.nat_lit]). A leaf holds names, strings (digests among
   them), ints,
   bools, DirPaths, Rocq's Level, Universe and GlobRef values, and maps, sets, arrays, lists and ranges of these. *)
let lean_obj =
  let open Libobject in
  declare_object
    {
      (default_object "LEAN-IMPORT-STATE") with
      cache_function = merge;
      load_function = (fun _ leaf -> merge leaf);
      classify_function = (fun _ -> Keep);
    }

(* The maps a leaf holds: the bindings that differ from those of the previous leaf ([last_leaf]), every binding
   when it is empty. [symmetric_diff_fold] finds them from the structure the two maps share: a binding written
   since the previous leaf is a new node, the rest is shared. No saved map loses a key (a key only [last_leaf]
   holds cannot occur), so merging the leaves in order gives the state a whole state per leaf gives. *)
let leaf_maps () =
  let p = !last_leaf in
  let changed diff_fold add empty before now =
    diff_fold (fun k _ v acc -> match v with Some v -> add k v acc | None -> acc) before now empty
  in
  let changed_n before now = changed N.Map.symmetric_diff_fold N.Map.add N.Map.empty before now in
  {
    m_text_states =
      changed CString.Map.symmetric_diff_fold CString.Map.add CString.Map.empty p.m_text_states !text_states;
    m_sets = changed Int.Map.symmetric_diff_fold Int.Map.add Int.Map.empty p.m_sets !sets;
    m_declared = changed_n p.m_declared !declared;
    m_entries = changed_n p.m_entries !entries;
    m_squash_info = changed_n p.m_squash_info !squash_info;
    m_heights = changed_n p.m_heights !height_cache;
    m_field_keys = changed_n p.m_field_keys !field_keys;
    m_key_conflicts = changed_n p.m_key_conflicts !key_conflicts;
    m_instance_conflicts = changed_n p.m_instance_conflicts !instance_conflicts;
  }

let import ~from ~until f =
  lcnt := 1;
  (* The pass's result for the file, before its first line is read, whatever the range. *)
  let digest, nonproj = ids_pass f in
  let initial_pstate =
    if is_ndjson f then NdjsonParser LeanParseNdjson.empty_state
    else OldParser (Option.default LeanParse.empty_state (CString.Map.find_opt digest !text_states))
  in
  (* silence the definition messages from Coq. [do_input] closes [ch] where it
     ends; when it raises instead, [ch] is closed here. *)
  let ch = open_in f in
  current_nonproj := nonproj;
  let { pstate = pstatev; _ } =
    match
      Flags.silently (fun () -> do_input { pstate = initial_pstate; skips = 0 } ~from ~until ch) ()
    with
    | state ->
      current_nonproj := N.Set.empty;
      state
    | exception e ->
      let e = Exninfo.capture e in
      current_nonproj := N.Set.empty;
      close_in_noerr ch;
      Exninfo.iraise e
  in
  (match pstatev with
  | OldParser ps -> text_states := CString.Map.add digest ps !text_states
  | NdjsonParser _ -> ());
  let mp = Global.current_modpath () in
  if not (Option.equal ModPath.equal !last_leaf_mp (Some mp)) then last_leaf := empty_maps;
  Lib.add_leaf (lean_obj { lib = Lib.library_dp (); maps = leaf_maps () });
  last_leaf := current_maps ();
  last_leaf_mp := Some mp

(* The commands of README, "Rocq ids". *)

(* README, "Rocq ids", item 10: a name the import binds to a constant of LeanImport instead of declaring it, at an
   instance. [b_kind]: what the name is in Lean ([bound_kind]); [b_paths]: the paths the binding holds on. *)
type binding = { b_name : N.t; b_inst : int; b_kind : bound_kind; b_target : GlobRef.t; b_paths : predeclared_paths }

(* README, "Rocq ids", item 10: the names the import binds instead of declaring them, at every instance whose
   registration it would read, each with the import's own lookup at that instance: each predeclared inductive type
   ([predeclared_inds], [get_predeclared_ind_suffixed] at each registration its lookup reads, two for [UInt32] and for
   [Char] on the legacy path) and its constructors in order; each inductive type predeclared as a definition
   ([predeclared_inds_as_def], [get_predeclared_ind_as_def]: ULift) with the parts of [cumul_parts] it lists, each
   part's registration looked up as [declare_ind] looks it up, [down]'s too; each predeclared definition
   ([predeclared_defs], [get_predeclared_def]); and the quotient's entries ([quots], [quot_ref], as [declare_quot]).
   So a registration the import refuses is refused here with the same message, and a missing registration of a part
   or of a quotient entry fails here as it fails the import. Without [lean.Quot] the list has no quotient line, where
   the import refuses the quotient's entry, or skips it under Lean Skip Missing Quotient (on by default). [Lean Print
   Bindings] prints them, [vector_binding] reads them. *)
let bindings () =
  let refs = Rocqlib.get_lib_refs () in
  (* Each instance [i] at which [N.registration_key n i ^ suffix] is registered, in order, with what [lookup i] gives
     there. *)
  let registered n suffix lookup =
    let base = N.registration_key n 0 in
    let inst_prefix = base ^ "_inst" in
    let instance key =
      if String.equal key (base ^ suffix) then Some 0
      else if
        String.starts_with ~prefix:inst_prefix key
        && String.ends_with ~suffix key
        && String.length key > String.length inst_prefix + String.length suffix
      then (
        let digits =
          String.sub key (String.length inst_prefix)
            (String.length key - String.length inst_prefix - String.length suffix)
        in
        match int_of_string_opt digits with
        | Some i when i > 0 && String.equal (N.registration_key n i ^ suffix) key -> Some i
        | _ -> None)
      else None
    in
    List.filter_map
      (fun i -> Option.map (fun x -> (i, x)) (lookup i))
      (List.sort Int.compare (List.filter_map (fun (key, _) -> instance key) refs))
  in
  let inds =
    List.concat_map
      (fun (_, indh, paths, regs) ->
        let n = N.append_list N.anon indh in
        List.concat_map
          (fun (suffix, cnames) ->
            List.concat_map
              (fun (b_inst, (_, mind)) ->
                let b_target = GlobRef.IndRef (mind, 0) in
                let ncons = Array.length (Global.lookup_mind mind).mind_packets.(0).mind_consnames in
                if ncons <> List.length cnames then
                  CErrors.user_err
                    Pp.(
                      str "the predeclared " ++ pr_path_of_ref b_target ++ str " has " ++ int ncons
                      ++ str " constructors, the importer names " ++ int (List.length cnames) ++ str " for " ++ N.pp n);
                { b_name = n; b_inst; b_kind = Bound_type; b_target; b_paths = paths }
                :: List.mapi
                     (fun k c ->
                       {
                         b_name = N.append n c;
                         b_inst;
                         b_kind = Bound_ctor k;
                         b_target = GlobRef.ConstructRef ((mind, 0), k + 1);
                         b_paths = paths;
                       })
                     cnames)
              (registered n suffix (get_predeclared_ind_suffixed indh suffix n)))
          regs)
      predeclared_inds
  in
  let cumul =
    List.concat_map
      (fun (_, h) ->
        let n = N.append_list N.anon h in
        List.concat_map
          (fun (b_inst, (_, c)) ->
            { b_name = n; b_inst; b_kind = Bound_type; b_target = GlobRef.ConstRef c; b_paths = Both_paths }
            :: List.filter_map
                 (fun (kind, last, j, suffix, _) ->
                   let b_target = cumul_part_ref n b_inst last suffix in
                   Option.map
                     (fun b_kind -> { b_name = N.append n last; b_inst = j; b_kind; b_target; b_paths = Both_paths })
                     kind)
                 (cumul_parts b_inst))
          (registered n cumul_suffix (get_predeclared_ind_as_def h n)))
      predeclared_inds_as_def
  in
  let defs =
    List.concat_map
      (fun (_, h, paths) ->
        let n = N.append_list N.anon h in
        List.map
          (fun (b_inst, (_, c)) ->
            { b_name = n; b_inst; b_kind = Bound_def; b_target = GlobRef.ConstRef c; b_paths = paths })
          (registered n "" (get_predeclared_def h n)))
      predeclared_defs
  in
  let quot =
    if not (Rocqlib.has_ref "lean.Quot") then []
    else
      List.concat_map
        (fun (x, nunivs) ->
          let n = quot_entry LeanParseShared.quot_name x in
          List.init (1 lsl nunivs) (fun b_inst ->
              { b_name = n; b_inst; b_kind = Bound_quot; b_target = quot_ref n b_inst; b_paths = Both_paths }))
        quots
  in
  inds @ cumul @ defs @ quot

(* The bindings of [bs] that hold on the new path. *)
let new_path_bindings bs =
  List.filter (fun { b_paths; _ } -> match b_paths with Both_paths -> true | Legacy_path_only -> false) bs

(* README, "Rocq ids", item 10: [binding n i k] of [Lean Check Ids Vectors], from [bindings], on the new path: the full
   path of the constant the import binds the Lean name [n] at instance [i] to, whatever the export, and, for a
   constructor, its position in its type. [k]: for a [bound:<k>] line, the position, the import binding the export's
   constructors in order (the constructor at [k] of the type the prefix of [n] names); [None] for any other line, the
   name looked up as it is, a constructor's too, so that a [-] line or a [bound:-] line of a bound constructor fails.
   No binding when the import declares [n] at [i] under its own id, as it does a field S.f of a predeclared record, in
   either form: no key of S reaches [proj_keys] ([predeclared_at_0]). *)
let vector_binding () =
  let ctors = Hashtbl.create 16 and named = Hashtbl.create 64 in
  List.iter
    (fun { b_name; b_inst; b_kind; b_target; _ } ->
      let target = path_of_ref b_target in
      let pos = match b_kind with Bound_ctor k -> Some k | Bound_type | Bound_rec | Bound_def | Bound_quot -> None in
      Hashtbl.replace named (b_name, b_inst) (target, pos);
      Option.iter
        (fun k ->
          match N.split_last b_name with
          | Some (s, _) -> Hashtbl.replace ctors (s, b_inst, k) target
          | None -> CErrors.anomaly Pp.(str "the bound constructor " ++ N.pp b_name ++ str " has no type name."))
        pos)
    (new_path_bindings (bindings ()));
  fun n i k ->
    match k with
    | Some k -> (
      match N.split_last n with
      | Some (s, _) -> Option.map (fun p -> (p, Some k)) (Hashtbl.find_opt ctors (s, i, k))
      | None -> None)
    | None -> Hashtbl.find_opt named (n, i)

let check_vectors f = LeanIds.check_vectors ~binding:(vector_binding ()) f

(* Each of [lines] given to [out], then a line feed: the text [Lean Print Ids "<file>"] and [Lean Print Bindings
   "<file>"] write ([output_lines]), and the text of the file [Lean Check Bindings] expects. *)
let emit_lines out lines =
  List.iter
    (fun l ->
      out l;
      out "\n")
    lines

(* [lines] printed, one message each, or, with [Some f], written to the file [f] ([emit_lines]). *)
let output_lines file lines =
  match file with
  | None -> List.iter (fun l -> Feedback.msg_info (Pp.str l)) lines
  | Some f ->
    let ch = open_out_bin f in
    (match emit_lines (output_string ch) lines with
     | () -> close_out ch
     | exception e ->
       let e = Exninfo.capture e in
       close_out_noerr ch;
       Exninfo.iraise e)

(* README, "Rocq ids", item 10: the lines of [Lean Print Bindings], the header and then one line per binding, sorted
   by code point (as bytes: UTF-8 keeps that order). The path is [both] for a binding of both paths and [legacy] for
   one of the legacy path only (no binding holds on the new path only); the condition is [always] for a constant of
   [lean_lib], else the last component of the library that holds it, which the module must load. *)
let binding_header = "name\tinstance\tkind\tk\ttarget\tpath\tcondition"

(* The kind and the k field of a line. *)
let kind_fields = function
  | Bound_type -> ("type", "-")
  | Bound_ctor k -> ("constructor", string_of_int k)
  | Bound_rec -> ("recursor", "-")
  | Bound_def -> ("definition", "-")
  | Bound_quot -> ("quotient", "-")

let binding_line { b_name; b_inst; b_kind; b_target; b_paths } =
  let kind, k = kind_fields b_kind in
  let path = match b_paths with Both_paths -> "both" | Legacy_path_only -> "legacy" in
  let lib = origin_of_ref b_target in
  let condition = if DirPath.equal lib lean_lib then "always" else Id.to_string (snd (Libnames.split_dirpath lib)) in
  String.concat "\t" [ N.to_json b_name; string_of_int b_inst; kind; k; path_of_ref b_target; path; condition ]

let binding_lines bs = binding_header :: List.sort String.compare (List.map binding_line bs)

(* [Lean Print Bindings] and [Lean Print Bindings "<file>"]: the lines of [binding_lines] ([output_lines]); then their
   count. *)
let print_bindings file =
  let lines = binding_lines (bindings ()) in
  output_lines file lines;
  Feedback.msg_info Pp.(str "bindings: " ++ int (List.length lines - 1) ++ str " lines after the header")

(* [Lean Check Bindings "<file>" "<vector file>" ...] (README, "Rocq ids", item 10): fails, naming the line, when the
   file is not exactly what [Lean Print Bindings "<file>"] writes, or when the [bound:<k>] lines of the vector files
   together, read as name, instance, k and target, are not exactly the bindings that hold on the new path, each once
   (vector files in the format of tests/ids_vectors.tsv, read by [LeanIds.fold_vectors]). *)
let check_bindings file vectors =
  let bs = bindings () in
  let lines = binding_lines bs in
  let expected =
    let b = Buffer.create 4096 in
    emit_lines (Buffer.add_string b) lines;
    Buffer.contents b
  in
  let got =
    with_file ~command:"Lean Check Bindings" file (fun ch -> really_input_string ch (in_channel_length ch))
  in
  (if not (String.equal got expected) then
     let rec first lnum ls gs =
       match (ls, gs) with
       | l :: ls, g :: gs when String.equal l g -> first (lnum + 1) ls gs
       | l :: _, ([] | [ "" ]) -> fail_line file lnum Pp.(str "the file ends before the importer's line " ++ str l)
       | l :: _, g :: _ ->
         fail_line file lnum Pp.(str "the importer's line is " ++ str l ++ str ", the file's " ++ str g)
       | [], [] -> fail_line file (lnum - 1) Pp.(str "the line has no line feed")
       | [], _ :: _ -> fail_line file lnum Pp.(str "the importer's lines end before this one")
     in
     first 1 lines (String.split_on_char '\n' got));
  (* Each binding of the new path, and whether a bound line of the vector files gave it. *)
  let given = Hashtbl.create 64 in
  List.iter
    (fun { b_name; b_inst; b_kind; b_target; _ } ->
      let line = [ N.to_json b_name; string_of_int b_inst; snd (kind_fields b_kind); path_of_ref b_target ] in
      Hashtbl.replace given (String.concat "\t" line) (ref false))
    (new_path_bindings bs);
  let bound =
    List.fold_left
      (fun bound vector ->
        snd
          (fold_vectors ~command:"Lean Check Bindings" vector
             (fun { v_fail; v_name; v_inst; v_tag; v_target } bound ->
               match bound_tag v_tag with
               | None -> bound
               | Some k -> (
                 let line = String.concat "\t" [ v_name; v_inst; k; v_target ] in
                 match Hashtbl.find_opt given line with
                 | Some seen when not !seen ->
                   seen := true;
                   bound + 1
                 | Some _ -> v_fail Pp.(str "a second bound line " ++ str line)
                 | None ->
                   v_fail
                     Pp.(str "the bound line " ++ str line ++ str " is no binding of the importer on the new path")))
             bound))
      0 vectors
  in
  let files = String.concat ", " vectors in
  (match List.sort String.compare (Hashtbl.fold (fun line seen acc -> if !seen then acc else line :: acc) given []) with
  | line :: _ ->
    CErrors.user_err
      Pp.(str "Lean Check Bindings: no bound line in " ++ str files ++ str " for the importer's binding " ++ str line)
  | [] -> ());
  Feedback.msg_info
    Pp.(
      str "bindings: " ++ str file ++ str " holds the importer's " ++ int (List.length lines - 1)
      ++ str " lines after the header; the " ++ int bound ++ str " bound lines of " ++ str files
      ++ str " are its bindings on the new path")

(* [Lean Check Ids "<export>"]: every object of the export (README, "Rocq ids", item 5) at every instance, each
   field keyed as the import keys it from this export alone; fails when two objects get one id, when a label Rocq
   declares itself for an imported inductive type is an id, when an id does not decode to its object, or when
   [Id.of_string] refuses an id. *)
let check_ids f =
  let _, entries = run_pass (ids_pass_start f) f in
  let by_name = pass_by_name entries in
  let nonproj = nonproj_of by_name in
  let ids : (Id.t, obj_key) Hashtbl.t = Hashtbl.create 4096 in
  let objects = ref 0 and failures = ref [] in
  let fail msg = failures := msg :: !failures in
  let add key expected id =
    incr objects;
    match id () with
    | exception e when CErrors.noncritical e ->
      fail Pp.(str "the id of " ++ pr_obj_key key ++ str " is refused: " ++ CErrors.print e)
    | id ->
      (match Hashtbl.find_opt ids id with
      | Some k when k <> key ->
        fail Pp.(str "the id " ++ Id.print id ++ str " is the id of " ++ pr_obj_key k ++ str " and of " ++ pr_obj_key key)
      | Some _ -> ()
      | None -> Hashtbl.add ids id key);
      if N.of_rocq_id id <> Some expected then
        fail Pp.(str "the id " ++ Id.print id ++ str " of " ++ pr_obj_key key ++ str " does not decode to it")
  in
  let insts k = List.init (1 lsl k) Fun.id in
  (* the projections, per field *)
  let by_name_fields = ref 0 and by_index_fields = ref 0 and bound = ref N.Set.empty in
  List.iter
    (fun (_, e) ->
      match e with
      | PInd ind -> (
        match record_fields ind with
        | None -> ()
        | Some fields ->
          let keys = decide_keys ind fields ~nonproj:(fun sf _ -> N.Set.mem sf nonproj) in
          Array.iteri
            (fun m key ->
              (match key with
              | ByName sf ->
                incr by_name_fields;
                bound := N.Set.add sf !bound
              | ByIndex -> incr by_index_fields);
              List.iter
                (fun i ->
                  match key with
                  | ByName sf -> add (KField (ind.name, m, i)) (N.Obj (sf, i)) (fun () -> N.rocq_id sf i)
                  | ByIndex -> add (KField (ind.name, m, i)) (N.Field (ind.name, i, m)) (fun () -> N.field_id ind.name m i))
                (insts (List.length ind.univs)))
            keys)
      | PDef _ | PAx _ | PQuot -> ())
    entries;
  (* the entries (an entry S.f in projection form for a field keyed by name is the projection's object), their
     lemmas, constructors and schemes *)
  List.iter
    (fun (n, e) ->
      if N.equal n N.anon || N.Set.mem n !bound then ()
      else
        let k = match e with PDef (k, _) | PAx k -> Some k | PInd ind -> Some (List.length ind.univs) | PQuot -> None in
        Option.iter
          (fun k ->
            List.iter
              (fun i ->
                add (KEntry (n, i)) (N.Obj (n, i)) (fun () -> N.rocq_id n i);
                if i = 0 then
                  List.iter
                    (fun (pass, kk) ->
                      add (KLemma (n, pass, kk))
                        (N.Lemma (N.Obj (n, 0), pass, kk))
                        (fun () -> N.lemma_id (N.rocq_id n 0) pass kk))
                    [ (`Nat, 1); (`Nat, 2); (`Rel, 1); (`Rel, 2) ])
              (insts k);
            match e with
            | PInd ind ->
              List.iter
                (fun (c, _) ->
                  if not (N.equal c N.anon) then
                    List.iter (fun i -> add (KCtor (c, i)) (N.Obj (c, i)) (fun () -> N.rocq_id c i)) (insts k))
                ind.ctors;
              List.iter
                (fun { rec_name = r; rec_nunivs = rk; _ } ->
                  if not (N.equal r N.anon) then
                    List.iter (fun j -> add (KScheme (r, j)) (N.Obj (r, j)) (fun () -> N.rocq_id r j)) (insts rk))
                ind.recs
            | PDef _ | PAx _ | PQuot -> ())
          k)
    entries;
  (* the labels Rocq declares itself for each imported inductive type *)
  let labels = ref 0 in
  Hashtbl.iter
    (fun id key ->
      match key with
      | KEntry (n, _) when (match N.Map.find_opt n by_name with Some (PInd _) -> true | _ -> false) ->
        List.iter
          (fun s ->
            incr labels;
            let label = Id.of_string (Id.to_string id ^ "_" ^ s) in
            match Hashtbl.find_opt ids label with
            | Some k -> fail Pp.(Id.print label ++ str ", a label of Rocq's own, is the id of " ++ pr_obj_key k)
            | None -> ())
          rocq_label_suffixes
      | _ -> ())
    ids;
  match List.rev !failures with
  | [] ->
    Feedback.msg_info
      Pp.(
        str "ids: " ++ int !objects ++ str " objects, " ++ int (Hashtbl.length ids) ++ str " ids, none shared, "
        ++ int !labels ++ str " labels of Rocq's own free; fields: " ++ int !by_name_fields ++ str " by name, "
        ++ int !by_index_fields ++ str " by index")
  | failures ->
    CErrors.user_err
      Pp.(
        str "Lean Check Ids " ++ str f ++ str ": " ++ int (List.length failures) ++ str " failures" ++ fnl ()
        ++ prlist_with_sep fnl (fun x -> x) (CList.firstn (min 50 (List.length failures)) failures))

(* [Lean Print Ids] and [Lean Print Ids "<file>"]: the importer's Lean->Rocq map of the loaded state, one TSV line
   each ([output_lines]): each (n, i) of [declared] (tag [-], or [bound] for an object of the importer's own
   libraries, which keeps its library name, no id of the function: [in_lean_import]), each projection of each S of
   [field_keys] at each instance of S, each instance conflict and each key conflict (S, the two libraries, the names
   S.f it refuses at an instance other than an exempt instance 0); then a count. Fails, after printing, when two
   constants of one module share an id (README, "Rocq ids": the import refuses an id taken in its module, item 8). *)
let print_ids file =
  let lines = ref [] and nlines = ref 0 and conflicts = ref 0 in
  let emit line =
    lines := line :: !lines;
    incr nlines
  in
  let ids : (string, unit) Hashtbl.t = Hashtbl.create 1024 in
  let by_module_id : (string * string, string) Hashtbl.t = Hashtbl.create 1024 in
  let bad = ref [] in
  let note r id path =
    Hashtbl.replace ids id ();
    let key = (ModPath.to_string (modpath_of_ref r), id) in
    match Hashtbl.find_opt by_module_id key with
    | Some path0 when not (String.equal path0 path) -> bad := (id, path0, path) :: !bad
    | Some _ -> ()
    | None -> Hashtbl.add by_module_id key path
  in
  N.Map.iter
    (fun n insts ->
      Int.Map.iter
        (fun i { ref; _ } ->
          let id = label_of_ref ref and path = path_of_ref ref in
          let tag = if in_lean_import ref then "bound" else "-" in
          emit (Printf.sprintf "%s\t%d\t%s\t%s\t%s" (N.to_json n) i tag id path);
          note ref id path)
        insts)
    !declared;
  N.Map.iter
    (fun s (_, keys) ->
      match N.Map.find_opt s !declared with
      | None -> ()
      | Some insts ->
        Int.Map.iter
          (fun i _ ->
            Array.iteri
              (fun m _ ->
                match projection_of s i m with
                | Some p ->
                  let r = GlobRef.ConstRef p in
                  let id = label_of_ref r and path = path_of_ref r in
                  emit (Printf.sprintf "%s\t%d\tproj:%d\t%s\t%s" (N.to_json s) i m id path);
                  note r id path
                | None -> ())
              keys)
          insts)
    !field_keys;
  N.Map.iter
    (fun n insts ->
      Int.Map.iter
        (fun i (replaced, holding) ->
          incr conflicts;
          emit (Printf.sprintf "%s\t%d\tconflict\t%s\t%s" (N.to_json n) i (path_of_ref replaced) (path_of_ref holding)))
        insts)
    !instance_conflicts;
  N.Map.iter
    (fun s { replaced; holding; names; _ } ->
      incr conflicts;
      emit
        (Printf.sprintf "%s\t-\tkeys\t%s\t%s\t%s" (N.to_json s) (DirPath.to_string replaced) (DirPath.to_string holding)
           (String.concat "," (List.map N.to_json (N.Set.elements names)))))
    !key_conflicts;
  output_lines file (List.rev !lines);
  Feedback.msg_info
    Pp.(
      str "ids map: " ++ int !nlines ++ str " lines, " ++ int (Hashtbl.length ids) ++ str " ids, " ++ int !conflicts
      ++ str " conflicts");
  match List.rev !bad with
  | [] -> ()
  | bad ->
    CErrors.user_err
      Pp.(
        str "Lean Print Ids: two constants of one module share an id: "
        ++ prlist_with_sep (fun () -> str "; ")
             (fun (id, p0, p) -> str id ++ str " (" ++ str p0 ++ str " and " ++ str p ++ str ")")
             bad)

(* [Lean Ids Pass "<export>"]: the parse-only pass alone, from [ids_pass_start], never through the cache; the one
   command that prints its line. *)
let print_ids_pass f =
  let top0 = (Gc.quick_stat ()).Gc.top_heap_words in
  let t0 = Unix.gettimeofday () in
  let lines, entries = run_pass (ids_pass_start f) f in
  let k = N.Set.cardinal (nonproj_of (pass_by_name entries)) in
  let t1 = Unix.gettimeofday () in
  let top1 = (Gc.quick_stat ()).Gc.top_heap_words in
  Feedback.msg_info
    Pp.(
      str "ids pass: " ++ int lines ++ str " lines, " ++ int k ++ str " entries S.f not in projection form, "
      ++ str (Printf.sprintf "%.3f" (t1 -. t0)) ++ str " s, " ++ int ((top1 - top0) / words_per_mib)
      ++ str " MiB major heap")
