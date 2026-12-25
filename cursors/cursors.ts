// Lists the pointer themes on this computer as JSON, with pictures of a few of their shapes:
//   [{ id, name, images: [png, ...] }]
// The pictures are kept in ~/.cache/empyrean/cursors. Run by bar/Cursors.qml.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { deflateSync } from "node:zlib";

const env = process.env;
const shapes = [["default", "left_ptr"], ["pointer", "hand2", "hand1"], ["text", "xterm", "ibeam"], ["wait", "watch"]];

export interface Picture { width: number; height: number; rgba: Buffer }

// The first frame of an Xcursor file, in the size nearest to the one asked for.
export function decode(file: Buffer, size: number): Picture {
  if (file.toString("latin1", 0, 4) !== "Xcur") throw new Error("not an Xcursor file");
  let best: { off: number; at: number } | undefined;
  for (let i = 0, at = file.readUInt32LE(4); i < file.readUInt32LE(12); i++, at += 12) {
    if (file.readUInt32LE(at) !== 0xfffd0002) continue; // a comment, not a picture
    const off = Math.abs(file.readUInt32LE(at + 4) - size);
    if (!best || off < best.off) best = { off, at: file.readUInt32LE(at + 8) };
  }
  if (!best) throw new Error("no picture in it");
  const width = file.readUInt32LE(best.at + 16), height = file.readUInt32LE(best.at + 20);
  if (width < 1 || height < 1 || width > 512 || height > 512) throw new Error("odd size");
  const from = file.subarray(best.at + 36, best.at + 36 + width * height * 4);
  if (from.length < width * height * 4) throw new Error("cut short");
  const rgba = Buffer.alloc(from.length);
  for (let i = 0; i < from.length; i += 4) {
    const a = from[i + 3]!;
    const plain = (c: number) => (a ? Math.min(255, Math.round((c * 255) / a)) : 0); // stored multiplied by alpha
    rgba.set([plain(from[i + 2]!), plain(from[i + 1]!), plain(from[i]!), a], i);
  }
  return { width, height, rgba };
}

export function png({ width, height, rgba }: Picture): Buffer {
  const chunk = (type: string, data: Buffer) => {
    const body = Buffer.concat([Buffer.from(type, "latin1"), data]);
    const out = Buffer.alloc(body.length + 8);
    out.writeUInt32BE(data.length, 0);
    body.copy(out, 4);
    out.writeUInt32BE(Bun.hash.crc32(body), body.length + 4);
    return out;
  };
  const head = Buffer.alloc(13);
  head.writeUInt32BE(width, 0);
  head.writeUInt32BE(height, 4);
  head.set([8, 6, 0, 0, 0], 8);
  const rows = Buffer.alloc(height * (width * 4 + 1)); // each row starts with a 0: no filter
  for (let y = 0; y < height; y++) rgba.copy(rows, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", deflateSync(rows)), chunk("IEND", Buffer.alloc(0))]);
}

export function themes(folders: string[], cache: string) {
  const found = new Map<string, { id: string; name: string; images: string[] }>();
  for (const folder of folders) {
    if (!existsSync(folder)) continue;
    for (const id of readdirSync(folder)) {
      const cursors = join(folder, id, "cursors");
      // The name ends up in Hyprland's config, so it may hold nothing that could end a string there.
      if (found.has(id) || !/^[\w .+-]+$/.test(id) || !existsSync(cursors)) continue;
      const images: string[] = [];
      for (const [i, names] of shapes.entries()) {
        const to = join(cache, id, `${i}.png`);
        const from = names.map((n) => join(cursors, n)).find((f) => existsSync(f));
        try {
          if (!existsSync(to)) {
            if (!from) continue;
            const picture = png(decode(readFileSync(from), 48));
            mkdirSync(join(cache, id), { recursive: true });
            writeFileSync(to, picture);
          }
          images.push(to);
        } catch {} // one broken shape does not hide the theme
      }
      if (images.length === 0) continue;
      const index = join(folder, id, "index.theme");
      const name = existsSync(index) ? /^Name=(.+)$/m.exec(readFileSync(index, "utf8"))?.[1]?.trim() : undefined;
      found.set(id, { id, name: name || id, images });
    }
  }
  return [...found.values()].sort((a, b) => a.name.localeCompare(b.name));
}

if (import.meta.main) {
  const data = env.XDG_DATA_HOME || join(homedir(), ".local/share");
  const all = [data, ...(env.XDG_DATA_DIRS || "/usr/local/share:/usr/share").split(":").filter((d) => d)];
  // Where the pointer itself is looked for, in the same order.
  const folders = [join(homedir(), ".icons"), ...all.map((d) => join(d, "icons"))];
  console.log(JSON.stringify(themes(folders, join(env.XDG_CACHE_HOME || join(homedir(), ".cache"), "empyrean/cursors"))));
}
