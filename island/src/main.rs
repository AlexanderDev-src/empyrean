//! empyrean-island FONTS [--bench SECONDS]   or   empyrean-island --version
//! Draws the island in the middle of the bar. Reads a `Look` per line on stdin, and prints
//! "ready" once, then what happened as "WHAT SCREEN MORE", such as "tile HDMI-A-1 wifi".
mod draw;
mod faces;
mod island;
mod list;
mod menu;
mod notes;
mod parts;
mod shape;
mod slides;
mod sound;
mod sources;
mod today;

use gtk4::{self as gtk, gdk, gio, glib, prelude::*};
use gtk4_layer_shell::{Edge, KeyboardMode, Layer, LayerShell};
use island::Island;
use shape::{Line, Look};
use std::{cell::RefCell, path::Path, rc::Rc};

// Room for the largest page. Only the island itself is drawn and takes clicks.
const ROOM: (i32, i32) = (680, 700);
// These carry meaning, so the wallpaper does not change them. The same as in bar/Theme.qml.
pub const ALERT: &str = "#FF949E";
pub const SILENT: &str = "#E5484D";
const WARN: &str = "#F2CF73";

fn css(look: &Look) -> String {
    format!(
        "window {{ background: none; box-shadow: none; }}
         window.cover {{ background: rgba(0, 0, 0, 0.004); }}
         .ground {{ background: alpha({ink}, {opacity}); {blur} }}
         label {{ font: 500 13px 'Bai Jamjuree'; color: {light}; }}
         label.title {{ font-size: 15px; }}
         label.strong {{ font-size: 14px; font-weight: 600; }}
         label.small {{ font-size: 12px; font-weight: 400; }}
         label.muted {{ color: {muted}; }}
         label.warning {{ color: {WARN}; }}
         label.marks {{ font-size: 15px; margin-bottom: -3px; }}
         label.huge {{ font-size: 40px; }}
         label.clock {{ font-size: 44px; }}
         box.apart {{ min-width: 1px; min-height: 14px; background: alpha({light}, 0.28); }}
         label.huge-text {{ font-size: 36px; font-weight: 400; }}
         label.icon {{ font: 18px 'Phosphor'; }}
         label.fill {{ font: 18px 'Phosphor-Fill'; }}
         label.small-icon {{ font-size: 14px; }}
         label.fill.huge, label.icon.huge {{ font-size: 38px; }}
         bars {{ color: {accent}; }}
         track {{ color: {light}; }}
         track.over {{ color: {accent}; }}
         track.off {{ color: {muted}; }}
         image.art {{ background: alpha({light}, 0.14); border-radius: {art}px; }}
         button {{ all: unset; border-radius: {part}px; }}
         button.round {{ min-width: 36px; min-height: 36px; border-radius: {button}px; }}
         button.tab {{ padding: 5px 12px; }}
         button.tab.here {{ background: alpha({light}, 0.14); }}
         button.wide {{ padding: 6px 12px; min-height: 40px; }}
         button.arrow {{ padding: 0 8px; }}
         button.head, box.head {{ padding: 4px; }}
         button.day {{ min-width: 34px; min-height: 34px; border-radius: {button}px; }}
         button.day.out {{ opacity: 0.5; }}
         button.day.chosen {{ background: alpha({light}, 0.22); }}
         button.day.now {{ background: {accent}; }}
         button.day.now label {{ color: {ink}; font-weight: 600; }}
         label.urgent {{ color: {WARN}; }}
         .card {{ background: alpha({light}, 0.08); border-radius: {part}px; padding: 12px; }}
         .picture {{ border-radius: {art}px; }}
         .picture.sign {{ background: alpha({light}, 0.14); }}
         button.act {{ background: alpha({light}, 0.08); padding: 7px 14px; }}
         flowboxchild {{ padding: 0; }}
         button.act.first, button.act.on {{ box-shadow: inset 0 0 0 2px {accent}; }}
         button:hover.act {{ background: alpha({light}, 0.22); }}
         scrolledwindow, viewport {{ background: none; }}
         scrollbar, scrollbar range, scrollbar trough, scrollbar slider {{ all: unset; }}
         scrollbar slider {{ background: alpha({light}, 0.4); min-width: 4px; min-height: 40px; border-radius: {bar}px; }}
         label.failed {{ color: {ALERT}; }}
         .row {{ border-radius: {part}px; }}
         .row.lit, .row.open {{ background: alpha({light}, 0.08); }}
         .row.lit {{ box-shadow: inset 0 0 0 2px {accent}; }}
         button.pick {{ padding: 4px 12px; min-height: 36px; }}
         button.pick:disabled {{ opacity: 0.45; }}
         button.first {{ background: {accent}; }}
         button.first label {{ color: {on_accent}; }}
         button.first:hover {{ background: mix({accent}, white, 0.15); }}
         button.act.first {{ background: alpha({light}, 0.08); }}
         button.act.first label {{ color: {light}; }}
         button.choice {{ min-height: 40px; }}
         button.choice:not(.first) {{ background: alpha({light}, 0.08); }}
         button.choice:not(.first):hover {{ background: alpha({light}, 0.14); }}
         button.flip {{ min-width: 48px; min-height: 28px; border-radius: {button}px; background: alpha({light}, 0.22); }}
         button.flip.lit {{ box-shadow: inset 0 0 0 2px {accent}; }}
         button.flip box {{ min-width: 20px; min-height: 20px; border-radius: {button}px; background: {muted}; }}
         button.flip.lit box {{ background: {accent}; }}
         entry {{ all: unset; min-height: 40px; padding: 0 12px; border-radius: {part}px; background: alpha({light}, 0.08); color: {light}; caret-color: {accent}; font: 14px 'Bai Jamjuree'; }}
         entry:focus-within {{ box-shadow: inset 0 0 0 1px {muted}; }}
         entry.failed {{ box-shadow: inset 0 0 0 2px {ALERT}; }}
         entry text {{ all: unset; }}
         entry text placeholder {{ color: {muted}; }}
         entry text selection {{ background: {light}; color: {ink}; }}
         entry image {{ -gtk-icon-size: 16px; color: {muted}; }}
         @keyframes spin {{ to {{ transform: rotate(1turn); }} }}
         label.spin {{ animation: spin 1s linear infinite; }}
         label.group {{ margin: 8px 0 2px 4px; }}
         .tile {{ background: alpha({light}, 0.08); border-radius: {part}px; }}
         .tile.lit {{ box-shadow: inset 0 0 0 2px {accent}; }}
         .tile:disabled {{ opacity: 0.45; }}
         slab {{ background: alpha({light}, 0.08); border-radius: {part}px; font: 500 13px 'Bai Jamjuree'; }}
         slab:focus-visible {{ outline: 2px solid {accent}; }}
         button:hover {{ background: alpha({light}, 0.14); }}
         button:active {{ background: alpha({light}, 0.22); }}
         button:disabled {{ opacity: 0.35; }}
         button:focus-visible {{ outline: 2px solid {accent}; }}",
        light = look.light,
        ink = look.ink,
        opacity = look.opacity.max(0.03), // Hyprland does not blur behind nothing
        blur = if look.opacity < 1.0 { "backdrop-filter: blur(16px);" } else { "" },
        on_accent = look.accent_text,
        part = if look.round { 12 } else { 0 },
        bar = if look.round { 2 } else { 0 },
        muted = look.muted,
        accent = look.accent,
        art = if look.round { 6 } else { 0 },
        button = if look.round { 18 } else { 0 },
    )
}

