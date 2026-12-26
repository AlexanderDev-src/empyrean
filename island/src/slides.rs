//! Sliders with a name and a device above them.
use crate::{
    draw::Slab,
    parts::{self, Say},
    shape::{self, Look, Slide},
};
use gtk4::{self as gtk, gdk, glib, prelude::*};
use std::{
    cell::{Cell, RefCell},
    rc::Rc,
};

struct SlideView {
    all: gtk::Box,
    label: gtk::Label,
    device: gtk::Label,
    slab: Slab,
    now: Rc<RefCell<Slide>>,
    held: Rc<Cell<bool>>, // what comes from the shell lags behind the finger
}

impl SlideView {
    fn new(slide: &Slide, say: &Say) -> Self {
        let (label, device, slab) = (parts::label(&["small"]), parts::line(&["muted", "small"], 34), Slab::new(40));
        label.set_hexpand(true);
        label.set_xalign(0.0);
        let head = parts::row(4, &[&label, &device]);
        let all = parts::column(2, &[]);
        if slide.inset {
            all.set_margin_start(20);
        }
        if !slide.arrow.is_empty() {
            let arrow = parts::label(&["icon", "small-icon", "muted"]);
            arrow.set_text(&slide.arrow);
            head.append(&arrow);
            all.append(&parts::button(&head, &["head"], say, &format!("more {}", slide.key)));
        } else {
            head.add_css_class("head");
            all.append(&head);
        }
        all.append(&slab);
        let view = Self { all, label, device, slab, now: Rc::new(RefCell::new(slide.clone())), held: Rc::default() };
        view.listen(say);
        view
    }

    fn listen(&self, say: &Say) {
        let set: Rc<dyn Fn(f64)> = Rc::new({
            let (now, slab, say) = (self.now.clone(), self.slab.downgrade(), say.clone());
            move |value| {
                let value = value.clamp(0.0, now.borrow().max);
                now.borrow_mut().value = value;
                now.borrow_mut().muted = false;
                if let Some(slab) = slab.upgrade() {
                    draw(&slab, &now.borrow());
                }
                say(&format!("slide {} {value:.3}", now.borrow().key));
            }
        });

        let drag = gtk::GestureDrag::new();
        drag.connect_drag_begin({
            let (now, held, slab, set, say) = (self.now.clone(), self.held.clone(), self.slab.downgrade(), set.clone(), say.clone());
            move |drag, x, _| {
                drag.set_state(gtk::EventSequenceState::Claimed);
                let Some(slab) = slab.upgrade() else { return };
                if x < slab.room().height && !now.borrow().quiet.is_empty() {
                    let key = now.borrow().key.clone();
                    say(&format!("mute {key}")); // the icon
                } else {
                    held.set(true);
                    let max = now.borrow().max;
                    set(shape::slab_part(slab.room(), x) * max);
                }
            }
        });
        drag.connect_drag_update({
            let (now, held, slab, set) = (self.now.clone(), self.held.clone(), self.slab.downgrade(), set.clone());
            move |drag, moved, _| {
                if let (true, Some(slab), Some((start, _))) = (held.get(), slab.upgrade(), drag.start_point()) {
                    let max = now.borrow().max;
                    set(shape::slab_part(slab.room(), start + moved) * max);
                }
            }
        });
        let held = self.held.clone();
        drag.connect_end(move |_, _| held.set(false));
        self.slab.add_controller(drag);

        let step: Rc<dyn Fn(f64)> = Rc::new({
            let now = self.now.clone();
            move |notches| {
                let to = now.borrow().value + notches * now.borrow().notch;
                set(to);
            }
        });
        let wheel = gtk::EventControllerScroll::new(gtk::EventControllerScrollFlags::VERTICAL);
        wheel.connect_scroll({
            let step = step.clone();
            move |_, _, down| {
                step(-down);
                glib::Propagation::Stop
            }
        });
        self.slab.add_controller(wheel);
        let keys = gtk::EventControllerKey::new();
        keys.connect_key_pressed(move |_, key, _, _| match key {
            gdk::Key::Right | gdk::Key::Up => {
                step(1.0);
                glib::Propagation::Stop
            }
            gdk::Key::Left | gdk::Key::Down => {
                step(-1.0);
                glib::Propagation::Stop
            }
            _ => glib::Propagation::Proceed,
        });
        self.slab.add_controller(keys);
    }

    fn fill(&self, slide: &Slide, colors: &Colors) {
        self.label.set_text(&slide.label);
        self.device.set_text(&slide.device);
        self.slab.update_property(&[gtk::accessible::Property::Label(&slide.label)]);
        if self.now.borrow().picture != slide.picture || self.slab.first_time() {
            let picture = parts::app_icon(&slide.picture, 22, self.slab.scale_factor());
            self.slab.change(|look| look.picture = picture);
        }
        self.slab.change(|look| (look.inside, look.outside) = (colors.ink, colors.light));
        let value = if self.held.get() { self.now.borrow().value } else { slide.value };
        self.now.replace(Slide { value, ..slide.clone() });
        draw(&self.slab, &self.now.borrow());
    }
}

fn draw(slab: &Slab, slide: &Slide) {
    let percent = (slide.value * 100.0).round();
    let still = slide.muted || percent == 0.0;
    slab.change(|look| {
        look.part = slide.value / slide.max;
        look.icon = if look.picture.is_some() { String::new() } else { slide.icon.clone() };
        look.faint = still;
        look.middle = if still { slide.quiet.clone() } else { String::new() };
        look.end = if percent == 0.0 && !slide.quiet.is_empty() { String::new() } else { format!("{percent}%") };
        look.fill = if slide.muted { gdk::RGBA::parse(crate::SILENT).unwrap_or(look.outside) } else { look.outside };
    });
}

#[derive(Clone, Copy)]
struct Colors {
    ink: gdk::RGBA,
    light: gdk::RGBA,
}

pub struct Slides {
    pub all: gtk::Box,
    views: RefCell<Vec<(Slide, SlideView)>>,
    say: Say,
}

impl Slides {
    pub fn new(say: &Say) -> Self {
        Self { all: parts::column(8, &[]), views: RefCell::default(), say: say.clone() }
    }

    pub fn fill(&self, slides: &[Slide], look: &Look) {
        // A slider that stays is the same one, so that a new sound does not take it from under the pointer.
        let same = |a: &Slide, b: &Slide| (&a.key, &a.arrow) == (&b.key, &b.arrow);
        let kept = self.views.borrow().len() == slides.len()
            && self.views.borrow().iter().zip(slides).all(|((old, _), new)| same(old, new));
        if !kept {
            let mut old = self.views.take();
            let next: Vec<_> = slides
                .iter()
                .map(|slide| match old.iter().position(|(before, _)| same(before, slide)) {
                    Some(index) => old.swap_remove(index),
                    None => (slide.clone(), SlideView::new(slide, &self.say)),
                })
                .collect();
            old.iter().for_each(|(_, view)| self.all.remove(&view.all));
            let mut above: Option<gtk::Box> = None;
            for (_, view) in &next {
                if view.all.parent().is_none() {
                    self.all.append(&view.all);
                }
                self.all.reorder_child_after(&view.all, above.as_ref());
                above = Some(view.all.clone());
            }
            self.views.replace(next);
        }
        let color = |text: &str| gdk::RGBA::parse(text).unwrap_or(gdk::RGBA::WHITE);
        let colors = Colors { ink: color(&look.ink), light: color(&look.light) };
        self.views.borrow().iter().zip(slides).for_each(|((_, view), slide)| view.fill(slide, &colors));
    }
}
