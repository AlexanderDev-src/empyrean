//! Wi-Fi networks or Bluetooth devices, with what an unfolded one offers.
use crate::{
    parts::{self, BackRow, Say},
    shape::{Ask, Body, Group, Hint, List, Look, Row},
};
use gtk4::{self as gtk, gdk, glib, pango, prelude::*};
use std::{
    cell::{Cell, RefCell},
    rc::Rc,
};

const BUSY: &str = "\u{eb44}";
const TALLEST: i32 = 430; // of the list, before it scrolls

/// The field for a password. It stays while its row stays, so a wrong one can be mended.
struct Password {
    all: gtk::Box,
    entry: gtk::PasswordEntry,
    hint: gtk::Label,
    join: gtk::Button,
    ask: Rc<RefCell<Ask>>,
    failure: Rc<RefCell<String>>, // about the one that is in the field, until that is changed
    told: RefCell<String>,        // the last one from the shell, which goes on saying it
}

impl Password {
    fn new(row: &Row, ask: &Ask, say: &Say) -> Self {
        let entry = gtk::PasswordEntry::builder().show_peek_icon(true).placeholder_text(&ask.label).build();
        let hint = wrapped(&["small"]);
        let (cancel_name, join_name) = (parts::label(&["strong"]), parts::label(&["strong"]));
        cancel_name.set_text(&ask.cancel);
        join_name.set_text(&ask.join);
        let nothing: Say = Rc::new(|_| {});
        let join = parts::button(&join_name, &["choice", "first"], &nothing, "");
        let buttons = parts::row(8, &[&parts::button(&cancel_name, &["choice"], say, &format!("tap {}", row.id)), &join]);
        buttons.set_homogeneous(true);
        let all = parts::column(10, &[&entry, &hint, &buttons]);
        let view = Self { all, entry, hint, join, ask: Rc::new(RefCell::new(ask.clone())), failure: Rc::default(), told: RefCell::default() };

        let send: Rc<dyn Fn()> = Rc::new({
            let (entry, ask, say, id) = (view.entry.downgrade(), view.ask.clone(), say.clone(), row.id.clone());
            move || {
                let Some(entry) = entry.upgrade() else { return };
                if let Hint::Ready(_) = ask.borrow().hint(&entry.text()) {
                    // Without spaces, as the shell splits the line there.
                    say(&format!("join {id} {}", glib::Uri::escape_string(&entry.text(), None, true)));
                }
            }
        });
        let on_enter = send.clone();
        view.entry.connect_activate(move |_| on_enter());
        view.join.connect_clicked(move |_| send());
        view.entry.connect_changed({
            let (hint, join, ask, failure) = (view.hint.downgrade(), view.join.downgrade(), view.ask.clone(), view.failure.clone());
            move |entry| {
                failure.take();
                if let (Some(hint), Some(join)) = (hint.upgrade(), join.upgrade()) {
                    tell(entry, &hint, &join, &ask.borrow(), "");
                }
            }
        });
        let keys = gtk::EventControllerKey::new();
        keys.set_propagation_phase(gtk::PropagationPhase::Capture);
        let (say, id) = (say.clone(), row.id.clone());
        keys.connect_key_pressed(move |_, key, _, _| {
            if key != gdk::Key::Escape {
                return glib::Propagation::Proceed;
            }
            say(&format!("tap {id}")); // only folds the row
            glib::Propagation::Stop
        });
        view.entry.add_controller(keys);
        view.entry.connect_map(|entry| {
            entry.grab_focus();
        });
        view
    }

    fn fill(&self, ask: &Ask, failure: &str) {
        self.ask.replace(ask.clone());
        if self.told.replace(failure.to_owned()) != failure && !failure.is_empty() {
            self.failure.replace(failure.to_owned());
            self.entry.grab_focus();
            self.entry.select_region(0, -1);
        }
        tell(&self.entry, &self.hint, &self.join, ask, &self.failure.borrow());
    }
}

