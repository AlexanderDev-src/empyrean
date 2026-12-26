use crate::{
    faces::Faces,
    parts::Say,
    shape::{self, Face, Look, Page, Size, Spring},
};
use gtk4::{self as gtk, cairo, glib, graphene, gsk, prelude::*, subclass::prelude::*};
use std::{
    cell::{Cell, OnceCell, RefCell},
    rc::Rc,
    time::Duration,
};

mod imp {
    use super::*;

    #[derive(Default)]
    pub struct Island {
        pub faces: OnceCell<Faces>,
        pub face: Cell<Face>,
        pub fade: Cell<f64>, // how much of the new face shows, 0 to 1
        pub page: Cell<Option<Page>>,
        pub say: OnceCell<Box<dyn Fn(&str)>>,
        pub look: RefCell<Look>,
        pub known: Cell<bool>, // there is a look
        pub ground: OnceCell<gtk::Box>, // what everything lies on. A widget, as only CSS can ask for blur behind it
        pub hover: Cell<bool>,
        pub forced: Cell<Option<Size>>, // for --bench
        pub width: Cell<Spring>,
        pub height: Cell<Spring>,
        pub last: Cell<Option<i64>>, // time of the last frame while moving, microseconds
    }

    #[glib::object_subclass]
    impl ObjectSubclass for Island {
        const NAME: &'static str = "EmpyreanIsland";
        type Type = super::Island;
        type ParentType = gtk::Widget;

        fn class_init(class: &mut Self::Class) {
            class.set_accessible_role(gtk::AccessibleRole::Button);
        }
    }

    impl ObjectImpl for Island {
        fn constructed(&self) {
            self.parent_constructed();
            let island = self.obj().downgrade();
            let say: Say = Rc::new(move |what| {
                if let Some(island) = island.upgrade() {
                    island.act(what);
                }
            });
            let ground = gtk::Box::default();
            ground.add_css_class("ground");
            ground.set_parent(&*self.obj());
            let _ = self.ground.set(ground);
            let _ = self.faces.set(Faces::new(&say));
            for face in self.faces().all() {
                face.set_visible(false);
                face.set_parent(&*self.obj());
            }
            self.obj().set_cursor_from_name(Some("pointer"));

            let motion = gtk::EventControllerMotion::new();
            let island = self.obj().downgrade();
            motion.connect_contains_pointer_notify(move |motion| {
                if let Some(island) = island.upgrade() {
                    island.imp().hover.set(motion.contains_pointer());
                    island.settle();
                    island.say(if motion.contains_pointer() { "hold" } else { "free" });
                    if !motion.contains_pointer() && island.imp().page.get() == Some(Page::Player) {
                        island.close_soon();
                    }
                }
            });
            self.obj().add_controller(motion);
            self.listen_for_clicks();
        }

        fn dispose(&self) {
            self.faces().all().iter().for_each(|face| face.unparent());
            self.ground().unparent();
        }
    }

    impl WidgetImpl for Island {
        fn size_allocate(&self, width: i32, _height: i32, _baseline: i32) {
            let content = self.faces().of(self.face.get());
            let (_, natural) = content.preferred_size();
            let x = (width - natural.width()) as f32 / 2.0;
            let y = shape::top(&self.look.borrow()) as f32
                + (self.height.get().at as f32 - natural.height() as f32) / 2.0;
            let place = gsk::Transform::new().translate(&graphene::Point::new(x, y));
            content.allocate(natural.width(), natural.height(), -1, Some(place));
            let outline = self.outline(width as f32);
            let area = outline.bounds();
            let place = gsk::Transform::new().translate(&area.top_left());
            self.ground().measure(gtk::Orientation::Horizontal, -1); // GTK wants to be asked first
            self.ground().allocate(area.width().round() as i32, area.height().round() as i32, -1, Some(place));
            self.take_clicks(outline);
        }

        fn snapshot(&self, snapshot: &gtk::Snapshot) {
            if !self.known.get() {
                return;
            }
            snapshot.push_rounded_clip(&self.outline(self.obj().width() as f32));
            self.obj().snapshot_child(self.ground(), snapshot);
            self.obj().snapshot_child(self.faces().of(self.face.get()), snapshot);
            snapshot.pop();
        }
    }

    impl Island {
        pub fn faces(&self) -> &Faces {
            self.faces.get().expect("made in constructed")
        }

        fn ground(&self) -> &gtk::Box {
            self.ground.get().expect("made in constructed")
        }

