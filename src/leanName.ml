open Names

type comp = Str of string | Num of int

type t = comp list
(** "foo.bar.baz" is [baz;bar;foo] (like with dirpaths) *)

exception Malformed_utf8

let anon : t = []

(* README, "Rocq ids", item 0: a string component is well-formed UTF-8, or the line that makes it is refused. *)
let append a s = if String.is_valid_utf_8 s then Str s :: a else raise Malformed_utf8
let append_list a bs = List.fold_left append a bs
let append_num a v = if v < 0 then invalid_arg "LeanName.append_num" else Num v :: a
let concat a b = b @ a
let split_last = function [] -> None | c :: rest -> Some (rest, c)

let comp_equal c d =
  match (c, d) with
  | Str a, Str b -> String.equal a b
  | Num a, Num b -> Int.equal a b
  | Str _, Num _ | Num _, Str _ -> false

let comp_compare c d =
  match (c, d) with
  | Str a, Str b -> String.compare a b
  | Num a, Num b -> Int.compare a b
  | Str _, Num _ -> -1
  | Num _, Str _ -> 1

let equal = CList.equal comp_equal

(* The importer's text of a name before ids followed README, "Rocq ids" (item 7, L(n)): each string component
   through [Unicode.ascii_of_ident] and the ten replacements below, a number component appended to the part before
   it. Messages, binder names, universe names and registration keys keep this text. *)
let toclean =
  [
    ('@', "__at__");
    ('?', "__q");
    ('!', "__B");
    ('\\', "__bs");
    ('/', "__fs");
    ('^', "__v");
    ('(', "__o");
    (')', "__c");
    (':', "__co");
    ('=', "__eq");
  ]

let clean_string s =
  List.fold_left
    (fun s (c, replace) -> String.concat replace (String.split_on_char c s))
    (Unicode.ascii_of_ident s) toclean

(* The parts of L(n), outermost first. *)
let legacy (x : t) =
  List.rev
    (List.fold_left
       (fun parts c ->
         match (c, parts) with
         | Str s, _ -> clean_string s :: parts
         | Num v, [] -> [ string_of_int v ]
         | Num v, p :: rest -> (p ^ string_of_int v) :: rest)
       [] (List.rev x))

let to_coq_string x = String.concat "_" (legacy x)
let to_lean_string x = String.concat "." (legacy x)
let to_id (x : t) = Id.of_string (to_coq_string x)
let to_name x = if x = [] then Anonymous else Name (to_id x)
let pp x = Pp.(prlist_with_sep (fun () -> str ".") str) (legacy x)

(* README, "Rocq ids", items 1 to 4. *)

let is_letter c = ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z')
let is_digit c = '0' <= c && c <= '9'
let is_plain c = is_letter c || is_digit c || c = '\''

let replacement = function
  | '@' -> Some ("__at__", 'a')
  | '?' -> Some ("__q", 'q')
  | '!' -> Some ("__B", 'b')
  | '\\' -> Some ("__bs", 'k')
  | '/' -> Some ("__fs", 'f')
  | '^' -> Some ("__v", 'v')
  | '(' -> Some ("__o", 'o')
  | ')' -> Some ("__c", 'c')
  | ':' -> Some ("__co", 'd')
  | '=' -> Some ("__eq", 'e')
  | _ -> None

(* Item 1: the segment of a string component, and the role letters of its replacements that begin with [_]. *)
let segment s =
  let len = String.length s in
  let seg = Buffer.create (len + 8) and roles = Buffer.create 4 in
  let rec go i =
    if i < len then
      let c = s.[i] in
      if Char.code c >= 128 then begin
        let d = String.get_utf_8_uchar s i in
        Printf.bprintf seg "_UU%04x_" (Uchar.to_int (Uchar.utf_decode_uchar d));
        Buffer.add_char roles 'u';
        go (i + Uchar.utf_decode_length d)
      end
      else if CString.is_sub "_UU" s i then begin
        Buffer.add_string seg "_UUU";
        Buffer.add_char roles 'w';
        go (i + 3)
      end
      else begin
        (if c = '_' then begin
           Buffer.add_char seg '_';
           Buffer.add_char roles 'l'
         end
         else
           match replacement c with
           | Some (r, role) ->
             Buffer.add_string seg r;
             Buffer.add_char roles role
           | None ->
             if is_plain c then Buffer.add_char seg c
             else begin
               Printf.bprintf seg "__x%02x" (Char.code c);
               Buffer.add_char roles 'x'
             end);
        go (i + 1)
      end
  in
  go 0;
  (Buffer.contents seg, Buffer.contents roles)

