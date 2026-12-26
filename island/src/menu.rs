//! The page with switches, sliders and the power buttons.
use crate::{
    draw::Slab,
    parts::{self, Say, TabRow},
    shape::{Act, Look, Menu, Page, Tile},
    slides::Slides,
};
use gtk4::{self as gtk, gdk, glib, prelude::*};
use std::{
    cell::{Cell, RefCell},
    rc::Rc,
};

const GEAR: &str = "\u{e272}";
const POWER: &str = "\u{e3da}";
const MORE: &str = "\u{e13a}";
const HOLD: f64 = 0.8; // seconds

struct TileView {
    all: gtk::Box,
    icon: gtk::Label,
    label: gtk::Label,
    detail: gtk::Label,
}

impl TileView {
    fn new(tile: &Tile, say: &Say) -> Self {
        let (icon, label, detail) = (parts::label(&["icon"]), parts::line(&["strong"], 13), parts::line(&["muted", "small"], 13));
        let names = parts::column(0, &[&label, &detail]);
        names.set_valign(gtk::Align::Center);
        let inside = parts::row(12, &[&icon, &names]);
        let press = parts::button(&inside, &["wide"], say, &format!("tile {}", tile.key));
        press.set_hexpand(true);
        let all = parts::row(0, &[&press]);
        all.set_css_classes(&["tile"]);
        all.set_overflow(gtk::Overflow::Hidden);
        if tile.more {
            let arrow = parts::label(&["icon", "small-icon"]);
            arrow.set_text(MORE);
            all.append(&parts::button(&arrow, &["arrow"], say, &format!("more {}", tile.key)));
        }
        Self { all, icon, label, detail }
    }

    fn fill(&self, tile: &Tile) {
        self.icon.set_text(&tile.icon);
        self.icon.set_css_classes(if tile.lit { &["fill"] } else { &["icon"] });
        self.label.set_text(&tile.label);
        self.detail.set_text(&tile.detail);
        self.all.set_css_classes(if tile.lit { &["tile", "lit"] } else { &["tile"] });
        self.all.set_sensitive(tile.enabled);
    }
}

pub struct MenuPage {
    pub page: gtk::Box,
    tabs: TabRow,
    grid: gtk::Grid,
    tiles: RefCell<Vec<TileView>>,
    sliders: Slides,
    battery: gtk::Label,
    charge: gtk::Label,
    acts: gtk::Grid,
    hold: Slab,
    pub power: gtk::Box,
    shown: RefCell<Menu>,
    say: Say,
}

fn keys(menu: &Menu) -> Vec<String> {
    menu.tiles.iter().map(|tile| &tile.key).chain(menu.power.iter().map(|act| &act.key)).cloned().collect()
}

impl MenuPage {
    pub fn new(say: &Say) -> Self {
        let tabs = TabRow::new(Page::Menu, say);
        let grid = gtk::Grid::builder().row_spacing(8).column_spacing(8).column_homogeneous(true).build();
        let sliders = Slides::new(say);
        let (battery, charge) = (parts::label(&[]), parts::label(&["muted"]));
        charge.set_hexpand(true);
        charge.set_xalign(0.0);
        let acts = gtk::Grid::builder().row_spacing(8).column_spacing(8).column_homogeneous(true).build();
        let hold = Slab::new(44);
        let power = parts::column(8, &[&acts, &hold]);
        power.set_visible(false);
        let more: Say = Rc::new({
            let power = power.downgrade();
            let say = say.clone();
            move |_| {
                if let Some(power) = power.upgrade() {
                    power.set_visible(!power.is_visible());
                    say("resize");
                }
            }
        });
        let foot = parts::row(8, &[
            &battery,
            &charge,
            &parts::icon_button(GEAR, "Settings", say, "settings"),
            &parts::icon_button(POWER, "Power", &more, ""),
        ]);
        let page = parts::column(12, &[&tabs.row, &grid, &sliders.all, &foot, &power]);
        page.set_size_request(360, -1);
        hold_to(&hold, say);
        Self {
            page, tabs, grid, sliders, battery, charge, acts, hold, power,
            tiles: RefCell::default(),
            shown: RefCell::default(),
            say: say.clone(),
        }
    }

