(* Which events are on which days, and when they alert. *)

module Alert = Events.Alert
module Event = Events.Event
module Local = Events.Local

let case name f = Alcotest.test_case name `Quick f
let date = Alcotest.(triple int int int)

let event ?(all_day = false) title ~from:(from, hour) ~until:(until, hour') =
  match
    Event.v
      ~path:("/boot/home/calendar/Personal/" ^ title)
      ~all_day
      ~starts:(Local.at from ~hour ~minute:0)
      ~ends:(Local.at until ~hour:hour' ~minute:0)
      ~alert:None ~alerted:None
  with
  | Some event -> event
  | None -> Alcotest.fail "no event"

let first = (2026, 12, 31)
let second = (2027, 1, 1)
let lunch = event "Lunch" ~from:(first, 13) ~until:(first, 14)
let party = event "Party" ~from:(first, 22) ~until:(second, 2)

let holiday =
  event "Holiday" ~all_day:true ~from:(second, 0) ~until:((2027, 1, 2), 0)

let agenda ~from ~days expected () =
  Alcotest.(check (list (pair date (list string))))
    "days" expected
    (List.map
       (fun (day, events) ->
         (day, List.map (fun (e : Event.t) -> e.title) events))
       (Event.agenda ~from ~days [ party; holiday; lunch ]))

let eve = (2026, 12, 30)

(* An event of the year's last day, at 13:00 unless it takes the day: when
   its alert is, and that its file's instant reads back as the same choice. *)
let alerts ~all_day choice expected () =
  let starts = Local.at first ~hour:(if all_day then 0 else 13) ~minute:0 in
  let instant = Alert.instant ~all_day ~starts choice in
  Alcotest.(check (option (pair (pair int int) date)))
    "when" expected
    (Option.map (fun t -> (Local.time t, Local.date t)) instant);
  let again =
    Alert.instant ~all_day ~starts (Alert.of_instant ~all_day ~starts instant)
  in
  Alcotest.(check bool)
    "read back" true
    (Option.equal Ptime.equal instant again)

(* [late] seconds after the alert, the one shown [shown] seconds after it. *)
let due ~late ?(shown = None) expected () =
  let alert = Local.at first ~hour:9 ~minute:0 in
  let after s =
    Option.value (Ptime.add_span alert (Ptime.Span.of_int_s s)) ~default:alert
  in
  match
    Event.v ~path:"/x" ~all_day:false ~starts:(after 900) ~ends:(after 4500)
      ~alert:(Some alert) ~alerted:(Option.map after shown)
  with
  | None -> Alcotest.fail "no event"
  | Some event ->
      Alcotest.(check bool) "due" expected (Event.due ~now:(after late) event)

(* London's two days that are not 24 hours long. *)
let spring = (2026, 3, 29)
let autumn = (2026, 10, 25)

let in_london f () =
  Unix.putenv "TZ" "Europe/London";
  (* A system may read its zone from elsewhere. *)
  let midnight date = Local.at date ~hour:0 ~minute:0 in
  let length = Ptime.diff (midnight (2026, 3, 30)) (midnight spring) in
  if Ptime.Span.equal length (Ptime.Span.of_int_s (23 * 3600)) then f ()
  else Alcotest.skip ()

let clocks_change =
  in_london @@ fun () ->
  List.iter
    (fun ((year, month, day) as short) ->
      Alcotest.check date "the day after"
        (year, month, day + 1)
        (Local.next short);
      let whole =
        event "Holiday" ~all_day:true ~from:(short, 0)
          ~until:(Local.next short, 0)
      and night =
        event "Night" ~from:((year, month, day - 1), 23) ~until:(short, 4)
      in
      let titles =
        List.map (fun (day, events) ->
            (day, List.map (fun (e : Event.t) -> e.title) events))
      in
      Alcotest.(check (list (pair date (list string))))
        "days"
        [
          ((year, month, day - 1), [ "Night" ]); (short, [ "Holiday"; "Night" ]);
        ]
        (titles
           (Event.agenda ~from:(year, month, day - 1) ~days:3 [ night; whole ]));
      let alert =
        Alert.instant ~all_day:true ~starts:whole.starts
          (Alert.usual ~all_day:true)
      in
      Alcotest.(check (option (pair int int)))
        "at 9 by the clock on the wall"
        (Some (9, 0))
        (Option.map Local.time alert))
    [ spring; autumn ]

let rec remove path =
  if Sys.is_directory path then (
    Array.iter
      (fun name -> remove (Filename.concat path name))
      (Sys.readdir path);
    Sys.rmdir path)
  else Sys.remove path

(* Events' files, which Haiku's disks alone keep. *)
let keeps () =
  let parent = Filename.temp_dir "cally" "events" in
  Fun.protect ~finally:(fun () -> remove parent) @@ fun () ->
  if
    Result.is_error
      (Guitype_haiku.Attribute.write ~name:"Event:Calendar" parent (String ""))
  then Alcotest.skip ();
  let folder = List.fold_left Filename.concat parent [ "calendar"; "Mine" ] in
  let starts = Local.at first ~hour:22 ~minute:0
  and ends = Local.at second ~hour:2 ~minute:0 in
  let save ?replacing ?alert title =
    match
      Event.save ~folder ?replacing ~title ~all_day:false ~starts ~ends ~alert
        ()
    with
    | Ok () -> ()
    | Error e -> Alcotest.fail (Guitype_haiku.error_to_string e)
  in
  let read name =
    match Event.read (Filename.concat folder name) with
    | Some event -> event
    | None -> Alcotest.failf "%s is no event" name
  in
  let files expected =
    let names = Sys.readdir folder in
    Array.sort String.compare names;
    Alcotest.(check (array string)) "files" expected names
  in
  let is_time = Alcotest.(check (option (testable Ptime.pp Ptime.equal))) in
  save "Party" ~alert:starts;
  save " Party";
  save "Tea 4/5";
  files [| "Party"; "Party 2"; "Tea 4-5" |];
  let party = read "Party" in
  is_time "starts" (Some starts) (Some party.starts);
  is_time "ends" (Some ends) (Some party.ends);
  is_time "alert" (Some starts) party.alert;
  Alcotest.(check string) "calendar" "Mine" party.calendar;
  Alcotest.(check bool) "all day" false party.all_day;
  (match Event.set_alerted party with
  | Ok () -> ()
  | Error e -> Alcotest.fail (Guitype_haiku.error_to_string e));
  save "Feast" ~replacing:(read "Party");
  files [| "Feast"; "Party 2"; "Tea 4-5" |];
  let feast = read "Feast" in
  is_time "no alert" None feast.alert;
  is_time "alerted" (Some starts) feast.alerted

(* Off Haiku a file takes no attributes, as on a full disk. *)
let not_kept () =
  let folder = Filename.temp_dir "cally" "events" in
  let path = Filename.concat folder "Lunch" in
  let starts = Local.at first ~hour:13 ~minute:0
  and ends = Local.at first ~hour:14 ~minute:0 in
  let save ?replacing title =
    Event.save ~folder ?replacing ~title ~all_day:false ~starts ~ends
      ~alert:None ()
  in
  let files () = Array.to_list (Sys.readdir folder) in
  Fun.protect ~finally:(fun () ->
      List.iter (fun f -> Sys.remove (Filename.concat folder f)) (files ());
      Sys.rmdir folder)
  @@ fun () ->
  if Result.is_ok (save "Lunch") then Alcotest.skip ();
  Alcotest.(check (list string)) "no file that is no event" [] (files ());
  Out_channel.with_open_bin path ignore;
  let replacing =
    Event.v ~path ~all_day:false ~starts ~ends ~alert:None ~alerted:None
  in
  Alcotest.(check bool)
    "not changed" true
    (Result.is_error (save ?replacing "Dinner"));
  Alcotest.(check (list string)) "under its own name" [ "Lunch" ] (files ())

let () =
  Alcotest.run "events"
    [
      ( "alert",
        [
          case "minutes before"
            (alerts ~all_day:false (Alert.Before 15) (Some ((12, 45), first)));
          case "a day before"
            (alerts ~all_day:false (Alert.Before 1440) (Some ((13, 0), eve)));
          case "never" (alerts ~all_day:false Alert.Never None);
          case "at 9 on the day"
            (alerts ~all_day:true (Alert.Before (-540)) (Some ((9, 0), first)));
          case "at 9 the day before"
            (alerts ~all_day:true (Alert.Before 900) (Some ((9, 0), eve)));
          case "one not among the choices is one of them" (fun () ->
              Alcotest.(check int)
                "choices" 8
                (List.length (Alert.choices ~all_day:false (Alert.Before 7))));
          case "a minute early" (due ~late:(-60) false);
          case "on time" (due ~late:0 true);
          case "at the latest" (due ~late:900 true);
          case "too late" (due ~late:901 false);
          case "shown already" (due ~late:60 ~shown:(Some 0) false);
          case "shown, then moved" (due ~late:60 ~shown:(Some (-600)) true);
        ] );
      ( "agenda",
        [
          case "past midnight, the whole day's first"
            (agenda ~from:first ~days:3
               [
                 (first, [ "Lunch"; "Party" ]); (second, [ "Holiday"; "Party" ]);
               ]);
          case "only the days asked"
            (agenda ~from:first ~days:1 [ (first, [ "Lunch"; "Party" ]) ]);
          case "none" (agenda ~from:(2027, 1, 2) ~days:7 []);
        ] );
      ( "event",
        [
          case "ending as it starts" (fun () ->
              let t = Local.at first ~hour:9 ~minute:0 in
              Alcotest.(check bool)
                "none" true
                (Option.is_none
                   (Event.v ~path:"/x" ~all_day:false ~starts:t ~ends:t
                      ~alert:None ~alerted:None)));
          case "a year's last day's next" (fun () ->
              Alcotest.check date "the first" second (Local.next first));
          case "kept in a file" keeps;
          case "one that could not be kept" not_kept;
        ] );
      (* Last, as it changes the process's zone. *)
      ("zone", [ case "the clocks change" clocks_change ]);
    ]
