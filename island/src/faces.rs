//! What is inside the island: one box for each face, filled from a `Look`.
use crate::{
    draw::{Bars, Track},
    list::ListPage,
    menu::MenuPage,
    notes::{NotesPage, Popups},
    parts::{self, Say, TabRow},
    shape::{self, Face, Level, Look, Music, Page},
    sound::SoundPage,
    sources,
    today::TodayPage,
};
use gtk4::{self as gtk, glib, prelude::*};
use std::cell::{Cell, RefCell};

const BACK: &str = "\u{e5a4}";
const PLAY: &str = "\u{e3d0}";
const PAUSE: &str = "\u{e39e}";
const NEXT: &str = "\u{e5a6}";

fn art(size: i32) -> gtk::Image {
    gtk::Image::builder().pixel_size(size).css_classes(["art"]).valign(gtk::Align::Center).overflow(gtk::Overflow::Hidden).build()
}

fn control(icon: &str, say: &Say, what: &str) -> gtk::Button {
    let symbol = parts::label(&["fill"]);
    symbol.set_text(icon);
    parts::button(&symbol, &["round"], say, what)
}

pub struct Faces {
    pub menu: MenuPage,
    today: TodayPage,
    notes: NotesPage,
    list: ListPage, // both Wi-Fi and Bluetooth
    sound: SoundPage,
    popups: Popups,
    rest: gtk::Box,
    text: gtk::Label,
    icon: gtk::Label,
    degrees: gtk::Label,

    song: gtk::Box,
    song_art: gtk::Image,
    song_title: gtk::Label,
    song_bars: Bars,
    pub song_time: gtk::Label,

    level: gtk::Box,
    level_icon: gtk::Label,
    level_track: Track,
    level_text: gtk::Label,

    player: gtk::Box,
    tabs: TabRow,
    art: gtk::Image,
    title: gtk::Label,
    artist: gtk::Label,
    bars: Bars,
    timeline: gtk::Box,
    pub track: Track,
    passed: gtk::Label,
    length: gtk::Label,
    back: gtk::Button,
    toggle: gtk::Button,
    next: gtk::Button,

    music: RefCell<Music>,
    heard_at: Cell<i64>, // when `music` arrived, microseconds
}

impl Faces {
    pub fn new(say: &Say) -> Self {
        let (text, icon, degrees) = (parts::label(&[]), parts::label(&["icon"]), parts::label(&[]));
        icon.set_margin_start(6);
        let rest = parts::row(6, &[&text, &icon, &degrees]);

        let (song_art, song_title, song_bars, song_time) = (art(20), parts::line(&[], 24), Bars::new(5, 16), parts::label(&[]));
        // The time comes first and apart: after the title it looks like the length of the song.
        let apart = gtk::Box::builder().css_classes(["apart"]).valign(gtk::Align::Center).build();
        let song = parts::row(10, &[&song_time, &apart, &song_art, &song_title, &song_bars]);

        let (level_icon, level_track, level_text) = (parts::label(&["fill"]), Track::new(150, 16), parts::label(&[]));
        level_text.set_width_chars(5);
        level_text.set_xalign(1.0);
        let level = parts::row(12, &[&level_icon, &level_track, &level_text]);

        let (art, title, artist, bars) = (art(60), parts::line(&["title"], 24), parts::line(&["muted"], 26), Bars::new(12, 32));
        let names = parts::column(4, &[&title, &artist]);
        names.set_valign(gtk::Align::Center);
        names.set_hexpand(true);
        let head = parts::row(14, &[&art, &names, &bars]);
        let (passed, length, track) = (parts::label(&["muted"]), parts::label(&["muted"]), Track::new(-1, 20));
        length.set_hexpand(true);
        length.set_xalign(1.0);
        track.set_cursor_from_name(Some("pointer"));
        let timeline = parts::column(2, &[&track, &parts::row(0, &[&passed, &length])]);
        let (back, toggle, next) = (control(BACK, say, "back"), control(PAUSE, say, "toggle"), control(NEXT, say, "next"));
        let controls = parts::row(16, &[&back, &toggle, &next]);
        controls.set_halign(gtk::Align::Center);
        let tabs = TabRow::new(Page::Player, say);
        let player = parts::column(12, &[&tabs.row, &head, &timeline, &controls]);
        player.set_size_request(360, -1);

        Self {
            menu: MenuPage::new(say),
            today: TodayPage::new(say),
            notes: NotesPage::new(say),
            list: ListPage::new(say),
            sound: SoundPage::new(say),
            popups: Popups::new(say),
            tabs,
            rest, text, icon, degrees,
            song, song_art, song_title, song_bars, song_time,
            level, level_icon, level_track, level_text,
            player, art, title, artist, bars, timeline, track, passed, length, back, toggle, next,
            music: RefCell::default(),
            heard_at: Cell::default(),
        }
    }

