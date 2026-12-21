(* The program: the calendar, on this computer. *)

module App = Guitype.App
module Files = Guitype.Files
module Haiku = Guitype_haiku
module Event = Events.Event
module Computer = Cally_screens.Computer

let signature = "application/x-vnd.sente-cally"

let system_folder which =
  match Files.folder which with
  | Ok path -> path
  | Error e ->
      prerr_endline (Files.error_to_string e);
      exit 1

let home = system_folder Home

let events : Computer.events =
  {
    folder = Filename.concat home "calendar";
    matching =
      (fun ?limit predicate ->
        Haiku.Query.live ~volumes:[ home ] ?limit predicate);
    read = Event.read;
    save = Event.save;
    set_alerted = Event.set_alerted;
    trash = Files.trash;
    install = (fun () -> Event.install ~app:signature);
  }

(* Its item in Deskbar's tray, an add-on its package installs. *)
let deskbar : Computer.deskbar =
  {
    add =
      (fun () ->
        Haiku.Deskbar.add ~name:"Cally" "/boot/system/data/Cally/Deskbar item");
    remove = (fun () -> Haiku.Deskbar.remove "Cally");
    frame = Haiku.Deskbar.frame;
  }

let computer : Computer.t =
  {
    clock = { now = Ptime_clock.now; zone = Ptime_clock.current_tz_offset_s };
    events;
    deskbar;
    asked =
      {
        on_tray = App.on_tray;
        on_reopen = App.on_reopen;
        on_settings = App.on_settings;
        on_open = App.on_open;
        on_quit = App.on_quit;
        quit = App.quit;
      };
    notify =
      (fun ~id ~title ~opens text ->
        Guitype.Notification.show ~id ~title ~opens text);
    setting = Guitype.Setting.text;
  }

let () =
  Guitype.Log.setup ();
  (* Started at login with --hidden, it waits for a click. *)
  let hidden = Array.exists (String.equal "--hidden") Sys.argv in
  Eio_main.run @@ fun env ->
  App.main ~id:signature
    ~about:
      {
        name = "Cally";
        version = Version.number;
        description = "The month, from the day in Deskbar's tray.";
        maker = "Sente";
        since = 2026;
      }
    (Cally_screens.Calendar.make ~hidden
       ~mono_clock:(Eio.Stdenv.mono_clock env)
       computer)