type part = PStr of string * string  (** segment, roles *) | PNum of string

let parts (x : t) =
  List.rev_map (function Str s -> let seg, roles = segment s in PStr (seg, roles) | Num v -> PNum (string_of_int v)) x

(* Item 2: T(n). *)
let base_of_parts ps =
  let b = Buffer.create 32 in
  List.iteri
    (fun k -> function
      | PNum d -> Buffer.add_string b d
      | PStr (seg, _) ->
        if k > 0 then Buffer.add_char b '_';
        Buffer.add_string b seg)
    ps;
  Buffer.contents b

(* The labels Rocq gives the eliminators of a type X are X_w for w of [eliminator_words], and X_w_nodep for a type
   without dependent elimination (README, "Rocq ids", item 8); condition (d) refuses the words of [scheme_words]. *)
let eliminator_words = [ "rect"; "ind"; "rec"; "sind" ]
let scheme_words = eliminator_words @ [ "nodep" ]

let is_capital s = s <> "" && 'A' <= s.[0] && s.[0] <= 'Z'

(* Item 3: D(T). *)
let decompose t =
  match String.split_on_char '_' t with
  | s0 :: rest when is_capital s0 ->
    let rec caps acc = function s :: rest when is_capital s -> caps (s :: acc) rest | rest -> (List.rev acc, rest) in
    let cs, rest = caps [ s0 ] rest in
    if rest = [] then cs else cs @ [ String.concat "_" rest ]
  | _ -> [ t ]

let last_word t = match String.rindex_opt t '_' with Some k -> String.sub t (k + 1) (String.length t - k - 1) | None -> t

(* Item 3: n is kept. *)
let kept (x : t) =
  let kept_comp s =
    s <> ""
    && String.for_all (fun c -> is_plain c || c = '_') s
    && s.[0] <> '_'
    && s.[String.length s - 1] <> '_'
    && (not (CString.string_contains ~where:s ~what:"__"))
    && not (CString.string_contains ~where:s ~what:"_UU")
  in
  match List.rev x with
  | [] -> false
  | outer ->
    let strs = List.filter_map (function Str s -> Some s | Num _ -> None) outer in
    List.compare_lengths strs outer = 0
    && List.for_all kept_comp strs
    && is_letter (List.hd strs).[0]
    &&
    let t = String.concat "_" strs in
    (not (List.mem (last_word t) scheme_words)) && List.equal String.equal (decompose t) strs

(* Item 4: the id of n with the tail of [field] and [inst]. *)
let suffixed (x : t) field inst =
  let ps = parts x in
  let t = base_of_parts ps in
  let tail =
    (match field with Some m -> "m" ^ string_of_int m | None -> "")
    ^ if inst > 0 then "i" ^ string_of_int inst else ""
  in
  if kept x then if tail = "" then t else t ^ "__" ^ tail
  else
    let b = Buffer.create (String.length t + 16) in
    let p = t <> "" && (not (is_letter t.[0])) && t.[0] <> '_' in
    if p then Buffer.add_char b '_';
    Buffer.add_string b t;
    Buffer.add_string b "__";
    List.iter
      (function
        | PStr (seg, roles) ->
          Buffer.add_char b 's';
          Buffer.add_string b (string_of_int (String.length seg));
          Buffer.add_string b roles
        | PNum d ->
          Buffer.add_char b 'n';
          Buffer.add_string b (string_of_int (String.length d)))
      ps;
    Buffer.add_string b tail;
    if p then Buffer.add_char b 'p';
    Buffer.contents b

let rocq_id x i =
  if x = [] then CErrors.user_err Pp.(str "an entry needs a non-empty Lean name")
  else Id.of_string (suffixed x None i)

