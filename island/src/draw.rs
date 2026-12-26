//! The small things GTK has no light widget for.
use crate::shape::{self, Size};
use gtk4::{self as gtk, gdk, glib, graphene, pango, prelude::*, subclass::prelude::*};
use std::cell::{Cell, RefCell};

mod imp {
    use super::*;

    #[derive(Default)]
    pub struct Bars {
        pub levels: RefCell<Vec<f32>>,
    }

    #[glib::object_subclass]
    impl ObjectSubclass for Bars {
        const NAME: &'static str = "EmpyreanBars";
        type Type = super::Bars;
        type ParentType = gtk::Widget;

        fn class_init(class: &mut Self::Class) {
            class.set_css_name("bars");
        }
    }
    impl ObjectImpl for Bars {}
    impl WidgetImpl for Bars {
        fn snapshot(&self, snapshot: &gtk::Snapshot) {
            let room = self.obj().height() as f32;
            for (index, level) in self.levels.borrow().iter().enumerate() {
                let height = (level * room).max(3.0).round();
                let bar = graphene::Rect::new(index as f32 * super::PITCH as f32, (room - height) / 2.0, 3.0, height);
                snapshot.append_color(&self.obj().color(), &bar);
            }
        }
    }

    #[derive(Default)]
    pub struct Track {
        pub part: Cell<f64>,
    }

    #[glib::object_subclass]
    impl ObjectSubclass for Track {
        const NAME: &'static str = "EmpyreanTrack";
        type Type = super::Track;
        type ParentType = gtk::Widget;

        fn class_init(class: &mut Self::Class) {
            class.set_css_name("track");
        }
    }
    impl ObjectImpl for Track {}
    impl WidgetImpl for Track {
        fn snapshot(&self, snapshot: &gtk::Snapshot) {
            const THICK: f32 = 6.0;
            let (width, top) = (self.obj().width() as f32, (self.obj().height() as f32 - THICK) / 2.0);
            let color = self.obj().color();
            snapshot.append_color(&color.with_alpha(0.22), &graphene::Rect::new(0.0, top, width, THICK));
            let done = width * self.part.get().clamp(0.0, 1.0) as f32;
            snapshot.append_color(&color, &graphene::Rect::new(0.0, top, done, THICK));
        }
    }

    #[derive(Default)]
    pub struct Slab {
        pub look: RefCell<super::SlabLook>,
    }

    #[glib::object_subclass]
    impl ObjectSubclass for Slab {
        const NAME: &'static str = "EmpyreanSlab";
        type Type = super::Slab;
        type ParentType = gtk::Widget;

        fn class_init(class: &mut Self::Class) {
            class.set_css_name("slab");
        }
    }
    impl ObjectImpl for Slab {}
    impl WidgetImpl for Slab {
        fn snapshot(&self, snapshot: &gtk::Snapshot) {
            let look = self.look.borrow();
            let room = self.obj().room();
            self.words(snapshot, &look, room, look.outside);
            let filled = shape::slab_width(room, look.part) as f32;
            let bar = graphene::Rect::new(0.0, 0.0, filled, room.height as f32);
            // The same words again in the dark color, for the part of them that the bar covers.
            snapshot.push_clip(&bar);
            snapshot.append_color(&look.fill, &bar);
            self.words(snapshot, &look, room, look.inside);
            snapshot.pop();
        }
    }

    impl Slab {
        fn words(&self, snapshot: &gtk::Snapshot, look: &super::SlabLook, room: Size, color: gdk::RGBA) {
            let put = |text: &str, icon: bool, x: &dyn Fn(f64) -> f64| {
                let layout = self.obj().create_pango_layout(Some(text));
                if icon {
                    let mut font = pango::FontDescription::from_string("Phosphor-Fill");
                    font.set_absolute_size(20.0 * f64::from(pango::SCALE));
                    layout.set_font_description(Some(&font));
                }
                let (width, height) = layout.pixel_size();
                snapshot.save();
                let y = (room.height - f64::from(height)) / 2.0;
                snapshot.translate(&graphene::Point::new(x(width.into()) as f32, y as f32));
                snapshot.append_layout(&layout, &color);
                snapshot.restore();
            };
            put(&look.icon, true, &|_| 10.0);
            if let Some(picture) = &look.picture {
                const SIDE: f64 = 22.0;
                snapshot.save();
                snapshot.push_opacity(if look.faint { 0.5 } else { 1.0 });
                snapshot.translate(&graphene::Point::new(9.0, (room.height - SIDE) as f32 / 2.0));
                picture.snapshot(snapshot, SIDE, SIDE);
                snapshot.pop();
                snapshot.restore();
            }
            put(&look.start, false, &|_| 42.0);
            put(&look.middle, false, &|width| (room.width - width) / 2.0);
            put(&look.end, false, &|width| room.width - width - 12.0);
        }
    }
}

