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
        ] );
    ]