fn load_fonts(folder: &Path) {
    let map = pangocairo::FontMap::default();
    for file in folder.read_dir().into_iter().flatten().flatten().map(|entry| entry.path()) {
        if file.extension().is_some_and(|kind| kind == "ttf")
            && let Err(problem) = map.add_font_file(&file)
        {
            eprintln!("{}: {problem}", file.display());
        }
    }
}

fn layer(monitor: &gdk::Monitor, name: &str) -> gtk::Window {
    let window = gtk::Window::new();
    window.init_layer_shell();
    window.set_namespace(Some(name));
    window.set_layer(Layer::Top);
    window.set_monitor(Some(monitor));
    window.set_anchor(Edge::Top, true);
    window.set_exclusive_zone(-1); // over the bar, not below it
    window
}

struct Screen {
    name: String,
    window: gtk::Window,
    cover: gtk::Window, // see-through, there while a page is open: a click on it closes the page
    island: Island,
}

impl Screen {
    fn new(monitor: &gdk::Monitor, all: &Rc<RefCell<Vec<Screen>>>) -> Self {
        let name = monitor.connector().unwrap_or_default().to_string();
        let cover = layer(monitor, "empyrean-island-cover");
        cover.add_css_class("cover"); // a trace of color: with none at all GTK does not show it
        [Edge::Bottom, Edge::Left, Edge::Right].into_iter().for_each(|edge| cover.set_anchor(edge, true));
        let click = gtk::GestureClick::new();
        click.connect_pressed({
            let all = Rc::downgrade(all);
            move |_, _, _, _| all.upgrade().iter().for_each(close_all)
        });
        cover.add_controller(click);

        let window = layer(monitor, "empyrean-island");
        window.set_default_size(ROOM.0, ROOM.1);
        let island = Island::default();
        window.set_child(Some(&island));
        let keys = gtk::EventControllerKey::new();
        keys.connect_key_pressed({
            let island = island.downgrade();
            move |_, key, _, _| match (key, island.upgrade()) {
                (gdk::Key::Escape, Some(island)) => {
                    let back = island.page().filter(|page| page.behind_menu()).map(|_| shape::Page::Menu);
                    island.turn_to(back);
                    glib::Propagation::Stop
                }
                _ => glib::Propagation::Proceed,
            }
        });
        window.add_controller(keys);
        island.on_action({
            let (all, name) = (Rc::downgrade(all), name.clone());
            move |what| {
                let (word, more) = what.split_once(' ').unwrap_or((what, ""));
                let Some(all) = all.upgrade() else { return };
                match word {
                    "face" => raise(&all),
                    "open" | "closed" => arrange(&all, &name, word == "open"),
                    _ => {}
                }
                if word != "face" {
                    println!("{word} {name} {more}");
                }
            }
        });
        Self { name, window, cover, island }
    }
}