impl Password {
    /// Out of sight while it is tried. What was typed stays, to be mended if it was wrong.
    fn wait(&self) {
        self.all.set_visible(false);
        self.told.take();
        self.failure.take();
    }
}

fn tell(entry: &gtk::PasswordEntry, label: &gtk::Label, join: &gtk::Button, ask: &Ask, failure: &str) {
    let hint = ask.hint(&entry.text());
    join.set_sensitive(matches!(hint, Hint::Ready(_)));
    let (text, class) = match &hint {
        _ if !failure.is_empty() => (failure, "failed"),
        Hint::Warning(text) => (text.as_str(), "warning"),
        Hint::Plain(text) | Hint::Ready(text) => (text.as_str(), "muted"),
    };
    label.set_text(text);
    label.set_css_classes(&["small", class]);
    entry.set_css_classes(if failure.is_empty() { &[] } else { &["failed"] });
}

fn wrapped(classes: &[&str]) -> gtk::Label {
    let label = parts::label(classes);
    label.set_wrap(true);
    label.set_wrap_mode(pango::WrapMode::WordChar);
    label.set_max_width_chars(46);
    label.set_xalign(0.0);
    label
}

struct RowView {
    all: gtk::Box,
    icon: gtk::Label,
    label: gtk::Label,
    sub: gtk::Label,
    trailing: gtk::Label,
    mark: gtk::Label,
    body: gtk::Box,
    password: RefCell<Option<Password>>,
    shown: RefCell<Body>,
    say: Say,
}

impl RowView {
    fn new(row: &Row, say: &Say) -> Self {
        let icon = parts::label(&["icon"]);
        icon.set_width_request(20);
        let (label, sub) = (parts::line(&["strong"], 30), parts::line(&["muted", "small"], 40));
        let names = parts::column(0, &[&label, &sub]);
        names.set_hexpand(true);
        names.set_valign(gtk::Align::Center);
        let (trailing, mark) = (parts::label(&["muted"]), parts::label(&["icon", "small-icon", "muted"]));
        let head = parts::row(12, &[&icon, &names, &trailing, &mark]);
        let press = parts::button(&head, &["wide"], say, &format!("tap {}", row.id));
        let body = parts::column(10, &[]);
        body.set_margin_start(12);
        body.set_margin_end(12);
        body.set_margin_bottom(12);
        body.set_margin_top(4);
        let all = parts::column(0, &[&press, &body]);
        Self { all, icon, label, sub, trailing, mark, body, password: RefCell::default(), shown: RefCell::default(), say: say.clone() }
    }

    fn fill(&self, row: &Row, ask: Option<&Ask>) {
        self.icon.set_text(if row.busy { BUSY } else { &row.icon });
        self.icon.set_css_classes(match (row.busy, row.lit) {
            (true, _) => &["icon", "spin"],
            (_, true) => &["fill"],
            _ => &["icon"],
        });
        self.label.set_text(&row.label);
        self.sub.set_text(&row.sub);
        self.sub.set_visible(!row.sub.is_empty());
        self.sub.set_css_classes(if row.failed && !row.sub.is_empty() { &["small", "failed"] } else { &["small", "muted"] });
        for (label, text) in [(&self.trailing, &row.trailing), (&self.mark, &row.mark)] {
            label.set_text(text);
            label.set_visible(!text.is_empty());
        }
        let states = [("lit", row.lit), ("open", row.open)];
        let classes: Vec<_> = ["row"].into_iter().chain(states.iter().filter(|(_, on)| *on).map(|(name, _)| *name)).collect();
        self.all.set_css_classes(&classes);
        self.body.set_visible(row.open);
        self.fill_body(row, ask);
    }

