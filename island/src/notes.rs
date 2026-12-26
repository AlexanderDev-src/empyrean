//! Notifications: the ones that pop out, and the page with all of them.
use crate::{
    parts::{self, Say, TabRow},
    shape::{Look, Note, Notes, Page, Pile},
    sources,
};
use gtk4::{self as gtk, glib, pango, prelude::*};
use std::cell::RefCell;

const DOWN: &str = "\u{e136}";
const WARNING: &str = "\u{e4e0}";
const TALLEST: i32 = 520; // of the list, before it scrolls

#[derive(Clone, Copy)]
struct Style {
    picture: i32,
    lines: i32,
}

const POPUP: Style = Style { picture: 36, lines: 4 };
const LISTED: Style = Style { picture: 24, lines: 6 };

fn picture(note: &Note, size: i32) -> gtk::Overlay {
    let sign = parts::label(&["fill"]);
    sign.set_text(&note.icon);
    let image = gtk::Image::builder().pixel_size(size).overflow(gtk::Overflow::Hidden).build();
    let place = gtk::Overlay::builder().child(&sign).valign(gtk::Align::Start).css_classes(["picture"]).build();
    place.set_size_request(size, size);
    place.add_overlay(&image);
    match (note.picture.strip_prefix("icon:"), note.picture.starts_with("file://")) {
        (Some(name), _) => {
            image.set_icon_name(Some(name));
            sign.set_visible(false);
        }
        (None, true) => {
            let (image, sign, uri) = (image.downgrade(), sign.downgrade(), note.picture.clone());
            glib::spawn_future_local(async move {
                let cover = sources::cover(uri).await;
                if let (Some(cover), Some(image), Some(sign)) = (cover, image.upgrade(), sign.upgrade()) {
                    image.set_paintable(Some(&cover));
                    sign.set_visible(false);
                }
            });
        }
        (None, false) => {
            if size == POPUP.picture {
                place.add_css_class("sign");
            }
        }
    }
    place
}

fn card(note: &Note, style: Style, say: &Say) -> gtk::Box {
    let (app, time) = (parts::line(&["muted", "small"], 30), parts::label(&["muted", "small"]));
    app.set_text(&note.app);
    app.set_hexpand(true);
    time.set_text(&note.time);
    let title = parts::line(&["strong"], 34);
    title.set_text(&note.title);
    let head = parts::row(6, &[&title]);
    if note.urgent {
        let warning = parts::label(&["icon", "urgent"]);
        warning.set_text(WARNING);
        head.prepend(&warning);
        title.add_css_class("urgent");
    }
    let words = parts::column(2, &[&parts::row(8, &[&app, &time]), &head]);
    words.set_hexpand(true);
    if !note.body.is_empty() {
        let body = parts::line(&["muted", "body"], 38);
        body.set_wrap(true);
        body.set_wrap_mode(pango::WrapMode::WordChar);
        body.set_lines(style.lines);
        body.set_text(&note.body);
        words.append(&body);
    }
    if !note.actions.is_empty() {
        let actions = gtk::FlowBox::builder().selection_mode(gtk::SelectionMode::None).column_spacing(8).row_spacing(8).margin_top(8).build();
        actions.set_max_children_per_line(3);
        for (index, action) in note.actions.iter().enumerate() {
            let name = parts::line(&[], 26);
            name.set_text(action);
            name.set_halign(gtk::Align::Center);
            let classes: &[&str] = if index == 0 { &["act", "first"] } else { &["act"] };
            actions.append(&parts::button(&name, classes, say, &format!("act {} {index}", note.id)));
        }
        words.append(&actions);
    }

    let card = parts::row(12, &[&picture(note, style.picture), &words]);
    card.set_cursor_from_name(Some("pointer"));
    let click = gtk::GestureClick::new();
    let (say, what) = (say.clone(), format!("note {}", note.id));
    click.connect_released(move |_, _, _, _| say(&what));
    card.add_controller(click);
    card
}

/// Those that came a moment ago, newest first.
pub struct Popups {
    pub all: gtk::Box,
    shown: RefCell<Vec<(Note, gtk::Box)>>,
    say: Say,
}