fn islands(all: &Rc<RefCell<Vec<Screen>>>) -> Vec<Island> {
    all.borrow().iter().map(|screen| screen.island.clone()).collect()
}

fn close_all(all: &Rc<RefCell<Vec<Screen>>>) {
    islands(all).iter().for_each(|island| island.turn_to(None));
}

/// An open page has the keyboard, and any click beside it closes it.
fn arrange(all: &Rc<RefCell<Vec<Screen>>>, here: &str, open: bool) {
    for screen in all.borrow().iter() {
        screen.cover.set_visible(open);
        let mine = open && screen.name == here;
        screen.window.set_keyboard_mode(if mine { KeyboardMode::Exclusive } else { KeyboardMode::None });
    }
    raise(all);
}

fn raise(all: &Rc<RefCell<Vec<Screen>>>) {
    for screen in all.borrow().iter() {
        let layer = if screen.island.on_top() { Layer::Overlay } else { Layer::Top };
        if screen.window.layer() != layer {
            screen.window.set_layer(layer);
        }
    }
}

fn open(all: &Rc<RefCell<Vec<Screen>>>, page: Option<shape::Page>, name: &str) {
    let wanted = all.borrow().iter().find(|screen| screen.name == name).map(|screen| screen.island.clone());
    let again = wanted.as_ref().is_some_and(|island| island.page() == page);
    for island in islands(all).iter().filter(|island| again || Some(*island) != wanted.as_ref()) {
        island.turn_to(None);
    }
    if let (Some(island), Some(_), false) = (wanted, page, again) {
        island.turn_to(page);
    }
}

