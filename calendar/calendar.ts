#!/usr/bin/env bun
// Fetches iCal (.ics) links and Notion databases and prints the next few days of events as JSON
// for the calendar in Empyrean. First written for the serpantinum calendar widget.
// Usage: bun calendar.ts [--from YYYY-MM-DD] --days 7 [<url | notion:<database link or id>> ...]
// Without links it reads them from CALENDAR_LINKS or ~/.local/state/serpantinum/calendar/links.json.
// That is the safer way: the links are secrets, and arguments show up in the process list.
// Notion needs an integration secret in ~/.local/state/serpantinum/calendar/notion-token.
import ical, { type ParameterValue, type VEvent } from "node-ical";

export type CalendarEvent = {
  title: string;
  start: number;
  end: number;
  allDay: boolean;
  location: string;
  source: number;
  due: boolean; // Notion deadline, not a meeting
  tags: { name: string; color: string }[]; // Notion Class and Type selects, with their Notion color
};

export type CalendarSource = { name: string; error: string };

const text = (v: ParameterValue | string | undefined): string =>
  (typeof v === "string" ? v : (v?.val ?? "")).trim();

export function parseCalendar(body: string, source: number, from: Date, to: Date) {
  const data = ical.sync.parseICS(body);
  const name = text(data.vcalendar?.["WR-CALNAME"]);
  const events: CalendarEvent[] = Object.values(data)
    .filter((c): c is VEvent => c?.type === "VEVENT" && !(c as VEvent).recurrenceid)
    .flatMap((ev) => ical.expandRecurringEvent(ev, { from, to, expandOngoing: true }))
    .filter((i) => i.event.status !== "CANCELLED")
    .map((i) => ({
      title: text(i.summary) || "(no title)",
      start: i.start.getTime(),
      end: (i.end ?? i.start).getTime(),
      allDay: i.isFullDay,
      location: text(i.event.location),
      source,
      due: false,
      tags: [],
    }));
  return { name, events };
}

const NOTION_TOKEN_FILE = `${process.env.HOME}/.local/state/serpantinum/calendar/notion-token`;

type NotionPage = { properties: Record<string, any> };

// Notion page -> event: the title property is the name, the date property the time.
// Finished pages are skipped: a ticked "Completed"/"Done" checkbox, or a status in the Complete group.
export function notionEvent(page: NotionPage, dateProp: string, source: number, doneStatus = new Set<string>()): CalendarEvent | null {
  const entries = Object.entries(page.properties);
  const props = entries.map(([, p]) => p);
  const date = page.properties[dateProp]?.date;
  if (!date?.start) return null;
  if (entries.some(([name, p]) => p.type === "checkbox" && p.checkbox && /complet|done/i.test(name))) return null;
  if (props.some((p) => p.type === "status" && doneStatus.has(p.status?.name))) return null;
  const title = (props.find((p) => p.type === "title")?.title ?? []).map((t: any) => t.plain_text).join("").trim();
  const pick = (want: string) => entries.find(([name, p]) => p.type === "select" && name.toLowerCase() === want)?.[1].select;
  const tags = [pick("class"), pick("type")].filter(Boolean).map((s) => ({ name: s.name, color: s.color }));
  // a deadline shows only on its due day: the end of a date range
  const due: string = date.end ?? date.start;
  const allDay = !due.includes("T");
  const start = (allDay ? new Date(`${due.slice(0, 10)}T00:00:00`) : new Date(due)).getTime();
  const end = allDay ? start + 86_400_000 : start;
  return { title: title || "(no title)", start, end, allDay, location: "", source, due: true, tags };
}

async function notion(path: string, token: string, body?: object) {
  const res = await fetch(`https://api.notion.com/v1/${path}`, {
    method: body ? "POST" : "GET",
    headers: { Authorization: `Bearer ${token}`, "Notion-Version": "2025-09-03", "Content-Type": "application/json" },
    body: body && JSON.stringify(body),
    signal: AbortSignal.timeout(20_000),
  });
  const json: any = await res.json();
  if (!res.ok) throw Object.assign(new Error(json.message ?? `HTTP ${res.status}`), { status: res.status });
  return json;
}