        fn listen_for_clicks(&self) {
            let on = |widget: &gtk::Widget, act: fn(&super::Island, f64)| {
                let click = gtk::GestureClick::new();
                let island = self.obj().downgrade();
                // A part keeps its click from the island around it. The island must not: buttons need theirs.
                if widget != self.obj().upcast_ref::<gtk::Widget>() {
                    click.connect_pressed(|click, _, _, _| {
                        click.set_state(gtk::EventSequenceState::Claimed);
                    });
                }
                click.connect_released(move |_, _, x, _| {
                    if let Some(island) = island.upgrade() {
                        act(&island, x);
                    }
                });
                widget.add_controller(click);
            };
            on(self.obj().upcast_ref(), |island, _| match island.imp().face.get() {
                Face::Rest => island.turn_to(Some(Page::Today)),
                Face::Song => island.turn_to(Some(Page::Player)),
                Face::Level | Face::Note | Face::Open(_) => {}
            });
            on(self.faces().song_time.upcast_ref(), |island, _| island.turn_to(Some(Page::Today)));
            on(self.faces().track.upcast_ref(), |island, x| {
                let faces = island.imp().faces();
                let part = (x / f64::from(faces.track.width().max(1))).clamp(0.0, 1.0);
                island.say(&format!("seek {:.1}", part * faces.length()));
            });
        }

        fn outline(&self, room: f32) -> gsk::RoundedRect {
            let look = self.look.borrow();
            let size = Size { width: self.width.get().at, height: self.height.get().at };
            let (upper, lower) = shape::corners(&look, size);
            let corner = |r: f64| graphene::Size::new(r as f32, r as f32);
            let bounds = graphene::Rect::new(
                (room - size.width as f32) / 2.0,
                shape::top(&look) as f32,
                size.width as f32,
                size.height as f32,
            );
            gsk::RoundedRect::new(bounds, corner(upper), corner(upper), corner(lower), corner(lower))
        }

        /// Clicks beside the island go to what is under it.
        fn take_clicks(&self, outline: gsk::RoundedRect) {
            let Some(surface) = self.obj().native().and_then(|native| native.surface()) else { return };
            let area = outline.bounds();
            surface.set_input_region(Some(&cairo::Region::create_rectangle(&cairo::RectangleInt::new(
                area.x() as i32,
                0,
                area.width().ceil() as i32,
                (area.y() + area.height()).ceil() as i32,
            ))));
        }

        fn target(&self) -> Size {
            let (_, natural) = self.faces().of(self.face.get()).preferred_size();
            let content = Size { width: natural.width().into(), height: natural.height().into() };
            self.forced.get().unwrap_or_else(|| shape::size(&self.look.borrow(), self.face.get(), content, self.hover.get()))
        }

        /// One frame of motion. False when there is nothing left to move.
        pub fn advance(&self, now: i64) -> bool {
            let target = self.target();
            let seconds = self.last.replace(Some(now)).map_or(0.0, |last| (now - last) as f64 / 1e6);
            let pace = self.look.borrow().pace;
            self.width.set(self.width.get().toward(target.width, seconds, pace));
            self.height.set(self.height.get().toward(target.height, seconds, pace));
            let fade = if pace > 0.0 { (self.fade.get() + seconds / (0.18 * pace)).min(1.0) } else { 1.0 };
            self.fade.set(fade);
            self.faces().of(self.face.get()).set_opacity(fade);
            self.obj().queue_allocate();
            self.obj().queue_draw();
            let moving = fade < 1.0 || !(self.width.get().rests_at(target.width) && self.height.get().rests_at(target.height));
            if !moving {
                self.last.set(None);
            }
            moving
        }
    }
}

glib::wrapper! {
    pub struct Island(ObjectSubclass<imp::Island>) @extends gtk::Widget,
        @implements gtk::Accessible, gtk::Buildable, gtk::ConstraintTarget;
}

impl Default for Island {
    fn default() -> Self {
        glib::Object::new()
    }
}

impl Island {
    /// `say` gets what the shell should do, a word or two.
    pub fn on_action(&self, say: impl Fn(&str) + 'static) {
        let _ = self.imp().say.set(Box::new(say));
    }

    fn say(&self, what: &str) {
        if let Some(say) = self.imp().say.get() {
            say(what);
        }
    }

    /// What was pressed: a page to turn to here, or something for the shell.
    fn act(&self, what: &str) {
        let (word, more) = what.split_once(' ').unwrap_or((what, ""));
        match word {
            "page" => self.turn_to(Page::ALL.into_iter().find(|page| page.name() == more)),
            "resize" => self.settle(),
            "refill" => {
                let look = self.imp().look.borrow().clone();
                self.imp().faces().fill(&look);
                self.settle();
            }
            "settings" | "calendar" | "power" => {
                self.turn_to(None);
                self.say(what);
            }
            _ => self.say(what),
        }
    }