    fn fill_body(&self, row: &Row, ask: Option<&Ask>) {
        if let (true, Some(ask)) = (row.body.password, ask) {
            if self.password.borrow().is_none() {
                parts::clear(&self.body);
                let password = Password::new(row, ask, &self.say);
                self.body.append(&password.all);
                self.password.replace(Some(password));
            }
            if let Some(password) = self.password.borrow().as_ref() {
                self.clear_but(Some(&password.all));
                password.all.set_visible(true);
                password.fill(ask, &row.body.text);
            }
            self.shown.replace(row.body.clone());
            return;
        }
        if row.busy && let Some(password) = self.password.borrow().as_ref() {
            password.wait();
        }
        if !row.busy && self.password.take().is_some() {
            parts::clear(&self.body);
            self.shown.take();
        }
        if *self.shown.borrow() == row.body {
            return;
        }
        self.clear_but(self.password.borrow().as_ref().map(|password| &password.all));
        if !row.body.text.is_empty() {
            let text = wrapped(&["small", "muted"]);
            text.set_text(&row.body.text);
            self.body.append(&text);
        }
        let buttons = parts::row(8, &[]);
        buttons.set_homogeneous(true);
        for choice in &row.body.buttons {
            let name = parts::label(&["strong"]);
            name.set_text(&choice.label);
            let classes: &[&str] = if choice.first { &["choice", "first"] } else { &["choice"] };
            let button = parts::button(&name, classes, &self.say, &format!("press {} {}", row.id, choice.what));
            button.set_hexpand(true);
            buttons.append(&button);
        }
        self.body.append(&buttons);
        self.shown.replace(row.body.clone());
    }

    fn clear_but(&self, keep: Option<&gtk::Box>) {
        let mut child = self.body.first_child();
        while let Some(widget) = child {
            child = widget.next_sibling();
            if keep.is_none_or(|keep| widget != *keep) {
                self.body.remove(&widget);
            }
        }
    }

    fn has(&self, query: &str) -> bool {
        self.label.text().to_lowercase().contains(query)
    }
}

type Views = Vec<(String, Vec<(String, RowView)>)>; // by group, then by row

pub struct ListPage {
    pub page: gtk::Box,
    back: BackRow,
    flip: gtk::Button,
    knob: gtk::Box,
    search: gtk::Entry,
    list: gtk::Box,
    scroll: gtk::ScrolledWindow,
    note: gtk::Label,
    off: gtk::Box,
    off_icon: gtk::Label,
    off_text: gtk::Label,
    off_action: gtk::Label,
    foot: gtk::Button,
    foot_icon: gtk::Label,
    foot_text: gtk::Label,
    key: Rc<RefCell<String>>,
    titles: RefCell<Vec<gtk::Label>>,
    views: RefCell<Views>,
    shown: Cell<bool>,
    say: Say,
}

impl ListPage {
    pub fn new(say: &Say) -> Self {
        let key: Rc<RefCell<String>> = Rc::default();
        // The same page serves both, so what it switches is known only then.
        let switch: Say = Rc::new({
            let (key, say) = (key.clone(), say.clone());
            move |_| say(&format!("tile {}", key.borrow()))
        });
        let back = BackRow::new(say);
        let knob = parts::row(0, &[]);
        knob.set_valign(gtk::Align::Center);
        knob.set_margin_start(4);
        knob.set_margin_end(4);
        let flip = parts::button(&knob, &["flip"], &switch, "");
        flip.set_valign(gtk::Align::Center);
        back.row.append(&flip);

        let search = gtk::Entry::new();
        let again = say.clone();
        search.connect_changed(move |_| again("refill"));
        let list = parts::column(2, &[]);
        let scroll = gtk::ScrolledWindow::builder()
            .child(&list)
            .hscrollbar_policy(gtk::PolicyType::Never)
            .propagate_natural_height(true)
            .max_content_height(TALLEST)
            .build();
        let note = parts::label(&["muted"]);
        note.set_size_request(-1, 120);
        let (off_icon, off_text, off_action) = (parts::label(&["icon", "huge"]), parts::label(&["muted"]), parts::label(&["strong"]));
        let turn_on = parts::button(&off_action, &["choice", "first", "wide"], &switch, "");
        turn_on.set_halign(gtk::Align::Center);
        let off = parts::column(12, &[&off_icon, &off_text, &turn_on]);
        off.set_margin_top(40);
        off.set_margin_bottom(40);
        let (foot_icon, foot_text) = (parts::label(&["icon"]), parts::label(&[]));
        let foot = parts::button(&parts::row(12, &[&foot_icon, &foot_text]), &["wide"], say, "foot");
        let page = parts::column(8, &[&back.row, &search, &scroll, &note, &off, &foot]);
        page.set_size_request(380, -1);
        Self {
            page, back, flip, knob, search, list, scroll, note, off, off_icon, off_text, off_action, foot, foot_icon, foot_text, key,
            titles: RefCell::default(),
            views: RefCell::default(),
            shown: Cell::default(),
            say: say.clone(),
        }
    }

