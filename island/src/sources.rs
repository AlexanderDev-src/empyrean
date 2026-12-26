//! What the island reads by itself: the picture of a song, and how loud each part of the sound is.
use gtk4::{gdk, gdk_pixbuf, gio, glib, prelude::*};
use std::{ffi::OsStr, process::Command};

const COVER: i32 = 128;
const BARS: usize = 24;

struct Pixels {
    bytes: Vec<u8>,
    stride: usize,
    alpha: bool,
}

fn read(uri: &str) -> Option<Vec<u8>> {
    if uri.starts_with("https://") || uri.starts_with("http://") {
        let limits = ["-fsSL", "--proto", "=http,https", "--max-time", "10", "--max-filesize", "10M", "--"];
        let answer = Command::new("curl").args(limits).arg(uri).output().ok()?;
        return answer.status.success().then_some(answer.stdout);
    }
    std::fs::read(glib::filename_from_uri(uri).ok()?.0).ok()
}

/// The middle of the picture as a small square.
fn square(bytes: &[u8]) -> Option<Pixels> {
    let loader = gdk_pixbuf::PixbufLoader::new();
    let written = loader.write(bytes);
    loader.close().and(written).ok()?;
    let picture = loader.pixbuf()?;
    let (width, height) = (picture.width(), picture.height());
    let side = width.min(height);
    let middle = picture.new_subpixbuf((width - side) / 2, (height - side) / 2, side, side);
    let small = middle.scale_simple(COVER, COVER, gdk_pixbuf::InterpType::Bilinear)?;
    Some(Pixels {
        bytes: small.read_pixel_bytes().to_vec(),
        stride: small.rowstride() as usize,
        alpha: small.has_alpha(),
    })
}

/// Read and made small away from the drawing, which a large picture would stop.
pub async fn cover(uri: String) -> Option<gdk::Texture> {
    let pixels = gio::spawn_blocking(move || square(&read(&uri)?)).await.ok()??;
    let format = if pixels.alpha { gdk::MemoryFormat::R8g8b8a8 } else { gdk::MemoryFormat::R8g8b8 };
    let bytes = glib::Bytes::from_owned(pixels.bytes);
    Some(gdk::MemoryTexture::new(COVER, COVER, format, &bytes, pixels.stride).upcast())
}

/// Runs cava, and calls back 30 times a second with a level for each of its bars.
/// None without cava: the island then has no bars that move.
pub fn listen(heard: impl Fn(&[u8]) + 'static) -> Option<gio::Subprocess> {
    let config = glib::user_runtime_dir().join("empyrean-cava.conf");
    let text = format!(
        "[general]\nbars = {BARS}\nframerate = 30\n[input]\nmethod = pipewire\nsource = auto\n\
         [output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = binary\nbit_format = 8bit\nchannels = mono\n\
         [smoothing]\nnoise_reduction = 60\n"
    );
    std::fs::write(&config, text).ok()?;
    let command = [OsStr::new("cava"), OsStr::new("-p"), config.as_os_str()];
    let quiet = gio::SubprocessFlags::STDOUT_PIPE | gio::SubprocessFlags::STDERR_SILENCE;
    let cava = gio::Subprocess::newv(&command, quiet).ok()?;
    let sound = cava.stdout_pipe()?;
    glib::spawn_future_local(async move {
        while let Ok((levels, BARS, _)) = sound.read_all_future([0u8; BARS], glib::Priority::DEFAULT).await {
            heard(&levels);
        }
    });
    Some(cava)
}