    pub fn fill(&self, look: &Look) {
        self.tabs.fill(&look.tabs, look.music.is_some());
        let Some(menu) = &look.menu else { return };
        if keys(menu) != keys(&self.shown.borrow()) {
            self.build(menu);
        }
        self.shown.replace(menu.clone());
        self.tiles.borrow().iter().zip(&menu.tiles).for_each(|(view, tile)| view.fill(tile));
        self.sliders.fill(&menu.slides, look);
        let color = |text: &str| gdk::RGBA::parse(text).unwrap_or(gdk::RGBA::WHITE);
        self.battery.set_text(&menu.battery);
        self.charge.set_text(&menu.charge);
        let ink = color(&look.ink);
        self.hold.change(|look| {
            look.icon = POWER.into();
            look.start.clone_from(&menu.hold);
            (look.fill, look.outside) = (color(crate::ALERT), color(crate::ALERT));
            look.inside = ink;
        });
    }

    fn build(&self, menu: &Menu) {
        parts::clear(&self.grid);
        parts::clear(&self.acts);
        let tiles: Vec<_> = menu.tiles.iter().map(|tile| TileView::new(tile, &self.say)).collect();
        for (index, tile) in (0..).zip(&tiles) {
            self.grid.attach(&tile.all, index % 2, index / 2, 1, 1);
        }
        for (index, act) in (0..).zip(&menu.power) {
            self.acts.attach(&self.act(act), index % 2, index / 2, 1, 1);
        }
        self.tiles.replace(tiles);
    }

    fn act(&self, act: &Act) -> gtk::Button {
        let (icon, name) = (parts::label(&["icon"]), parts::label(&["strong"]));
        icon.set_text(&act.icon);
        name.set_text(&act.label);
        parts::button(&parts::row(10, &[&icon, &name]), &["wide", "tile"], &self.say, &format!("power {}", act.key))
    }
}

/// Turns the computer off only after it was held long enough.
fn hold_to(slab: &Slab, say: &Say) {
    let since: Rc<Cell<Option<i64>>> = Rc::default();
    let start: Rc<dyn Fn(&Slab)> = Rc::new({
        let (since, say) = (since.clone(), say.clone());
        move |slab| {
            if since.replace(Some(since.get().unwrap_or_else(glib::monotonic_time))).is_some() {
                return; // a key that repeats
            }
            let (since, say) = (since.clone(), say.clone());
            slab.add_tick_callback(move |slab, _| {
                let part = since.get().map_or(0.0, |since| (glib::monotonic_time() - since) as f64 / 1e6 / HOLD);
                slab.change(|look| look.part = part.min(1.0));
                if part >= 1.0 {
                    since.set(None);
                    slab.change(|look| look.part = 0.0);
                    say("power off");
                }
                if since.get().is_some() { glib::ControlFlow::Continue } else { glib::ControlFlow::Break }
            });
        }
    });
    let press = gtk::GestureClick::new();
    let (weak, go) = (slab.downgrade(), start.clone());
    press.connect_pressed(move |press, _, _, _| {
        press.set_state(gtk::EventSequenceState::Claimed);
        if let Some(slab) = weak.upgrade() {
            go(&slab);
        }
    });
    let stop = since.clone();
    press.connect_end(move |_, _| stop.set(None));
    slab.add_controller(press);

    let away = gtk::EventControllerMotion::new();
    let stop = since.clone();
    away.connect_leave(move |_| stop.set(None));
    slab.add_controller(away);

    let keys = gtk::EventControllerKey::new();
    let weak = slab.downgrade();
    keys.connect_key_pressed(move |_, key, _, _| match (key, weak.upgrade()) {
        (gdk::Key::Return | gdk::Key::space, Some(slab)) => {
            start(&slab);
            glib::Propagation::Stop
        }
        _ => glib::Propagation::Proceed,
    });
    keys.connect_key_released(move |_, _, _, _| since.set(None));
    slab.add_controller(keys);
}
