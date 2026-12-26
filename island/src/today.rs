//! The page with the month, the weather and what is on the chosen day.
use crate::{
    parts::{self, Say, TabRow},
    shape::{Day, Event, Look, Page, Sky, Today},
};
use gtk4::{self as gtk, glib, prelude::*};
use std::{cell::Cell, cell::RefCell, rc::Rc};

const LEFT: &str = "\u{e138}";
const RIGHT: &str = "\u{e13a}";
const CALENDAR: &str = "\u{e10a}";
const FULL: &str = "\u{e0a2}";
const DAYS: usize = 42;

struct DayView {
    button: gtk::Button,
    number: gtk::Label,
    marks: gtk::Label,
    day: Rc<Cell<i64>>,
}

pub struct TodayPage {
    pub page: gtk::Box,
    tabs: TabRow,
    month: gtk::Label,
    back: gtk::Button,
    heads: Vec<gtk::Label>,
    cells: Vec<DayView>,
    time: gtk::Label,
    date: gtk::Label,
    sky: gtk::Box,
    heading: gtk::Label,
    events: gtk::Box,
    note: gtk::Label,
    warning: gtk::Label,
    shown: RefCell<Option<Today>>,
}

/// Small dots in the colors of the calendars.
fn dots(colors: &[String]) -> String {
    colors.iter().map(|color| format!("<span color=\"{}\">•</span>", glib::markup_escape_text(color))).collect()
}

fn cell(say: &Say) -> DayView {
    let (number, marks) = (parts::label(&[]), parts::label(&["marks"]));
    let inside = gtk::Overlay::builder().child(&number).build();
    marks.set_valign(gtk::Align::End);
    inside.add_overlay(&marks);
    let day: Rc<Cell<i64>> = Rc::default();
    let button = gtk::Button::builder().child(&inside).css_classes(["day"]).halign(gtk::Align::Center).build();
    let (say, which) = (say.clone(), day.clone());
    button.connect_clicked(move |_| say(&format!("day {}", which.get())));
    DayView { button, number, marks, day }
}

fn wrapped(classes: &[&str]) -> gtk::Label {
    let label = parts::label(classes);
    label.set_wrap(true);
    label.set_max_width_chars(34);
    label.set_xalign(0.0);
    label
}

impl TodayPage {
    pub fn new(say: &Say) -> Self {
        let tabs = TabRow::new(Page::Today, say);
        let month = parts::label(&["title"]);
        month.set_hexpand(true);
        month.set_xalign(0.0);
        let back = parts::icon_button(CALENDAR, "Today", say, "month 0");
        let head = parts::row(2, &[
            &month,
            &back,
            &parts::icon_button(LEFT, "Previous month", say, "month -1"),
            &parts::icon_button(RIGHT, "Next month", say, "month 1"),
            &parts::icon_button(FULL, "Full screen", say, "calendar"),
        ]);
        let grid = gtk::Grid::builder().column_homogeneous(true).row_spacing(2).build();
        let heads: Vec<_> = (0..7).map(|_| parts::label(&["muted", "small"])).collect();
        (0..).zip(&heads).for_each(|(column, head)| grid.attach(head, column, 0, 1, 1));
        let cells: Vec<_> = (0..DAYS).map(|_| cell(say)).collect();
        (0..).zip(&cells).for_each(|(index, cell)| grid.attach(&cell.button, index % 7, 1 + index / 7, 1, 1));
        let left = parts::column(6, &[&head, &grid]);
        left.set_size_request(290, -1);

        let (sky, heading, events) = (parts::column(8, &[]), parts::line(&["muted", "small"], 34), parts::column(8, &[]));
        let (note, warning) = (wrapped(&["muted", "small"]), wrapped(&["warning", "small"]));
        let (time, date) = (parts::line(&["clock"], -1), parts::line(&["muted"], 34));
        let right = parts::column(10, &[&parts::column(0, &[&time, &date]), &sky, &heading, &events, &note, &warning]);
        right.set_size_request(260, -1);
        let page = parts::column(12, &[&tabs.row, &parts::row(24, &[&left, &right])]);
        Self { page, tabs, month, back, heads, cells, time, date, sky, heading, events, note, warning, shown: RefCell::default() }
    }

    pub fn fill(&self, look: &Look) {
        self.tabs.fill(&look.tabs, look.music.is_some());
        let Some(today) = &look.today else { return };
        if self.shown.borrow().as_ref() == Some(today) {
            return;
        }
        self.shown.replace(Some(today.clone()));
        self.time.set_text(&today.time);
        self.date.set_text(&today.date);
        self.month.set_text(&today.month);
        self.back.set_visible(today.away);
        self.heads.iter().zip(&today.heads).for_each(|(label, head)| label.set_text(head));
        self.cells.iter().zip(&today.cells).for_each(|(cell, day)| cell.fill(day));
        parts::clear(&self.sky);
        if let Some(sky) = &today.sky {
            fill_sky(&self.sky, sky);
        }
        self.heading.set_text(&today.heading);
        parts::clear(&self.events);
        today.events.iter().for_each(|event| self.events.append(&event_row(event)));
        for (label, text) in [(&self.note, &today.note), (&self.warning, &today.warning)] {
            label.set_text(text);
            label.set_visible(!text.is_empty());
        }
    }
}

impl DayView {
    fn fill(&self, day: &Day) {
        self.day.set(day.day);
        self.number.set_text(&day.number);
        self.marks.set_markup(&dots(&day.marks));
        let states = [("now", day.now), ("chosen", day.chosen), ("out", day.out)];
        let classes: Vec<_> = ["day"].into_iter().chain(states.iter().filter(|(_, on)| *on).map(|(name, _)| *name)).collect();
        self.button.set_css_classes(&classes);
    }
}

fn text(classes: &[&str], letters: i32, text: &str) -> gtk::Label {
    let label = parts::line(classes, letters);
    label.set_text(text);
    label
}

fn fill_sky(parent: &gtk::Box, sky: &Sky) {
    let names = parts::column(2, &[&text(&["strong"], 18, &sky.text), &text(&["muted", "small"], 20, &sky.place)]);
    names.set_valign(gtk::Align::Center);
    parent.append(&parts::row(12, &[&text(&["fill", "huge"], -1, &sky.icon), &text(&["huge-text"], -1, &sky.degrees), &names]));
    let days = parts::row(0, &[]);
    days.set_homogeneous(true);
    for day in &sky.days {
        let column = parts::column(2, &[&text(&["muted", "small"], -1, &day.name), &text(&["icon"], -1, &day.icon), &text(&["small"], -1, &day.range)]);
        column.set_halign(gtk::Align::Center);
        let mut child = column.first_child();
        while let Some(label) = child {
            label.set_halign(gtk::Align::Center);
            child = label.next_sibling();
        }
        days.append(&column);
    }
    parent.append(&days);
}

fn event_row(event: &Event) -> gtk::Box {
    let mark = parts::label(&[]);
    mark.set_markup(&format!("<span color=\"{}\">▍</span>", glib::markup_escape_text(&event.color)));
    parts::row(6, &[&mark, &parts::column(0, &[&text(&["strong"], 30, &event.title), &text(&["muted", "small"], 34, &event.detail)])])
}