    pub fn fill(&self, look: &Look) {
        let Some(list) = &look.list else {
            // Closed: nothing that was typed stays behind.
            if self.shown.replace(false) {
                self.empty();
            }
            return;
        };
        if self.key.replace(list.key.clone()) != list.key {
            self.empty();
        }
        self.shown.set(true);
        self.back.fill(&list.title);
        self.flip.set_css_classes(if list.on { &["flip", "lit"] } else { &["flip"] });
        self.knob.set_halign(if list.on { gtk::Align::End } else { gtk::Align::Start });
        self.off.set_visible(!list.on);
        self.off_icon.set_text(&list.off.icon);
        self.off_text.set_text(&list.off.text);
        self.off_action.set_text(&list.off.action);
        self.foot.set_visible(list.on && !list.foot.is_empty());
        self.foot_icon.set_text(&list.foot_icon);
        self.foot_text.set_text(&list.foot);
        self.search.set_visible(list.on && !list.search.is_empty());
        self.search.set_placeholder_text(Some(&list.search));
        self.fill_rows(&list.groups, list.ask.as_ref());
        self.filter(list);
    }

    fn empty(&self) {
        parts::clear(&self.list);
        self.views.take();
        self.titles.take();
        self.search.set_text("");
    }

    fn fill_rows(&self, groups: &[Group], ask: Option<&Ask>) {
        let same = {
            let views = self.views.borrow();
            views.len() == groups.len()
                && views.iter().zip(groups).all(|((_, rows), group)| rows.iter().map(|(id, _)| id).eq(group.rows.iter().map(|row| &row.id)))
        };
        if !same {
            let mut old: Vec<_> = self.views.take().into_iter().flat_map(|(_, rows)| rows).collect();
            parts::clear(&self.list);
            self.titles.take();
            let mut take = |row: &Row| match old.iter().position(|(id, _)| *id == row.id) {
                Some(index) => old.swap_remove(index),
                None => (row.id.clone(), RowView::new(row, &self.say)),
            };
            for group in groups {
                let title = parts::label(&["muted", "small", "group"]);
                title.set_xalign(0.0);
                self.list.append(&title);
                let rows: Vec<_> = group.rows.iter().map(&mut take).collect();
                rows.iter().for_each(|(_, view)| self.list.append(&view.all));
                self.titles.borrow_mut().push(title);
                self.views.borrow_mut().push((group.title.clone(), rows));
            }
        }
        for (((_, rows), title), group) in self.views.borrow().iter().zip(self.titles.borrow().iter()).zip(groups) {
            title.set_text(&group.title);
            rows.iter().zip(&group.rows).for_each(|((_, view), row)| view.fill(row, ask));
        }
    }

    fn filter(&self, list: &List) {
        let query = self.search.text().trim().to_lowercase();
        let mut any = false;
        for ((name, rows), title) in self.views.borrow().iter().zip(self.titles.borrow().iter()) {
            let mut here = false;
            for (_, view) in rows {
                let fits = view.has(&query);
                view.all.set_visible(fits);
                here |= fits;
            }
            title.set_visible(here && !name.is_empty());
            any |= here;
        }
        self.scroll.set_visible(list.on && any);
        self.note.set_visible(list.on && !any);
        self.note.set_text(if query.is_empty() { &list.empty } else { &list.missing });
    }
}