let field_id s m i = Id.of_string (suffixed s (Some m) i)
let pass_infix = function `Nat -> "__nat_eq_" | `Rel -> "__rel_eq_"
let lemma_id e pass k = Id.of_string (Id.to_string e ^ pass_infix pass ^ string_of_int k)
let registration_name x i = to_coq_string x ^ if i = 0 then "" else "_inst" ^ string_of_int i
let registration_key x i = "lean." ^ registration_name x i

(* README, "Rocq ids", item 10: n as a JSON array. *)
let to_json (x : t) =
  let b = Buffer.create 32 in
  Buffer.add_char b '[';
  List.iteri
    (fun k c ->
      if k > 0 then Buffer.add_char b ',';
      match c with
      | Num v -> Buffer.add_string b (string_of_int v)
      | Str s ->
        Buffer.add_char b '"';
        String.iter
          (function
            | '"' -> Buffer.add_string b "\\\""
            | '\\' -> Buffer.add_string b "\\\\"
            | '\b' -> Buffer.add_string b "\\b"
            | '\t' -> Buffer.add_string b "\\t"
            | '\n' -> Buffer.add_string b "\\n"
            | '\012' -> Buffer.add_string b "\\f"
            | '\r' -> Buffer.add_string b "\\r"
            | c when Char.code c < 0x20 -> Printf.bprintf b "\\u%04x" (Char.code c)
            | c -> Buffer.add_char b c)
          s;
        Buffer.add_char b '"')
    (List.rev x);
  Buffer.add_char b ']';
  Buffer.contents b

(* The left inverse of the ids (the proof of README, "Rocq ids"), for [Lean Check Ids]. *)

type decoded = Obj of t * int | Field of t * int * int | Lemma of decoded * [ `Nat | `Rel ] * int

exception Bad

(* The decimal number at [p] of [s], with no leading zero, and the position after it. *)
let digits s p =
  let n = String.length s in
  let rec stop q = if q < n && is_digit s.[q] then stop (q + 1) else q in
  let q = stop p in
  if q = p || (s.[p] = '0' && q - p > 1) then raise Bad;
  match int_of_string_opt (String.sub s p (q - p)) with Some v -> (v, q) | None -> raise Bad

let kept_of_text t =
  let x = List.rev_map (fun s -> Str s) (decompose t) in
  if kept x && String.equal (base_of_parts (parts x)) t then x else raise Bad

let is_role c = String.contains "laqbkfvocdeuwx" c

(* The value of the lowercase hexadecimal digits [h]: at most six, the digits of a code point up to U+10FFFF, so
   that it fits; [Bad] for any other text. *)
let hex h =
  if h = "" || String.length h > 6 then raise Bad;
  let digit c =
    if is_digit c then Char.code c - Char.code '0'
    else if 'a' <= c && c <= 'f' then Char.code c - Char.code 'a' + 10
    else raise Bad
  in
  String.fold_left (fun v c -> (16 * v) + digit c) 0 h

let decode_string seg roles =
  let out = Buffer.create (String.length seg) in
  let len = String.length seg in
  let starts k p = CString.is_sub p seg k in
  let rec go k r =
    if k >= len then (if r <> List.length roles then raise Bad)
    else if seg.[k] <> '_' then begin
      Buffer.add_char out seg.[k];
      go (k + 1) r
    end
    else
      match List.nth_opt roles r with
      | None -> raise Bad
      | Some 'l' ->
        Buffer.add_char out '_';
        go (k + 1) (r + 1)
      | Some 'w' ->
        if not (starts k "_UUU") then raise Bad;
        Buffer.add_string out "_UU";
        go (k + 4) (r + 1)
      | Some 'u' ->
        if not (starts k "_UU") then raise Bad;
        let e = match String.index_from_opt seg (k + 3) '_' with Some e -> e | None -> raise Bad in
        let h = String.sub seg (k + 3) (e - k - 3) in
        if String.length h < 4 then raise Bad;
        let cp = hex h in
        if cp < 128 || cp > 0x10FFFF || (0xD800 <= cp && cp <= 0xDFFF) || Printf.sprintf "%04x" cp <> h then raise Bad;
        Buffer.add_utf_8_uchar out (Uchar.of_int cp);
        go (e + 1) (r + 1)
      | Some 'x' ->
        if not (starts k "__x") || k + 5 > len then raise Bad;
        let h = String.sub seg (k + 3) 2 in
        Buffer.add_char out (Char.chr (hex h));
        go (k + 5) (r + 1)
      | Some role ->
        let c, rep =
          match List.find_opt (fun c -> match replacement c with Some (_, r) -> r = role | None -> false) [ '@'; '?'; '!'; '\\'; '/'; '^'; '('; ')'; ':'; '=' ] with
          | Some c -> (c, fst (Option.get (replacement c)))
          | None -> raise Bad
        in
        if not (starts k rep) then raise Bad;
        Buffer.add_char out c;
        go (k + String.length rep) (r + 1)
  in
  go 0 0;
  Buffer.contents out