fn seconds_after(flag: &str) -> Option<f64> {
    std::env::args().skip_while(|arg| arg != flag).nth(1)?.parse().ok()
}

fn main() {
    if std::env::args().nth(1).as_deref() == Some("--version") {
        return println!("empyrean-island {}", env!("CARGO_PKG_VERSION"));
    }
    gtk::init().expect("needs a Wayland screen");
    load_fonts(Path::new(&std::env::args().nth(1).expect("the folder with the fonts")));
    let display = gdk::Display::default().expect("no display");
    let style = gtk::CssProvider::new();
    gtk::style_context_add_provider_for_display(&display, &style, gtk::STYLE_PROVIDER_PRIORITY_USER + 1);

    let bench = seconds_after("--bench");
    let monitors = display.monitors();
    let shown: Rc<RefCell<Vec<Screen>>> = Rc::default();
    let look: Rc<RefCell<Option<Look>>> = Rc::default();

    let rebuild = {
        let (shown, look) = (shown.clone(), look.clone());
        move |monitors: &gio::ListModel| {
            let Some(look) = look.borrow().clone() else { return };
            close_all(&shown);
            for old in shown.take() {
                old.window.destroy();
                old.cover.destroy();
            }
            let next: Vec<_> = monitors.iter::<gdk::Monitor>().flatten().map(|monitor| Screen::new(&monitor, &shown)).collect();
            for screen in &next {
                screen.island.show(&look);
                screen.window.present();
            }
            shown.replace(next);
        }
    };
    monitors.connect_items_changed({
        let rebuild = rebuild.clone();
        move |monitors, _, _, _| rebuild(monitors)
    });

    let done = glib::MainLoop::new(None, false);
    glib::spawn_future_local({
        let done = done.clone();
        async move {
            let mut cava: Option<gio::Subprocess> = None;
            let mut colors = String::new();
            let mut listening = false;
            let stdin = gio::DataInputStream::new(&stdin_stream());
            while let Ok(line) = stdin.read_line_utf8_future(glib::Priority::DEFAULT).await {
                let Some(line) = line else { break }; // the shell is gone
                match serde_json::from_str::<Line>(&line) {
                    Ok(Line::Open { open: page, screen }) => open(&shown, page, &screen),
                    Ok(Line::Look(next)) => {
                        let next = *next;
                        let wanted = css(&next);
                        if wanted != colors {
                            style.load_from_string(&wanted);
                            colors = wanted;
                        }
                        let playing = next.music.as_ref().is_some_and(|music| music.playing);
                        if playing != listening {
                            listening = playing;
                            if let Some(cava) = cava.take() {
                                cava.force_exit();
                            }
                            if playing {
                                let shown = shown.clone();
                                cava = sources::listen(move |levels| {
                                    islands(&shown).iter().for_each(|island| island.hear(levels));
                                });
                            }
                        }
                        let first = look.replace(Some(next.clone())).is_none();
                        if first {
                            rebuild(&monitors);
                            println!("ready");
                            if let Some(seconds) = bench {
                                shown.borrow().iter().for_each(|screen| screen.island.bench(screen.name.clone(), seconds));
                            }
                        } else {
                            islands(&shown).iter().for_each(|island| island.show(&next));
                        }
                    }
                    Err(problem) => eprintln!("cannot read this line: {problem}"),
                }
            }
            if let Some(cava) = cava {
                cava.force_exit();
            }
            done.quit();
        }
    });
    done.run();
}

fn stdin_stream() -> gio::InputStream {
    use std::os::fd::AsFd;
    let own = std::io::stdin().as_fd().try_clone_to_owned().expect("no stdin");
    gio_unix::InputStream::take_fd(own).upcast()
}
