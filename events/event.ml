module Attribute = Guitype_haiku.Attribute
module File_type = Guitype_haiku.File_type

type t = {
  path : string;
  title : string;
  calendar : string;
  all_day : bool;
  starts : Ptime.t;
  ends : Ptime.t;
  alert : Ptime.t option;
  alerted : Ptime.t option;
}

let file_type = "application/x-vnd.sente-event"

let v ~path ~all_day ~starts ~ends ~alert ~alerted =
  if Ptime.is_later ends ~than:starts then
    Some
      {
        path;
        title = Filename.basename path;
        calendar = Filename.basename (Filename.dirname path);
        all_day;
        starts;
        ends;
        alert;
        alerted;
      }
  else None

let install ~app =
  let column ?(shown = true) name label (kind : File_type.kind) width ~indexed :
      File_type.attribute =
    { name; label; kind; shown; width; indexed }
  in
  File_type.install file_type ~description:"Event"
    ~long_description:"An event of Cally's" ~app
    ~attributes:
      [
        column "Event:Start" "Starts" Time 12. ~indexed:true;
        column "Event:End" "Ends" Time 12. ~indexed:true;
        column "Event:Calendar" "Calendar" String 8. ~indexed:true;
        column "Event:AllDay" "All day" Int32 4. ~indexed:false;
        column "Event:Alert" "Alert" Time 12. ~indexed:true;
        column "Event:Alerted" "Alerted" Time 12. ~indexed:false ~shown:false;
      ]
    ()

let time path name =
  match Attribute.read ~name path with
  | Some (Time t) -> Some t
  | Some (String _ | Int32 _ | Int64 _) | None -> None

let read path =
  match
    ( Attribute.read ~name:"Event:Start" path,
      Attribute.read ~name:"Event:End" path )
  with
  | Some (Time starts), Some (Time ends) ->
      let all_day =
        match Attribute.read ~name:"Event:AllDay" path with
        | Some (Int32 n) -> not (Int32.equal n 0l)
        | Some (String _ | Int64 _ | Time _) | None -> false
      in
      v ~path ~all_day ~starts ~ends ~alert:(time path "Event:Alert")
        ~alerted:(time path "Event:Alerted")
  | (Some (String _ | Int32 _ | Int64 _ | Time _) | None), _ -> None

let seconds t = Float.to_int (Ptime.to_float_s t)

let overlapping ~from ~until =
  Printf.sprintf "(Event:Start<%d)&&(Event:End>%d)" (seconds until)
    (seconds from)

(* Long enough to sit down again after a break, or to log in. *)
let lateness = Ptime.Span.of_int_s (15 * 60)

let alerting ~now =
  let since = Option.value (Ptime.sub_span now lateness) ~default:now in
  Printf.sprintf "(Event:Alert>=%d)&&(Event:Alert<=%d)" (seconds since)
    (seconds now)

let due ~now t =
  match t.alert with
  | None -> false
  | Some alert ->
      let late = Ptime.diff now alert in
      Ptime.Span.compare late Ptime.Span.zero >= 0
      && Ptime.Span.compare late lateness <= 0
      && not (Option.equal Ptime.equal t.alerted t.alert)

let set_alerted t =
  match t.alert with
  | None -> Ok ()
  | Some alert -> Attribute.write ~name:"Event:Alerted" t.path (Time alert)

let on date t =
  let midnight date = Local.at date ~hour:0 ~minute:0 in
  Ptime.is_earlier t.starts ~than:(midnight (Local.next date))
  && Ptime.is_later t.ends ~than:(midnight date)

let in_order a b =
  match (a.all_day, b.all_day) with
  | true, false -> -1
  | false, true -> 1
  | true, true | false, false -> (
      match Ptime.compare a.starts b.starts with
      | 0 -> String.compare a.title b.title
      | order -> order)

let agenda ~from ~days events =
  let rec from_day date days =
    if days = 0 then []
    else
      let rest = from_day (Local.next date) (days - 1) in
      match List.sort in_order (List.filter (on date) events) with
      | [] -> rest
      | events -> (date, events) :: rest
  in
  from_day from days

(* A title as a file's name: no slash, and not one of the folder's own. *)
let name_of title =
  match
    String.map
      (fun c -> if Char.equal c '/' then '-' else c)
      (String.trim title)
  with
  | "" | "." | ".." -> "Event"
  | name -> name

let rec free ~folder ?(n = 1) name =
  let path =
    Filename.concat folder
      (if n = 1 then name else Printf.sprintf "%s %d" name n)
  in
  if Sys.file_exists path then free ~folder ~n:(n + 1) name else path

let rec make_folder folder =
  if not (Sys.file_exists folder) then (
    make_folder (Filename.dirname folder);
    Sys.mkdir folder 0o755)

let write path ~all_day ~starts ~ends ~alert =
  let ( let* ) = Result.bind in
  let* () = File_type.set ~type_:file_type path in
  let* () =
    Attribute.write ~name:"Event:Calendar" path
      (String (Filename.basename (Filename.dirname path)))
  in
  let* () =
    Attribute.write ~name:"Event:AllDay" path
      (Int32 (if all_day then 1l else 0l))
  in
  let* () =
    match alert with
    | Some alert -> Attribute.write ~name:"Event:Alert" path (Time alert)
    | None -> Attribute.remove ~name:"Event:Alert" path
  in
  (* Last, as with both the query finds it, whole. *)
  let* () = Attribute.write ~name:"Event:Start" path (Time starts) in
  Attribute.write ~name:"Event:End" path (Time ends)

let storage f =
  match f () with
  | value -> Ok value
  | exception Sys_error message -> Error (`Storage message)

(* What could not be kept leaves no file that is no event. *)
let make ~folder name write =
  let ( let* ) = Result.bind in
  let* path =
    storage (fun () ->
        make_folder folder;
        let path = free ~folder name in
        Out_channel.with_open_gen
          [ Open_wronly; Open_creat; Open_excl ]
          0o644 path ignore;
        path)
  in
  match write path with
  | Ok () -> Ok ()
  | Error _ as e ->
      (match storage (fun () -> Sys.remove path) with Ok () | Error _ -> ());
      e

(* Renamed last, so that one that could not be kept is where it was, to be
   tried again; and as it was, as far as it lets itself be put back. *)
let change (old : t) name write_new =
  match write_new old.path with
  | Ok () when String.equal old.title name -> Ok ()
  | Ok () ->
      storage (fun () ->
          Sys.rename old.path (free ~folder:(Filename.dirname old.path) name))
  | Error _ as e ->
      (match
         write old.path ~all_day:old.all_day ~starts:old.starts ~ends:old.ends
           ~alert:old.alert
       with
      | Ok () | Error _ -> ());
      e

let save ~folder ?replacing ~title ~all_day ~starts ~ends ~alert () =
  let name = name_of title in
  let write = write ~all_day ~starts ~ends ~alert in
  match replacing with
  | Some old -> change old name write
  | None -> make ~folder name write