let rec decode x =
  if not (CString.string_contains ~where:x ~what:"__") then Obj (kept_of_text x, 0)
  else
    let last = last_word x in
    if last <> "" && String.for_all is_digit last then begin
      let k, _ = digits last 0 in
      let lemma pass =
        let tail = pass_infix pass ^ last in
        let n = String.length x and m = String.length tail in
        if k >= 1 && n > m && CString.is_suffix tail x then (
          match decode (String.sub x 0 (n - m)) with
          | Obj _ as inner -> Some (Lemma (inner, pass, k))
          | Field _ | Lemma _ -> raise Bad)
        else None
      in
      match lemma `Nat with Some d -> d | None -> (match lemma `Rel with Some d -> d | None -> raise Bad)
    end
    else
      let j = String.rindex x '_' in
      let s = String.sub x (j + 1) (String.length x - j - 1) in
      if j < 1 || x.[j - 1] <> '_' || s = "" || not (String.contains "snmip" s.[0]) then raise Bad;
      let t = String.sub x 0 (j - 1) in
      let n = String.length s in
      let rec recs p acc =
        if p < n && (s.[p] = 's' || s.[p] = 'n') then begin
          let kind = s.[p] in
          let l, p = digits s (p + 1) in
          let rec roles p acc = if p < n && is_role s.[p] then roles (p + 1) (s.[p] :: acc) else (p, List.rev acc) in
          let p, rs = roles p [] in
          recs p ((kind, l, rs) :: acc)
        end
        else (p, List.rev acc)
      in
      let p, rs = recs 0 [] in
      let field, p =
        if p < n && s.[p] = 'm' then (
          let v, p = digits s (p + 1) in
          (Some v, p))
        else (None, p)
      in
      let inst, p =
        if p < n && s.[p] = 'i' then (
          let v, p = digits s (p + 1) in
          if v = 0 then raise Bad else (v, p))
        else (0, p)
      in
      let pre, p = if p < n && s.[p] = 'p' then (true, p + 1) else (false, p) in
      if p <> n then raise Bad;
      let name =
        if rs = [] then begin
          if pre || (inst = 0 && field = None) then raise Bad;
          kept_of_text t
        end
        else begin
          let t =
            if pre then (if t = "" || t.[0] <> '_' then raise Bad else String.sub t 1 (String.length t - 1)) else t
          in
          let tl = String.length t in
          let q, name =
            List.fold_left
              (fun (q, name) (idx, (kind, l, roles)) ->
                let q = if kind = 's' && idx > 0 then (if q < tl && t.[q] = '_' then q + 1 else raise Bad) else q in
                if l > tl - q then raise Bad;
                let seg = String.sub t q l in
                let comp =
                  if kind = 'n' then begin
                    if roles <> [] then raise Bad;
                    let v, e = digits seg 0 in
                    if e <> l then raise Bad;
                    Num v
                  end
                  else Str (decode_string seg roles)
                in
                (q + l, comp :: name))
              (0, []) (List.mapi (fun idx r -> (idx, r)) rs)
          in
          if q <> tl || kept name then raise Bad;
          name
        end
      in
      if not (String.equal (suffixed name field inst) x) then raise Bad;
      match field with Some m -> Field (name, inst, m) | None -> Obj (name, inst)

let of_rocq_id id = match decode (Id.to_string id) with d -> Some d | exception Bad -> None

module Self = struct
  type nonrec t = t

  let compare = CList.compare comp_compare
end

module Set = Set.Make (Self)
module Map = CMap.Make (Self)