    pub fn all(&self) -> [&gtk::Box; 10] {
        [&self.rest, &self.song, &self.level, &self.player, &self.menu.page, &self.today.page, &self.notes.page, &self.list.page, &self.sound.page, &self.popups.all]
    }

    pub fn of(&self, face: Face) -> &gtk::Box {
        match face {
            Face::Rest => &self.rest,
            Face::Song => &self.song,
            Face::Level => &self.level,
            Face::Open(Page::Player) => &self.player,
            Face::Open(Page::Menu) => &self.menu.page,
            Face::Open(Page::Today) => &self.today.page,
            Face::Open(Page::Notes) => &self.notes.page,
            Face::Open(Page::Wifi | Page::Bluetooth) => &self.list.page,
            Face::Open(Page::Sound) => &self.sound.page,
            Face::Note => &self.popups.all,
        }
    }

    pub fn fill(&self, look: &Look) {
        self.text.set_text(&look.text);
        self.icon.set_text(&look.icon);
        self.degrees.set_text(&look.degrees);
        for label in [&self.icon, &self.degrees] {
            label.set_visible(!look.degrees.is_empty());
        }
        self.song_time.set_text(&look.time);
        self.tabs.fill(&look.tabs, true);
        self.menu.fill(look);
        self.today.fill(look);
        self.notes.fill(look);
        self.list.fill(look);
        self.sound.fill(look);
        self.popups.fill(&look.popups);
        if let Some(level) = &look.level {
            self.fill_level(level);
        }
        if let Some(music) = &look.music {
            self.fill_music(music);
        }
    }

    fn fill_level(&self, level: &Level) {
        self.level_icon.set_text(&level.icon);
        self.level_text.set_text(&level.text);
        self.level_track.set(level.part);
        for (class, on) in [("off", level.off), ("over", level.over)] {
            if on { self.level_track.add_css_class(class) } else { self.level_track.remove_css_class(class) }
        }
    }

    fn fill_music(&self, music: &Music) {
        let before = self.music.replace(music.clone());
        self.heard_at.set(glib::monotonic_time());
        self.song_title.set_text(&music.title);
        self.title.set_text(&music.title);
        self.artist.set_text(&music.artist);
        self.artist.set_visible(!music.artist.is_empty());
        self.timeline.set_visible(music.length > 0.0);
        self.length.set_text(&shape::clock(music.length));
        self.back.set_sensitive(music.back);
        self.next.set_sensitive(music.next);
        self.track.set_can_target(music.seek);
        if let Some(icon) = self.toggle.child().and_downcast::<gtk::Label>() {
            icon.set_text(if music.playing { PAUSE } else { PLAY });
        }
        self.tick();
        if !music.playing {
            self.hear(&[]);
        }
        // Some players use one file for every song.
        if (&before.title, &before.art) != (&music.title, &music.art) {
            self.load_cover(music.clone());
        }
    }

    fn load_cover(&self, music: Music) {
        let images = [self.song_art.downgrade(), self.art.downgrade()];
        let title = self.title.downgrade();
        glib::spawn_future_local(async move {
            let cover = sources::cover(music.art).await;
            if title.upgrade().is_none_or(|title| title.text() != music.title) {
                return; // the next song has started
            }
            for image in images.iter().filter_map(|image| image.upgrade()) {
                image.set_paintable(cover.as_ref());
            }
        });
    }

    /// Where the song is by now.
    pub fn tick(&self) {
        let music = self.music.borrow();
        let position = music.position_after((glib::monotonic_time() - self.heard_at.get()) as f64 / 1e6);
        self.passed.set_text(&shape::clock(position));
        self.track.set(if music.length > 0.0 { position / music.length } else { 0.0 });
    }

    pub fn length(&self) -> f64 {
        self.music.borrow().length
    }

    /// New levels of the sound, or none for silence.
    pub fn hear(&self, levels: &[u8]) {
        for bars in [&self.song_bars, &self.bars].into_iter().filter(|bars| bars.is_mapped() || levels.is_empty()) {
            let next = shape::grouped(levels, bars.count());
            bars.set(if next.is_empty() { vec![0.0; bars.count()] } else { next });
        }
    }
}
