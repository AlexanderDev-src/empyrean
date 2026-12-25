import { expect, test } from "bun:test";
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { inflateSync } from "node:zlib";
import { decode, png, themes } from "./cursors";

// An Xcursor file with one 1x1 picture per size, whose blue is the size itself.
function xcursor(sizes: number[], alpha = 255): Buffer {
  const words: number[] = [0x72756358, 16, 0x10000, sizes.length];
  sizes.forEach((s, i) => words.push(0xfffd0002, s, 16 + sizes.length * 12 + i * 40));
  for (const s of sizes) words.push(36, 0xfffd0002, s, 1, 1, 1, 0, 0, 0, ((alpha << 24) | s) >>> 0);
  const out = Buffer.alloc(words.length * 4);
  words.forEach((w, i) => out.writeUInt32LE(w, i * 4));
  return out;
}

test("takes the nearest size, and undoes the multiplied alpha", () => {
  expect([...decode(xcursor([24, 32, 64]), 30).rgba]).toEqual([0, 0, 32, 255]);
  expect([...decode(xcursor([64], 128), 30).rgba]).toEqual([0, 0, 128, 128]);
});
test("broken files are refused", () => {
  expect(() => decode(Buffer.from("hello, this is no cursor"), 24)).toThrow();
  expect(() => decode(xcursor([24]).subarray(0, 60), 24)).toThrow();
});
test("the picture can be read back", () => {
  const out = png(decode(xcursor([24]), 24));
  const at = out.indexOf("IDAT");
  expect([...inflateSync(out.subarray(at + 4, at + 4 + out.readUInt32BE(at - 4)))]).toEqual([0, 0, 0, 24, 255]);
});
test("lists themes once, the first folder wins, and leaves out odd names", () => {
  const dir = mkdtempSync(join(tmpdir(), "cursors-"));
  const make = (folder: string, id: string, name?: string) => {
    mkdirSync(join(dir, folder, id, "cursors"), { recursive: true });
    writeFileSync(join(dir, folder, id, "cursors/left_ptr"), xcursor([24]));
    if (name) writeFileSync(join(dir, folder, id, "index.theme"), `[Icon Theme]\nName=${name}\n`);
  };
  make("a", "One", "Mine"); make("b", "One", "Theirs"); make("b", "two"); make("b", 'x"y');
  mkdirSync(join(dir, "b", "no-cursors"));
  const list = themes([join(dir, "a"), join(dir, "b"), join(dir, "gone")], join(dir, "cache"));
  expect(list.map((t) => [t.id, t.name])).toEqual([["One", "Mine"], ["two", "two"]]);
  expect(readFileSync(list[0]!.images[0]!).subarray(1, 4).toString()).toBe("PNG");
});
