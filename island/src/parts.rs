//! Shorthand for putting GTK widgets together.
use crate::shape::{Page, Tabs};
use gtk4::{self as gtk, gdk, gio, pango, prelude::*};
use std::rc::Rc;

/// Told what was pressed, in words such as "tile wifi".
pub type Say = Rc<dyn Fn(&str)>;

pub fn label(classes: &[&str]) -> gtk::Label {
    gtk::Label::builder().css_classes(classes.to_vec()).build()
}

pub fn line(classes: &[&str], letters: i32) -> gtk::Label {
    let label = label(classes);
    label.set_ellipsize(pango::EllipsizeMode::End);
    label.set_max_width_chars(letters);
    label.set_xalign(0.0);
    label
}

pub fn row(spacing: i32, children: &[&dyn AsRef<gtk::Widget>]) -> gtk::Box {
    let row = gtk::Box::new(gtk::Orientation::Horizontal, spacing);
    children.iter().for_each(|child| row.append(child.as_ref()));
    row
}

pub fn column(spacing: i32, children: &[&dyn AsRef<gtk::Widget>]) -> gtk::Box {
    let column = row(spacing, children);
    column.set_orientation(gtk::Orientation::Vertical);
    column
}

pub fn button(child: &impl IsA<gtk::Widget>, classes: &[&str], say: &Say, what: &str) -> gtk::Button {
    let button = gtk::Button::builder().child(child).css_classes(classes.to_vec()).build();
    let (say, what) = (say.clone(), what.to_owned());
    button.connect_clicked(move |_| say(&what));
    button
}

pub fn icon_button(icon: &str, name: &str, say: &Say, what: &str) -> gtk::Button {
    let symbol = label(&["icon"]);
    symbol.set_text(icon);
    let button = button(&symbol, &["round"], say, what);
    button.update_property(&[gtk::accessible::Property::Label(name)]);
    button
}

pub fn clear(parent: &impl IsA<gtk::Widget>) {
    while let Some(child) = parent.first_child() {
        child.unparent();
    }
}

/// The icon of an app, by name or as a file.
pub fn app_icon(name: &str, size: i32, scale: i32) -> Option<gdk::Paintable> {
    if name.is_empty() {
        return None;
    }
    if name.starts_with('/') {
        return Some(gtk::IconPaintable::for_file(&gio::File::for_path(name), size, scale).upcast());
    }
    let theme = gtk::IconTheme::for_display(&gdk::Display::default()?);
    let flags = gtk::IconLookupFlags::empty();
    theme.has_icon(name).then(|| theme.lookup_icon(name, &[], size, scale, gtk::TextDirection::Ltr, flags).upcast())
}

/// The top of a page behind the menu: back, its name, and what goes at the end.
pub struct BackRow {
    pub row: gtk::Box,
    title: gtk::Label,
}

impl BackRow {
    pub fn new(say: &Say) -> Self {
        let title = label(&["title"]);
        title.set_hexpand(true);
        title.set_xalign(0.0);
        let row = row(4, &[&icon_button("\u{e058}", "Back", say, "page menu"), &title]);
        Self { row, title }
    }

    pub fn fill(&self, title: &str) {
        self.title.set_text(title);
    }
}

/// The row at the top of every other page.
pub struct TabRow {
    pub row: gtk::Box,
    pages: Vec<(Page, gtk::Button, gtk::Label)>,
}

impl TabRow {
    pub fn new(here: Page, say: &Say) -> Self {
        let pages: Vec<_> = Page::TABS
            .into_iter()
            .map(|page| {
                let name = label(&[]);
                let classes: &[&str] = if page == here { &["tab", "here"] } else { &["tab"] };
                (page, button(&name, classes, say, &format!("page {}", page.name())), name)
            })
            .collect();
        let row = row(4, &[]);
        pages.iter().for_each(|(_, button, _)| row.append(button));
        Self { row, pages }
    }

    pub fn fill(&self, tabs: &Tabs, music: bool) {
        for (page, button, name) in &self.pages {
            name.set_text(match page {
                Page::Menu => &tabs.menu,
                Page::Today => &tabs.today,
                Page::Player => &tabs.player,
                Page::Notes => &tabs.notes,
                Page::Wifi | Page::Bluetooth | Page::Sound => "",
            });
            button.set_visible(*page != Page::Player || music);
        }
    }
}
