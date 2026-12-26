(* Cally as a person meets it once installed: in Deskbar, and a click away. *)

let program = "/boot/system/apps/Cally"
let signature = "application/x-vnd.sente-cally"

(* Deskbar finds it by the name Cally gives it. *)
let item = "View Cally of Window Deskbar"

(* Asks for 20 seconds, until the answer is the one meant. *)
let eventually ~hey ~mono_clock what ~program command meant =
  let rec ask () =
    if not (meant (Hey.ask hey program command)) then (
      Eio.Time.Mono.sleep_span mono_clock Mtime.Span.(500 * ms);
      ask ())
  in
  match
    Eio.Time.Timeout.run
      (Eio.Time.Timeout.v mono_clock Mtime.Span.(20 * s))
      (fun () -> Ok (ask ()))
  with
  | Ok () -> ()
  | Error `Timeout -> Alcotest.failf "not so in 20 seconds: %s" what

(* As Deskbar's own window has it from the mouse: the item is asked for first
   and sent it alone, since a view passes over a click addressed as a scripting
   message. Where on the screen it is does not matter to the item. *)
let click hey =
  match
    Hey.ask hey "Deskbar"
      ("let " ^ item ^ " do _MDN with screen_where=BPoint(1,1)")
  with
  | Ok _ -> ()
  | Error e -> Alcotest.failf "the click: %s" (Hey.error_to_string e)

let in_deskbar ~hey ~process_mgr ~mono_clock () =
  Eio.Switch.run @@ fun sw ->
  let cally = Eio.Process.spawn ~sw process_mgr [ program; "--hidden" ] in
  let eventually what = eventually ~hey ~mono_clock what in
  eventually "its item is in Deskbar" ~program:"Deskbar" ("get Frame of " ^ item)
    (function
    | Ok (Some (Rect { left; top; right; bottom })) ->
        right > left && bottom > top
    | Ok _ | Error _ -> false);
  (* Its only window, which has no title to find it by. *)
  let shown = "get Hidden of Window 0" in
  Alcotest.(check bool)
    "it waits for a click" false
    (match Hey.ask hey signature shown with
    | Ok (Some (Bool false)) -> true
    | Ok _ | Error _ -> false);
  click hey;
  eventually "a click shows the calendar" ~program:signature shown (function
    | Ok (Some (Bool false)) -> true
    | Ok _ | Error _ -> false);
  click hey;
  eventually "another closes it" ~program:signature shown (function
    | Ok (Some (Bool true)) -> true
    | Ok _ | Error _ -> false);
  (match Hey.ask hey signature "quit" with
  | Ok _ -> ()
  | Error e -> Alcotest.failf "asked to quit: %s" (Hey.error_to_string e));
  Eio.Process.await_exn cally;
  eventually "its item is gone with it" ~program:"Deskbar"
    ("get Frame of " ^ item) (function
    | Error (`Refused _) -> true
    | Ok _ | Error (`Not_running | `Unanswered) -> false)

let () =
  Eio_main.run @@ fun env ->
  let process_mgr = Eio.Stdenv.process_mgr env
  and mono_clock = Eio.Stdenv.mono_clock env in
  let hey = Hey.create ~process_mgr ~mono_clock in
  Alcotest.run "Cally, installed"
    [
      ( "Deskbar",
        [
          Alcotest.test_case "its item" `Quick
            (in_deskbar ~hey ~process_mgr ~mono_clock);
        ] );
    ]
