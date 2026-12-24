import { expect, test } from "bun:test";
import { fetchCalendars, notionEvent, parseCalendar, savedLinks } from "./calendar";

const notionPage = (start: string, end: string | null = null) => ({
  properties: {
    Title: { type: "title", title: [{ plain_text: "Cal II " }, { plain_text: "Final" }] },
    "Due Date": { type: "date", date: { start, end, time_zone: null } },
  },
});

test("notion pages become deadlines: all-day, timed, ranges", () => {
  const day = notionEvent(notionPage("2026-10-23"), "Due Date", 1)!;
  expect(day).toEqual({ title: "Cal II Final", start: new Date(2026, 9, 23).getTime(), end: new Date(2026, 9, 24).getTime(), allDay: true, location: "", source: 1, due: true, tags: [] });
  const timed = notionEvent(notionPage("2026-10-23T13:00:00.000+07:00"), "Due Date", 1)!;
  expect(timed.allDay).toBe(false);
  expect(new Date(timed.start).toISOString()).toBe("2026-10-23T06:00:00.000Z");
  expect(timed.end).toBe(timed.start);
  // a range is due on its last day only
  const range = notionEvent(notionPage("2026-10-23", "2026-10-25"), "Due Date", 1)!;
  expect([range.start, range.end]).toEqual([new Date(2026, 9, 25).getTime(), new Date(2026, 9, 26).getTime()]);
  const timedRange = notionEvent(notionPage("2026-10-23T13:00:00.000+07:00", "2026-10-23T16:00:00.000+07:00"), "Due Date", 1)!;
  expect(new Date(timedRange.start).toISOString()).toBe("2026-10-23T09:00:00.000Z");
  expect(notionEvent({ properties: { "Due Date": { type: "date", date: null } } }, "Due Date", 1)).toBeNull();
});

const ics = `BEGIN:VCALENDAR
VERSION:2.0
X-WR-CALNAME:Uni
BEGIN:VTIMEZONE
TZID:Asia/Bangkok
BEGIN:STANDARD
DTSTART:19700101T000000
TZOFFSETFROM:+0700
TZOFFSETTO:+0700
END:STANDARD
END:VTIMEZONE
BEGIN:VEVENT
UID:weekly
SUMMARY:Lab
DTSTART;TZID=Asia/Bangkok:20261019T090000
DTEND;TZID=Asia/Bangkok:20261019T110000
RRULE:FREQ=WEEKLY;COUNT=4
EXDATE;TZID=Asia/Bangkok:20261026T090000
END:VEVENT
BEGIN:VEVENT
UID:weekly
RECURRENCE-ID;TZID=Asia/Bangkok:20261102T090000
SUMMARY:Lab (moved)
DTSTART;TZID=Asia/Bangkok:20261103T130000
DTEND;TZID=Asia/Bangkok:20261103T150000
END:VEVENT
BEGIN:VEVENT
UID:holiday
SUMMARY:Holiday
DTSTART;VALUE=DATE:20261023
DTEND;VALUE=DATE:20261024
END:VEVENT
BEGIN:VEVENT
UID:call
SUMMARY:Call with London
LOCATION:Meet
DTSTART:20261020T140000Z
DTEND:20261020T150000Z
END:VEVENT
BEGIN:VEVENT
UID:gone
SUMMARY:Cancelled
STATUS:CANCELLED
DTSTART:20261021T020000Z
DTEND:20261021T030000Z
END:VEVENT
END:VCALENDAR`;

test("expands recurrences, exdates, overrides, timezones and skips cancelled", () => {
  const { name, events } = parseCalendar(ics, 2, new Date("2026-10-18T17:00:00Z"), new Date("2026-11-30T17:00:00Z"));
  expect(name).toBe("Uni");
  expect(events.map((e) => e.title).sort()).toEqual(["Call with London", "Holiday", "Lab", "Lab", "Lab (moved)"]);
  const labs = events.filter((e) => e.title === "Lab").map((e) => new Date(e.start).toISOString()).sort();
  expect(labs).toEqual(["2026-10-19T02:00:00.000Z", "2026-11-09T02:00:00.000Z"]);
  expect(new Date(events.find((e) => e.title === "Lab (moved)")!.start).toISOString()).toBe("2026-11-03T06:00:00.000Z");
  const holiday = events.find((e) => e.title === "Holiday")!;
  expect(holiday.allDay).toBe(true);
  expect(holiday.start).toBe(new Date(2026, 9, 23).getTime());
  expect(events.find((e) => e.title === "Call with London")!.location).toBe("Meet");
  expect(events.every((e) => e.source === 2)).toBe(true);
});

test("a bad link reports an error without leaking the URL", async () => {
  const out = await fetchCalendars(["http://127.0.0.1:9/secret-key/basic.ics"], 7);
  expect(out.events).toEqual([]);
  expect(out.sources[0].error).not.toBe("");
  expect(out.sources[0].error).not.toContain("secret-key");
});

test("finished notion pages are skipped", () => {
  const page = (extra: object) => ({ properties: { ...notionPage("2026-10-23").properties, ...extra } });
  const done = new Set(["Summit", "Done [waiting submit⏳]"]);
  expect(notionEvent(page({ "Completed?": { type: "checkbox", checkbox: true } }), "Due Date", 0, done)).toBeNull();
  expect(notionEvent(page({ Status: { type: "status", status: { name: "Summit" } } }), "Due Date", 0, done)).toBeNull();
  expect(notionEvent(page({ "Completed?": { type: "checkbox", checkbox: false }, Status: { type: "status", status: { name: "In progress" } } }), "Due Date", 0, done)).not.toBeNull();
});

test("notion Class and Type selects become tags", () => {
  const page = (extra: object) => ({ properties: { ...notionPage("2026-10-23").properties, ...extra } });
  const sel = (name: string | null) => ({ type: "select", select: name && { name, color: "blue" } });
  expect(notionEvent(page({ Class: sel("DBMS"), Type: sel("Exam") }), "Due Date", 0)!.tags).toEqual([{ name: "DBMS", color: "blue" }, { name: "Exam", color: "blue" }]);
  expect(notionEvent(page({ Class: sel(null), Type: sel("Quiz") }), "Due Date", 0)!.tags).toEqual([{ name: "Quiz", color: "blue" }]);
});

test("saved links: one per line, others dropped, broken file is empty", () => {
  expect(savedLinks('{"urls": "https://a.test/x.ics\\nnotion:abc\\nfile:///etc/passwd", "days": 7}')).toEqual(["https://a.test/x.ics", "notion:abc"]);
  expect(savedLinks("{")).toEqual([]);
  expect(savedLinks("")).toEqual([]);
});