// Accepts a database link/id (all its data sources) or a data source id.
async function fetchNotion(ref: string, source: number, from: Date, to: Date) {
  const id = ref.replace(/\?.*$/, "").replace(/-/g, "").match(/[0-9a-f]{32}(?!.*[0-9a-f]{32})/i)?.[0];
  if (!id) throw new Error("no Notion database id in link");
  const token = (await Bun.file(NOTION_TOKEN_FILE).text().catch(() => "")).trim();
  if (!token) throw new Error("no Notion token saved");
  let sources: { id: string; name: string }[];
  try {
    sources = (await notion(`databases/${id}`, token)).data_sources;
  } catch (e: any) {
    if (e.status !== 404) throw e;
    const ds = await notion(`data_sources/${id}`, token).catch(() => {
      throw new Error("Notion database not shared with the integration (linked views do not work, use the source database)");
    });
    sources = [{ id: ds.id, name: ds.title.map((t: any) => t.plain_text).join("") }];
  }
  const events: CalendarEvent[] = [];
  for (const ds of sources) {
    const schema = await notion(`data_sources/${ds.id}`, token);
    const dateProp = Object.entries<any>(schema.properties).find(([, p]) => p.type === "date")?.[0];
    if (!dateProp) continue;
    const doneStatus = new Set<string>();
    for (const p of Object.values<any>(schema.properties)) {
      if (p.type !== "status") continue;
      const names = new Map(p.status.options.map((o: any) => [o.id, o.name]));
      for (const g of p.status.groups) if (g.name === "Complete") for (const id of g.option_ids) doneStatus.add(names.get(id) as string);
    }
    const filter = { and: [
      { property: dateProp, date: { on_or_after: from.toISOString() } },
      { property: dateProp, date: { before: to.toISOString() } },
    ] };
    let cursor: string | undefined;
    do {
      const page = await notion(`data_sources/${ds.id}/query`, token, { filter, page_size: 100, start_cursor: cursor });
      for (const p of page.results) {
        const ev = notionEvent(p, dateProp, source, doneStatus);
        if (ev) events.push(ev);
      }
      cursor = page.has_more ? page.next_cursor : undefined;
    } while (cursor);
  }
  return { name: sources.map((s) => s.name).join(", "), events };
}

export async function fetchCalendars(urls: string[], days: number, now = new Date(), start = now) {
  const from = new Date(start.getFullYear(), start.getMonth(), start.getDate());
  const to = new Date(from.getFullYear(), from.getMonth(), from.getDate() + days);
  const results = await Promise.all(
    urls.map(async (url, source) => {
      try {
        if (/^notion:/i.test(url)) return { ...(await fetchNotion(url.slice(7), source, from, to)), error: "" };
        const res = await fetch(url.replace(/^webcal:/i, "https:"), { signal: AbortSignal.timeout(20_000) });
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        return { ...parseCalendar(await res.text(), source, from, to), error: "" };
      } catch (e) {
        // never echo the URL back: calendar links carry a secret key
        return { name: "", events: [] as CalendarEvent[], error: e instanceof Error ? e.message : String(e) };
      }
    }),
  );
  return {
    updated: now.getTime(),
    sources: results.map(({ name, error }): CalendarSource => ({ name, error })),
    events: results.flatMap((r) => r.events).sort((a, b) => a.start - b.start || Number(b.allDay) - Number(a.allDay)),
  };
}

export const validLinks = (list: string[]) =>
  list.map((u) => u.trim()).filter((u) => /^((https?|webcal):\/\/|notion:)/i.test(u));

// {"urls": "<one per line>"}; a missing or broken file means no calendars.
export const savedLinks = (body: string): string[] => {
  try {
    return validLinks(String(JSON.parse(body).urls ?? "").split(/\s+/));
  } catch {
    return [];
  }
};

if (import.meta.main) {
  const args = process.argv.slice(2);
  const daysAt = args.indexOf("--days");
  const days = daysAt >= 0 ? Math.max(1, Number(args.splice(daysAt, 2)[1]) || 7) : 7;
  const fromAt = args.indexOf("--from");
  const start = fromAt >= 0 ? new Date(`${args.splice(fromAt, 2)[1]}T00:00:00`) : new Date();
  const file = process.env.CALENDAR_LINKS ?? `${process.env.HOME}/.local/state/serpantinum/calendar/links.json`;
  const urls = args.length ? validLinks(args) : savedLinks(await Bun.file(file).text().catch(() => ""));
  console.log(JSON.stringify(await fetchCalendars(urls, days, new Date(), isNaN(start.getTime()) ? new Date() : start)));
}