impl Popups {
    pub fn new(say: &Say) -> Self {
        let all = parts::column(14, &[]);
        all.set_size_request(360, -1);
        Self { all, shown: RefCell::default(), say: say.clone() }
    }

    pub fn fill(&self, notes: &[Note]) {
        // The last ones stay to fade away with the island.
        if notes.is_empty() || self.shown.borrow().iter().map(|(note, _)| note).eq(notes) {
            return;
        }
        parts::clear(&self.all);
        let old = self.shown.take();
        let next: Vec<_> = notes
            .iter()
            .map(|note| {
                let same = old.iter().find(|(before, _)| before == note).map(|(_, card)| card.clone());
                (note.clone(), same.unwrap_or_else(|| card(note, POPUP, &self.say)))
            })
            .collect();
        next.iter().for_each(|(_, card)| self.all.append(card));
        self.shown.replace(next);
    }
}

pub struct NotesPage {
    pub page: gtk::Box,
    tabs: TabRow,
    quiet: gtk::Button,
    quiet_name: gtk::Label,
    clear: gtk::Button,
    clear_name: gtk::Label,
    empty: gtk::Label,
    list: gtk::Box,
    scroll: gtk::ScrolledWindow,
    shown: RefCell<Option<Notes>>,
    say: Say,
}

impl NotesPage {
    pub fn new(say: &Say) -> Self {
        let tabs = TabRow::new(Page::Notes, say);
        let (quiet_name, clear_name) = (parts::label(&[]), parts::label(&[]));
        let quiet = parts::button(&quiet_name, &["act"], say, "tile dnd");
        let clear = parts::button(&clear_name, &["act"], say, "clear");
        let head = parts::row(8, &[&quiet, &clear]);
        head.set_halign(gtk::Align::End);
        let empty = parts::label(&["muted"]);
        empty.set_size_request(-1, 120);
        let list = parts::column(8, &[]);
        let scroll = gtk::ScrolledWindow::builder()
            .child(&list)
            .hscrollbar_policy(gtk::PolicyType::Never)
            .propagate_natural_height(true)
            .max_content_height(TALLEST)
            .build();
        let page = parts::column(12, &[&tabs.row, &head, &empty, &scroll]);
        page.set_size_request(400, -1);
        Self { page, tabs, quiet, quiet_name, clear, clear_name, empty, list, scroll, shown: RefCell::default(), say: say.clone() }
    }

    pub fn fill(&self, look: &Look) {
        self.tabs.fill(&look.tabs, look.music.is_some());
        let Some(notes) = &look.notes else { return };
        if self.shown.borrow().as_ref() == Some(notes) {
            return;
        }
        self.shown.replace(Some(notes.clone()));
        self.quiet_name.set_text(&notes.quiet);
        self.quiet.set_css_classes(if notes.dnd { &["act", "on"] } else { &["act"] });
        self.clear_name.set_text(&notes.clear);
        self.clear.set_sensitive(notes.empty.is_empty());
        self.empty.set_text(&notes.empty);
        self.empty.set_visible(!notes.empty.is_empty());
        self.scroll.set_visible(notes.empty.is_empty());
        parts::clear(&self.list);
        for (day_index, day) in notes.days.iter().enumerate() {
            let name = parts::line(&["muted", "small"], 30);
            name.set_text(&day.day);
            self.list.append(&name);
            for (index, pile) in day.apps.iter().enumerate() {
                self.add_pile(pile, &format!("fold {day_index} {index}"));
            }
        }
    }

    fn add_pile(&self, pile: &Pile, fold: &str) {
        for note in &pile.notes {
            let card = card(note, LISTED, &self.say);
            card.add_css_class("card");
            self.list.append(&card);
        }
        if !pile.more.is_empty() {
            let (name, arrow) = (parts::line(&["muted"], 38), parts::label(&["icon", "small-icon", "muted"]));
            name.set_text(&pile.more);
            name.set_hexpand(true);
            arrow.set_text(if pile.open { "\u{e13c}" } else { DOWN });
            self.list.append(&parts::button(&parts::row(8, &[&name, &arrow]), &["wide"], &self.say, fold));
        }
    }
}
