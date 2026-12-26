use serde::Deserialize;

#[derive(Clone, Copy, Debug, Default, PartialEq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Shape {
    #[default]
    Pill,
    Notch,
}

/// Volume or brightness, for a moment after it changed.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Level {
    pub icon: String,
    pub part: f64, // 0 to 1
    pub over: bool,
    pub off: bool,
    pub text: String,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Music {
    pub title: String,
    pub artist: String,
    pub art: String,
    pub playing: bool,
    pub position: f64, // seconds, when this was sent
    pub length: f64,   // seconds, 0 when it has none
    pub back: bool,
    pub next: bool,
    pub seek: bool,
}

impl Music {
    pub fn position_after(&self, seconds: f64) -> f64 {
        let passed = if self.playing { seconds } else { 0.0 };
        (self.position + passed).clamp(0.0, self.length)
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Page {
    Menu,
    Today,
    Player,
    Notes,
    Wifi,
    Bluetooth,
    Sound,
}

impl Page {
    pub const TABS: [Page; 4] = [Page::Menu, Page::Today, Page::Player, Page::Notes];
    pub const ALL: [Page; 7] =
        [Page::Menu, Page::Today, Page::Player, Page::Notes, Page::Wifi, Page::Bluetooth, Page::Sound];

    /// These are behind the menu, and go back to it.
    pub fn behind_menu(self) -> bool {
        matches!(self, Page::Wifi | Page::Bluetooth | Page::Sound)
    }

    pub fn name(self) -> &'static str {
        match self {
            Page::Menu => "menu",
            Page::Today => "today",
            Page::Player => "player",
            Page::Notes => "notes",
            Page::Wifi => "wifi",
            Page::Bluetooth => "bluetooth",
            Page::Sound => "sound",
        }
    }
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum Face {
    #[default]
    Rest,
    Song,
    Level,
    Note,
    Open(Page),
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Tabs {
    pub menu: String,
    pub today: String,
    pub player: String,
    pub notes: String,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Tile {
    pub key: String,
    pub icon: String,
    pub label: String,
    pub detail: String,
    pub lit: bool,
    pub enabled: bool,
    pub more: bool, // has a list behind it
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Slide {
    pub key: String,
    pub icon: String,
    pub label: String,
    pub device: String,
    pub quiet: String, // said while muted or at 0
    pub value: f64,
    pub max: f64,
    pub notch: f64, // one step of the wheel
    pub muted: bool,
    pub arrow: String,   // there is more behind its name
    pub picture: String, // the icon of an app, by name or as a file
    pub inset: bool,     // a part of the one above
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Act {
    pub key: String,
    pub icon: String,
    pub label: String,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Menu {
    pub tiles: Vec<Tile>,
    pub slides: Vec<Slide>,
    pub battery: String,
    pub charge: String,
    pub power: Vec<Act>,
    pub hold: String,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct SkyDay {
    pub name: String,
    pub icon: String,
    pub range: String,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Sky {
    pub icon: String,
    pub degrees: String,
    pub text: String,
    pub place: String,
    pub days: Vec<SkyDay>,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Day {
    pub day: i64, // its start, ms
    pub number: String,
    pub out: bool, // of another month
    pub now: bool,
    pub chosen: bool,
    pub marks: Vec<String>, // colors
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Event {
    pub title: String,
    pub detail: String,
    pub color: String,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Today {
    pub time: String,
    pub date: String,
    pub sky: Option<Sky>,
    pub month: String,
    pub away: bool, // from the current month
    pub heads: Vec<String>,
    pub cells: Vec<Day>,
    pub heading: String,
    pub events: Vec<Event>,
    pub note: String,
    pub warning: String,
}

/// A notification.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Note {
    pub id: u32,
    pub app: String,
    pub time: String,
    pub title: String,
    pub body: String,
    pub urgent: bool,
    pub icon: String,
    pub picture: String, // "file://...", "icon:name" or nothing
    pub actions: Vec<String>,
}

/// The newest of one app, and all of them once unfolded.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Pile {
    pub more: String, // empty when there is only one
    pub open: bool,
    pub notes: Vec<Note>,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct NoteDay {
    pub day: String,
    pub apps: Vec<Pile>,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Notes {
    pub dnd: bool,
    pub quiet: String,
    pub clear: String,
    pub empty: String, // said when there are none
    pub days: Vec<NoteDay>,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Choice {
    pub what: String,
    pub label: String,
    pub first: bool,
}

/// What is in an unfolded row.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Body {
    pub password: bool,
    pub text: String,
    pub buttons: Vec<Choice>,
}

/// A network or a device.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Row {
    pub id: String,
    pub label: String,
    pub sub: String,
    pub icon: String,
    pub trailing: String,
    pub mark: String, // a sign at the end
    pub lit: bool,
    pub busy: bool,
    pub failed: bool,
    pub open: bool,
    pub body: Body,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Group {
    pub title: String,
    pub rows: Vec<Row>,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Off {
    pub icon: String,
    pub text: String,
    pub action: String,
}

/// The words around the field for a password.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Ask {
    pub label: String,
    pub cancel: String,
    pub join: String,
    pub thai_keys: bool,
    pub thai: String,
    pub short: String,
    pub more: String, // "%" is how many
    pub ready: String,
}

#[derive(Clone, Debug, PartialEq)]
pub enum Hint {
    Warning(String),
    Plain(String),
    Ready(String),
}

impl Ask {
    /// What to say about a password so far. Only `Ready` can be sent.
    pub fn hint(&self, password: &str) -> Hint {
        let missing = 8usize.saturating_sub(password.chars().count());
        let thai = password.chars().any(|letter| ('\u{e00}'..='\u{e7f}').contains(&letter));
        match (password.is_empty(), missing) {
            _ if thai => Hint::Warning(self.thai.clone()),
            (true, _) if self.thai_keys => Hint::Warning(self.thai.clone()),
            (true, _) => Hint::Plain(self.short.clone()),
            (false, 1..) => Hint::Plain(self.more.replace('%', &missing.to_string())),
            (false, 0) => Hint::Ready(self.ready.clone()),
        }
    }
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct List {
    pub key: String,
    pub title: String,
    pub on: bool,
    pub off: Off,
    pub empty: String,
    pub missing: String, // said when the search finds none
    pub search: String,  // empty when there is nothing to search
    pub groups: Vec<Group>,
    pub foot: String,
    pub foot_icon: String,
    pub ask: Option<Ask>,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Device {
    pub id: String,
    pub label: String,
    pub lit: bool,
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Devices {
    pub key: String,
    pub title: String,
    pub icon: String,
    pub now: String,
    pub arrow: String,
    pub devices: Vec<Device>, // empty while folded
}

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Sound {
    pub title: String,
    pub apps: Vec<Slide>,
    pub choices: Vec<Devices>,
}

/// One line from the shell.
#[derive(Clone, Debug, PartialEq, Deserialize)]
#[serde(untagged)]
pub enum Line {
    /// Open this page on this screen, or close it when it is open. None closes any.
    Open { open: Option<Page>, screen: String },
    Look(Box<Look>),
}

/// All there is to show.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
pub struct Look {
    pub text: String,
    pub time: String,
    pub icon: String,
    pub degrees: String,
    pub label: String,
    pub level: Option<Level>,
    pub music: Option<Music>,
    pub tabs: Tabs,
    pub menu: Option<Menu>,   // only while that page is open
    pub today: Option<Today>, // the same
    pub notes: Option<Notes>, // the same
    pub list: Option<List>,   // the same, for Wi-Fi and Bluetooth
    pub sound: Option<Sound>, // the same
    pub popups: Vec<Note>,
    pub shape: Shape,
    pub round: bool,
    pub bar: f64,  // height of the bar, px
    pub pace: f64, // 1 normal, less is faster, 0 no motion
    pub ink: String,
    pub opacity: f64, // of the ink behind everything
    pub light: String,
    pub muted: String,
    pub accent: String,
    #[serde(rename = "accentText")]
    pub accent_text: String, // on the accent
}

/// A page shows once what is on it has come.
pub fn face(look: &Look, page: Option<Page>) -> Face {
    let ready = |page: &Page| match page {
        Page::Menu => look.menu.is_some(),
        Page::Today => look.today.is_some(),
        Page::Player => look.music.is_some(),
        Page::Notes => look.notes.is_some(),
        Page::Wifi | Page::Bluetooth => look.list.as_ref().is_some_and(|list| list.key == page.name()),
        Page::Sound => look.sound.is_some(),
    };
    match (page.filter(ready), &look.level, &look.music) {
        (Some(page), _, _) => Face::Open(page),
        _ if !look.popups.is_empty() => Face::Note,
        (None, Some(_), _) => Face::Level,
        (None, None, Some(_)) => Face::Song,
        (None, None, None) => Face::Rest,
    }
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Size {
    pub width: f64,
    pub height: f64,
}

const MARGIN: f64 = 12.0;
const PAGE_MARGIN: f64 = 16.0;

pub fn size(look: &Look, face: Face, content: Size, hover: bool) -> Size {
    match face {
        Face::Open(_) | Face::Note => Size { width: content.width + 2.0 * PAGE_MARGIN, height: content.height + 2.0 * PAGE_MARGIN },
        Face::Rest | Face::Song | Face::Level => folded(look, content, hover),
    }
}

fn folded(look: &Look, content: Size, hover: bool) -> Size {
    let grow = if hover { 8.0 } else { 0.0 };
    let height = match look.shape {
        Shape::Pill => look.bar - 4.0,
        Shape::Notch => look.bar + grow / 4.0,
    };
    Size { width: content.width + 2.0 * MARGIN + grow, height }
}

/// Distance from the top of the screen.
pub fn top(look: &Look) -> f64 {
    match look.shape {
        Shape::Pill => 2.0,
        Shape::Notch => 0.0,
    }
}

/// Radius of the upper and of the lower corners.
pub fn corners(look: &Look, size: Size) -> (f64, f64) {
    let radius = if look.round { (size.height / 2.0).min(22.0) } else { 0.0 };
    match look.shape {
        Shape::Pill => (radius, radius),
        Shape::Notch => (0.0, radius),
    }
}

/// How wide the bar of a slider is. It starts under its icon, and at 0 there is none.
pub fn slab_width(room: Size, part: f64) -> f64 {
    if part < 0.005 { 0.0 } else { room.height + (room.width - room.height) * part.min(1.0) }
}

/// The part of a slider at this place: the other way around.
pub fn slab_part(room: Size, x: f64) -> f64 {
    ((x - room.height / 2.0) / (room.width - room.height).max(1.0)).clamp(0.0, 1.0)
}

/// The loudest of each group of neighbours, 0 to 1.
pub fn grouped(levels: &[u8], count: usize) -> Vec<f32> {
    levels
        .chunks(levels.len().div_ceil(count.max(1)).max(1))
        .map(|group| f32::from(group.iter().copied().max().unwrap_or(0)) / 255.0)
        .collect()
}

pub fn clock(seconds: f64) -> String {
    let all = seconds.max(0.0) as u64;
    let (hours, minutes, seconds) = (all / 3600, all / 60 % 60, all % 60);
    if hours > 0 { format!("{hours}:{minutes:02}:{seconds:02}") } else { format!("{minutes}:{seconds:02}") }
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Spring {
    pub at: f64,
    pub speed: f64, // px per second
}

impl Spring {
    pub fn still(at: f64) -> Self {
        Self { at, speed: 0.0 }
    }

    /// Where a slightly bouncy spring is after `seconds`. Exact, so a late frame does not upset it.
    pub fn toward(self, target: f64, seconds: f64, pace: f64) -> Self {
        if pace <= 0.0 {
            return Self::still(target);
        }
        const DAMPING: f64 = 0.8;
        let natural = 19.0 / pace;
        let (decay, swing) = (DAMPING * natural, natural * (1.0 - DAMPING * DAMPING).sqrt());
        let a = self.at - target;
        let b = (self.speed + decay * a) / swing;
        let (sin, cos) = (swing * seconds).sin_cos();
        let fade = (-decay * seconds).exp();
        let next = Self {
            at: target + fade * (a * cos + b * sin),
            speed: fade * ((b * swing - a * decay) * cos - (a * swing + b * decay) * sin),
        };
        if (next.at - target).abs() < 0.05 && next.speed.abs() < 1.0 { Self::still(target) } else { next }
    }

    pub fn rests_at(self, target: f64) -> bool {
        self == Self::still(target)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn look(shape: Shape, round: bool) -> Look {
        Look { shape, round, bar: 34.0, pace: 1.0, ..Look::default() }
    }

    fn run(mut spring: Spring, target: f64, step: f64, seconds: f64) -> Vec<Spring> {
        (0..(seconds / step).round() as usize)
            .map(|_| {
                spring = spring.toward(target, step, 1.0);
                spring
            })
            .collect()
    }

    #[test]
    fn spring_arrives_and_stays() {
        let path = run(Spring::still(100.0), 400.0, 1.0 / 144.0, 1.0);
        assert!(path.last().unwrap().rests_at(400.0));
        let most = path.iter().map(|s| s.at).fold(0.0, f64::max);
        assert!(most > 400.0 && most < 410.0, "overshoot {most}");
    }

    #[test]
    fn spring_does_not_depend_on_the_frame_rate() {
        let slow = run(Spring::still(0.0), 300.0, 0.1, 0.1)[0];
        let fast = *run(Spring::still(0.0), 300.0, 0.01, 0.1).last().unwrap();
        assert!((slow.at - fast.at).abs() < 1e-6 && (slow.speed - fast.speed).abs() < 1e-6);
    }

    #[test]
    fn no_motion_jumps() {
        assert!(Spring::still(1.0).toward(9.0, 0.001, 0.0).rests_at(9.0));
    }

    #[test]
    fn the_pill_floats_and_the_notch_hangs() {
        let content = Size { width: 150.0, height: 20.0 };
        assert_eq!(size(&look(Shape::Pill, true), Face::Rest, content, false), Size { width: 174.0, height: 30.0 });
        assert_eq!(size(&look(Shape::Notch, true), Face::Song, content, false).height, 34.0);
        assert_eq!(size(&look(Shape::Notch, true), Face::Open(Page::Menu), content, true), Size { width: 182.0, height: 52.0 });
        let size = Size { width: 392.0, height: 338.0 };
        assert_eq!(corners(&look(Shape::Pill, true), size), (22.0, 22.0));
        assert_eq!(corners(&look(Shape::Notch, true), size), (0.0, 22.0));
        assert_eq!(corners(&look(Shape::Pill, false), size), (0.0, 0.0));
    }

    #[test]
    fn reads_what_the_shell_sends() {
        let line = r##"{"text":"อา. 27 ธ.ค.","time":"13:10","tabs":{"menu":"a","today":"b","player":"c","notes":"d"},"menu":null,"today":null,"notes":null,"list":null,"sound":null,"popups":[],"level":null,"music":{"title":"a","artist":"","art":"","playing":true,"position":1.5,"length":60,"back":true,"next":true,"seek":true},"muted":"#d8c2bf","accent":"#ffb4ab","accentText":"#2b130b","icon":"","degrees":"25°","label":"x","shape":"notch","round":false,"bar":34,"pace":0.5,"ink":"#1a1110","opacity":0.4,"light":"#f1dedc"}"##;
        let Line::Look(look) = serde_json::from_str(line).unwrap() else { panic!("not a look") };
        assert_eq!((look.shape, look.bar), (Shape::Notch, 34.0));
        assert_eq!(look.music.unwrap().length, 60.0);
        assert!(serde_json::from_str::<Line>("{}").is_err());
        let open = |line| serde_json::from_str::<Line>(line).unwrap();
        assert_eq!(open(r#"{"open":"menu","screen":"A"}"#), Line::Open { open: Some(Page::Menu), screen: "A".into() });
        assert_eq!(open(r#"{"open":null,"screen":""}"#), Line::Open { open: None, screen: "".into() });
    }

    #[test]
    fn what_shows_first() {
        let quiet = look(Shape::Pill, true);
        let song = Look { music: Some(Music::default()), ..quiet.clone() };
        let louder = Look { level: Some(Level::default()), ..song.clone() };
        assert_eq!([&quiet, &song, &louder].map(|look| face(look, None)), [Face::Rest, Face::Song, Face::Level]);
        let player = Face::Open(Page::Player);
        assert_eq!([&quiet, &song, &louder].map(|look| face(look, Some(Page::Player))), [Face::Rest, player, player]);
        assert_eq!(face(&song, Some(Page::Menu)), Face::Song);
        let told = Look { popups: vec![Note::default()], ..louder.clone() };
        assert_eq!((face(&told, None), face(&told, Some(Page::Player))), (Face::Note, player));
        assert_eq!(face(&Look { menu: Some(Menu::default()), ..song }, Some(Page::Menu)), Face::Open(Page::Menu));
    }

    #[test]
    fn a_slider_is_where_it_was_pressed() {
        let room = Size { width: 360.0, height: 40.0 };
        assert_eq!((slab_width(room, 0.0), slab_width(room, 0.5), slab_width(room, 1.0)), (0.0, 200.0, 360.0));
        assert_eq!((slab_part(room, 0.0), slab_part(room, 180.0), slab_part(room, 999.0)), (0.0, 0.5, 1.0));
    }

    #[test]
    fn a_password_is_sent_only_when_it_can_be_right() {
        let ask = Ask { thai: "thai".into(), short: "short".into(), more: "% more".into(), ready: "ready".into(), ..Ask::default() };
        assert_eq!(ask.hint(""), Hint::Plain("short".into()));
        assert_eq!(ask.hint("12345"), Hint::Plain("3 more".into()));
        assert_eq!(ask.hint("12345678"), Hint::Ready("ready".into()));
        assert_eq!(ask.hint("กขคงจฉชซ"), Hint::Warning("thai".into()));
        assert_eq!(Ask { thai_keys: true, ..ask.clone() }.hint(""), Hint::Warning("thai".into()));
        assert_eq!(Ask { thai_keys: true, ..ask }.hint("12345678"), Hint::Ready("ready".into()));
    }

    #[test]
    fn position_moves_only_while_playing() {
        let song = Music { playing: true, position: 10.0, length: 60.0, ..Music::default() };
        assert_eq!((song.position_after(5.0), song.position_after(500.0)), (15.0, 60.0));
        assert_eq!(Music { playing: false, ..song }.position_after(5.0), 10.0);
    }

    #[test]
    fn bars_and_times() {
        assert_eq!(grouped(&[0, 255, 0, 0, 51, 0], 3), [1.0, 0.0, 0.2]);
        assert!(grouped(&[], 3).is_empty());
        assert_eq!([0.0, 65.4, 3723.0, -1.0].map(clock), ["0:00", "1:05", "1:02:03", "0:00"]);
    }
}