/// A wide bar with words on it: a slider, or a button that has to be held.
#[derive(Clone, Debug, PartialEq)]
pub struct SlabLook {
    pub part: f64, // 0 to 1
    pub icon: String,
    pub picture: Option<gdk::Paintable>, // in place of the icon
    pub faint: bool,                     // the picture
    pub start: String,
    pub middle: String,
    pub end: String,
    pub fill: gdk::RGBA,
    pub inside: gdk::RGBA, // the words on the bar
    pub outside: gdk::RGBA,
}

impl Default for SlabLook {
    fn default() -> Self {
        let [icon, start, middle, end] = [const { String::new() }; 4];
        let (fill, outside) = (gdk::RGBA::WHITE, gdk::RGBA::WHITE);
        Self { part: 0.0, picture: None, faint: false, icon, start, middle, end, fill, inside: gdk::RGBA::BLACK, outside }
    }
}

const PITCH: i32 = 5;

glib::wrapper! {
    pub struct Bars(ObjectSubclass<imp::Bars>) @extends gtk::Widget,
        @implements gtk::Accessible, gtk::Buildable, gtk::ConstraintTarget;
}

impl Bars {
    pub fn new(count: usize, height: i32) -> Self {
        let bars: Self = glib::Object::new();
        bars.set_size_request(count as i32 * PITCH - 2, height);
        bars.set_valign(gtk::Align::Center);
        bars.imp().levels.replace(vec![0.0; count]);
        bars
    }

    pub fn count(&self) -> usize {
        self.imp().levels.borrow().len()
    }

    /// Draws again only when something moved.
    pub fn set(&self, levels: Vec<f32>) {
        if *self.imp().levels.borrow() != levels {
            self.imp().levels.replace(levels);
            self.queue_draw();
        }
    }
}

glib::wrapper! {
    pub struct Track(ObjectSubclass<imp::Track>) @extends gtk::Widget,
        @implements gtk::Accessible, gtk::Buildable, gtk::ConstraintTarget;
}

impl Track {
    pub fn new(width: i32, height: i32) -> Self {
        let track: Self = glib::Object::new();
        track.set_size_request(width, height);
        track.set_valign(gtk::Align::Center);
        track
    }

    pub fn set(&self, part: f64) {
        if self.imp().part.replace(part) != part {
            self.queue_draw();
        }
    }
}

glib::wrapper! {
    pub struct Slab(ObjectSubclass<imp::Slab>) @extends gtk::Widget,
        @implements gtk::Accessible, gtk::Buildable, gtk::ConstraintTarget;
}

impl Slab {
    pub fn new(height: i32) -> Self {
        let slab: Self = glib::Object::new();
        slab.set_size_request(-1, height);
        slab.set_hexpand(true);
        slab.set_focusable(true);
        slab.set_overflow(gtk::Overflow::Hidden);
        slab.set_cursor_from_name(Some("pointer"));
        slab
    }

    pub fn room(&self) -> Size {
        Size { width: self.width().into(), height: self.height().into() }
    }

    pub fn first_time(&self) -> bool {
        self.imp().look.borrow().end.is_empty() && self.imp().look.borrow().middle.is_empty()
    }

    pub fn change(&self, change: impl FnOnce(&mut SlabLook)) {
        let mut next = self.imp().look.borrow().clone();
        change(&mut next);
        if *self.imp().look.borrow() != next {
            self.imp().look.replace(next);
            self.queue_draw();
        }
    }
}