    pub fn hear(&self, levels: &[u8]) {
        self.imp().faces().hear(levels);
    }

    /// Over a full screen window too: what is only there for a moment, or was asked for.
    pub fn on_top(&self) -> bool {
        matches!(self.imp().face.get(), Face::Level | Face::Note) || self.page().is_some()
    }

    pub fn page(&self) -> Option<Page> {
        self.imp().page.get()
    }

    /// Opens a page, or closes with None. A page shows once the shell has sent what is on it.
    pub fn turn_to(&self, page: Option<Page>) {
        if self.imp().page.replace(page) == page {
            return;
        }
        match page {
            Some(page) => self.say(&format!("open {}", page.name())),
            None => self.say("closed"),
        }
        self.imp().faces().menu.power.set_visible(false);
        self.turn();
        if page == Some(Page::Player) {
            self.imp().faces().tick();
            let island = self.downgrade();
            glib::timeout_add_seconds_local(1, move || match island.upgrade() {
                Some(island) if island.page() == Some(Page::Player) => {
                    island.imp().faces().tick();
                    glib::ControlFlow::Continue
                }
                _ => glib::ControlFlow::Break,
            });
        }
    }

    /// Closes unless the pointer comes back.
    fn close_soon(&self) {
        let island = self.downgrade();
        glib::timeout_add_local_once(Duration::from_millis(600), move || {
            if let Some(island) = island.upgrade()
                && !island.imp().hover.get()
                && island.page() == Some(Page::Player)
            {
                island.turn_to(None);
            }
        });
    }

    /// To the face that should show now.
    fn turn(&self) {
        let this = self.imp();
        let ready = shape::face(&this.look.borrow(), this.page.get());
        // From page to page: the old one stays until the new one has come, without folding in between.
        let next = match (this.face.get(), ready, this.page.get()) {
            (old @ Face::Open(_), Face::Rest | Face::Song | Face::Level | Face::Note, Some(_)) => old,
            _ => ready,
        };
        let before = this.face.replace(next);
        if before != next || !this.faces().of(next).is_visible() {
            this.faces().of(before).set_visible(false);
            this.faces().of(next).set_opacity(0.0);
            this.faces().of(next).set_visible(true);
            this.fade.set(0.0);
            self.say("face");
        }
        self.settle();
    }

    pub fn show(&self, look: &Look) {
        let this = self.imp();
        let first = !this.known.replace(true);
        this.faces().fill(look);
        self.update_property(&[gtk::accessible::Property::Label(&look.label)]);
        this.look.replace(look.clone());
        if first {
            let target = shape::size(look, Face::Rest, Size::default(), false);
            this.width.set(Spring::still(target.height)); // starts as a dot and opens
            this.height.set(Spring::still(target.height));
        }
        if look.music.is_none() && self.page() == Some(Page::Player) {
            self.turn_to(None);
        }
        self.turn();
        self.queue_draw();
    }

    /// Moves to where it should be now. Draws nothing once it is there.
    fn settle(&self) {
        if self.imp().last.get().is_some() {
            return; // already on its way
        }
        self.imp().last.set(Some(glib::monotonic_time()));
        self.add_tick_callback(|island, clock| match island.imp().advance(clock.frame_time()) {
            true => glib::ControlFlow::Continue,
            false => glib::ControlFlow::Break,
        });
    }

    /// Opens and closes without a pause, then prints how evenly the frames came.
    pub fn bench(&self, screen: String, seconds: f64) {
        let start = glib::monotonic_time();
        let times = RefCell::new(Vec::new());
        self.add_tick_callback(move |island, clock| {
            let now = clock.frame_time();
            times.borrow_mut().push(now);
            let passed = (now - start) as f64 / 1e6;
            if passed > seconds {
                island.imp().forced.set(None);
                island.settle();
                let mut gaps: Vec<_> = times.borrow().windows(2).map(|pair| (pair[1] - pair[0]) as f64 / 1e3).collect();
                gaps.sort_by(f64::total_cmp);
                let count = gaps.len().max(1);
                println!(
                    "bench {screen}: {:.0} fps, p99 {:.1} ms, max {:.1} ms, over 20 ms: {}",
                    count as f64 / seconds,
                    gaps[count * 99 / 100],
                    gaps[count - 1],
                    gaps.iter().filter(|gap| **gap > 20.0).count()
                );
                return glib::ControlFlow::Break;
            }
            let open = (passed / 0.6) as i64 % 2 == 0;
            island.imp().forced.set(open.then_some(Size { width: 392.0, height: 338.0 }));
            island.settle();
            glib::ControlFlow::Continue
        });
    }
}
