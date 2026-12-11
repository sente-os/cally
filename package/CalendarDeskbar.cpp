// Calendar in Deskbar's tray: today's day of the month on a small page, as
// Itsycal shows it in a menu bar. Deskbar loads this add-on into its own
// process and keeps the view as an archive, made again by Instantiate.
// A click sends Calendar the item's frame on the screen, for its popover; a
// secondary click opens a menu.

#include <Font.h>
#include <MenuItem.h>
#include <MessageRunner.h>
#include <Messenger.h>
#include <PopUpMenu.h>
#include <Roster.h>
#include <View.h>
#include <Window.h>

#include <math.h>
#include <stdio.h>
#include <time.h>

namespace {

const char* kSignature = "application/x-vnd.sente-calendar";
// The item's class, which build.sh names for the package's version: Deskbar
// keeps every add-on it ever loaded, and makes an item from the first that
// has its class, so one of the same name would be the old one until Deskbar
// starts again.
#define STRING_OF(name) #name
#define NAME_OF(name) STRING_OF(name)
const char* kClass = NAME_OF(ITEM_CLASS);
// The view's name, by which Calendar finds and removes the item.
const char* kName = "Calendar";
// guitype's message of a Deskbar item clicked, with its "frame".
const uint32 kTray = 'gtry';
// guitype's message asking for the settings.
const uint32 kSettings = 'gset';
const uint32 kCheckDay = 'cday';
// How often the day is read, so it is right soon after midnight and after
// the clock is set.
const bigtime_t kCheckEvery = 20 * 1000000LL;

int32 today() {
  time_t now = time(nullptr);
  struct tm local;
  localtime_r(&now, &local);
  return local.tm_mday;
}

}  // namespace

class _EXPORT ITEM_CLASS : public BView {
 public:
  explicit ITEM_CLASS(BRect frame)
      : BView(frame, kName, B_FOLLOW_NONE, B_WILL_DRAW), day_(today()) {}

  explicit ITEM_CLASS(BMessage* archive) : BView(archive), day_(today()) {}

  // Out of the class, so it is in the add-on for BShelf to find by name.
  static BArchivable* Instantiate(BMessage* archive);

  status_t Archive(BMessage* archive, bool deep = true) const override {
    status_t status = BView::Archive(archive, deep);
    if (status == B_OK) status = archive->AddString("class", kClass);
    return status;
  }

  ~ITEM_CLASS() override { delete runner_; }

  void AttachedToWindow() override {
    BView::AttachedToWindow();
    AdoptParentColors();
    delete runner_;
    BMessage check(kCheckDay);
    runner_ = new BMessageRunner(BMessenger(this), &check, kCheckEvery);
  }

  void DetachedFromWindow() override {
    delete runner_;
    runner_ = nullptr;
    BView::DetachedFromWindow();
  }

  void MessageReceived(BMessage* message) override {
    if (message->what != kCheckDay) {
      BView::MessageReceived(message);
      return;
    }
    int32 day = today();
    if (day == day_) return;
    day_ = day;
    Invalidate();
  }

  // Calendar's icon, small and flat: a page with a red top, its number
  // today's.
  void Draw(BRect) override {
    const rgb_color red = {214, 52, 36, 255}, paper = {255, 255, 255, 255},
                    ink = {32, 32, 36, 255}, edge = {70, 70, 78, 255};
    // Whole points, which are pixels' middles, so its lines are sharp.
    float tall = Bounds().Height(), wide = roundf(tall * 1.1f);
    float left = floorf((Bounds().Width() - wide) / 2);
    BRect page(left, 0, left + wide, tall);
    float top = roundf(tall * 0.27f), round = tall * 0.14f;
    BRect head(page.left, page.top, page.right, top - 1);
    BRect body(page.left, top, page.right, page.bottom);
    SetDrawingMode(B_OP_ALPHA);
    // Each colour clipped to its own part, or the red shows about the white.
    PushState();
    ClipToRect(head);
    SetHighColor(red);
    FillRoundRect(page, round, round);
    PopState();
    PushState();
    ClipToRect(body);
    SetHighColor(paper);
    FillRoundRect(page, round, round);
    PopState();
    SetHighColor(edge);
    StrokeRoundRect(page, round, round);

    char number[4];
    snprintf(number, sizeof(number), "%" B_PRId32, day_);
    BFont font(be_bold_font);
    font.SetSize(tall * 0.68f);
    SetFont(&font);
    SetHighColor(ink);
    // Its digits' middle, 0.714 of Noto Sans's size tall, at the paper's.
    float middle = (top + page.bottom) / 2;
    DrawString(number, BPoint((page.left + page.right - font.StringWidth(number)) / 2,
                              middle + font.Size() * 0.714f / 2));
  }

  void MouseDown(BPoint where) override {
    BMessage* event = Window()->CurrentMessage();
    uint32 buttons = event->GetInt32("buttons", B_PRIMARY_MOUSE_BUTTON);
    int32 modifiers = event->GetInt32("modifiers", 0);
    if ((buttons & B_SECONDARY_MOUSE_BUTTON) == 0 && (modifiers & B_CONTROL_KEY) == 0) {
      OpenCalendar();
      return;
    }
    BPopUpMenu menu(kName, false, false);
    menu.AddItem(new BMenuItem("Show Calendar", new BMessage(kTray)));
    menu.AddItem(new BMenuItem("Settings" B_UTF8_ELLIPSIS, new BMessage(kSettings)));
    menu.AddSeparatorItem();
    menu.AddItem(new BMenuItem("About Calendar", new BMessage(B_ABOUT_REQUESTED)));
    menu.AddItem(new BMenuItem("Quit", new BMessage(B_QUIT_REQUESTED)));
    BMenuItem* chosen = menu.Go(ConvertToScreen(where), false, true);
    if (chosen == nullptr) return;
    if (chosen->Message()->what == kTray)
      OpenCalendar();
    else
      BMessenger(kSignature).SendMessage(chosen->Message()->what);
  }

 private:
  // Calendar's popover at the item, or Calendar started when it is not
  // running, which shows it itself.
  void OpenCalendar() {
    BMessage clicked(kTray);
    clicked.AddRect("frame", ConvertToScreen(Bounds()));
    if (!be_roster->IsRunning(kSignature) ||
        BMessenger(kSignature).SendMessage(&clicked) != B_OK)
      be_roster->Launch(kSignature);
  }

  BMessageRunner* runner_ = nullptr;
  int32 day_;
};

BArchivable* ITEM_CLASS::Instantiate(BMessage* archive) {
  if (!validate_instantiation(archive, kClass)) return nullptr;
  return new ITEM_CLASS(archive);
}

extern "C" _EXPORT BView* instantiate_deskbar_item(float maxWidth, float maxHeight) {
  (void)maxWidth;
  return new ITEM_CLASS(BRect(0, 0, ceilf(maxHeight * 1.25f) - 1, maxHeight - 1));
}
