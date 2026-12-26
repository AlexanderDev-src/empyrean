//! The volume of each app that plays, and which speaker and microphone are in use.
use crate::{
    parts::{self, BackRow, Say},
    shape::{Devices, Look, Sound},
    slides::Slides,
};
use gtk4::{self as gtk, prelude::*};
use std::cell::RefCell;

const TALLEST: i32 = 520; // before it scrolls

pub struct SoundPage {
    pub page: gtk::Box,
    back: BackRow,
    apps: Slides,
    choices: gtk::Box,
    shown: RefCell<Vec<Devices>>,
    say: Say,
}

impl SoundPage {
    pub fn new(say: &Say) -> Self {
        let (back, apps, choices) = (BackRow::new(say), Slides::new(say), parts::column(6, &[]));
        let all = parts::column(12, &[&apps.all, &choices]);
        let scroll = gtk::ScrolledWindow::builder()
            .child(&all)
            .hscrollbar_policy(gtk::PolicyType::Never)
            .propagate_natural_height(true)
            .max_content_height(TALLEST)
            .build();
        let page = parts::column(8, &[&back.row, &scroll]);
        page.set_size_request(380, -1);
        Self { page, back, apps, choices, shown: RefCell::default(), say: say.clone() }
    }

    pub fn fill(&self, look: &Look) {
        let Some(Sound { title, apps, choices }) = &look.sound else { return };
        self.back.fill(title);
        self.apps.all.set_visible(!apps.is_empty());
        self.apps.fill(apps, look);
        if *self.shown.borrow() != *choices {
            self.shown.replace(choices.clone());
            parts::clear(&self.choices);
            choices.iter().for_each(|devices| self.add(devices));
        }
    }

    fn add(&self, devices: &Devices) {
        let (icon, title, now) = (parts::label(&["icon"]), parts::line(&["muted", "small"], 30), parts::line(&["strong"], 34));
        let arrow = parts::label(&["icon", "small-icon", "muted"]);
        for (label, text) in [(&icon, &devices.icon), (&title, &devices.title), (&now, &devices.now), (&arrow, &devices.arrow)] {
            label.set_text(text);
        }
        let names = parts::column(0, &[&title, &now]);
        names.set_hexpand(true);
        let head = parts::row(12, &[&icon, &names, &arrow]);
        self.choices.append(&parts::button(&head, &["wide", "tile"], &self.say, &format!("unfold {}", devices.key)));
        for device in &devices.devices {
            let (icon, name) = (parts::label(&[if device.lit { "fill" } else { "icon" }]), parts::line(&["strong"], 38));
            icon.set_text(&devices.icon);
            name.set_text(&device.label);
            let row = parts::button(&parts::row(12, &[&icon, &name]), &["wide", "row"], &self.say, &format!("use {}", device.id));
            if device.lit {
                row.add_css_class("lit");
            }
            self.choices.append(&row);
        }
    }
}
