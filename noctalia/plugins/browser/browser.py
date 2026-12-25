"""Noctalia browser provider. All output goes to the calling launcher."""
import json
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
from contextlib import closing

ROOT = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config") / "google-chrome"
SERVICE = "org.kde.plasma.browser_integration"
RUNNERS = {"tabs": "/TabsRunner", "live": "/HistoryRunner"}
SIZE = 20


def hint(title, subtitle=""):
    return {"id": "error", "title": title, "subtitle": subtitle}


def row(action, title, subtitle, glyph="history"):
    return dict(id=json.dumps(action), title=title[:180], subtitle=subtitle[:250], glyph=glyph)


def chrome(query):
    match = re.fullmatch(r"#([1-9]\d{0,6})(?: (.*))?", query)
    page, term = (int(match[1]), match[2] or "") if match else (1, query)
    offset = (page - 1) * SIZE
    hits, errors = [], []
    for db in ROOT.glob("*/History"):
        profile = db.parent.name
        if profile != "Default" and not re.fullmatch(r"Profile \d+", profile):
            continue
        try:
            with closing(sqlite3.connect(db.as_uri() + "?mode=ro", uri=True, timeout=.25)) as conn:
                conn.create_function("fold", 1, lambda s: (s or "").casefold())
                sql = """SELECT last_visit_time, id, title, url FROM urls
                         WHERE last_visit_time > 0 AND (url LIKE 'https://%' OR url LIKE 'http://%')
                         AND (? = '' OR instr(fold(title), ?) OR instr(fold(url), ?))
                         ORDER BY last_visit_time DESC, id DESC LIMIT ?"""
                hits.extend((*item, profile) for item in conn.execute(
                    sql, (term.casefold(),) * 3 + (offset + SIZE + 1,)))
        except sqlite3.Error:
            errors.append(profile)
    hits.sort(reverse=True)
    rows = [row(["chrome", profile, uid], title or url, profile + " · " + url)
            for _, uid, title, url, profile in hits[offset:offset + SIZE]]
    for target, label, show in [(page + 1, "Older", len(hits) > offset + SIZE),
                                (page - 1, "Newer", page > 1)]:
        if show:
            rows.append(dict(id=label, title=f"{label} · Page {target}", glyph="arrow-right",
                             query=f"/web #{target} {term}".rstrip()))
    if errors:
        rows.append(hint("Cannot read Chrome history", ", ".join(errors)))
    return rows or [hint("No matching Chrome pages", "Try tabs <term> or live <term>")]


def call(name, path, interface, method, signature, args):
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    return bus.call_sync(name, path, interface, method, GLib.Variant(signature, args),
                         None, Gio.DBusCallFlags.NONE, 1800, None).unpack()


def plasma(mode, term):
    if not term:
        return [hint("Enter a title or URL", f"/web {mode} example")]
    try:
        from gi.repository import GLib
    except ImportError:
        return [hint("Install Python GObject bindings")]
    try:
        names, = call("org.freedesktop.DBus", "/org/freedesktop/DBus",
                      "org.freedesktop.DBus", "ListNames", "()", ())
    except GLib.Error:
        return [hint("Desktop session bus unavailable")]
    rows = []
    for name in names:
        if not re.fullmatch(re.escape(SERVICE) + r"(-\d+)?", name):
            continue
        try:
            matches, = call(name, RUNNERS[mode], "org.kde.krunner1", "Match", "(s)", (term,))
        except GLib.Error:
            rows.append(hint("Plasma runner unavailable", "Check extension settings"))
            continue
        for uid, title, _, _, _, props in matches:
            if mode == "live" and uid != "REQUEST_PERMISSION" and not uid.partition("@@@")[2].startswith(("https://", "http://")):
                continue
            rows.append(row([mode, name, uid], title, props.get("subtext", ""),
                            "browser" if mode == "tabs" else "history"))
    return rows or [hint("No Plasma matches", "Check the browser is running and integration enabled")]


def search(text):
    mode, _, term = text.strip().partition(" ")
    return plasma(mode, term.strip()) if mode in RUNNERS else chrome(text.strip())


def activate(action):
    mode, source, uid = action
    if mode == "chrome":
        if not re.fullmatch(r"Default|Profile \d+", source):
            raise ValueError("Invalid profile")
        db = ROOT / source / "History"
        with closing(sqlite3.connect(db.as_uri() + "?mode=ro", uri=True)) as conn:
            url, = conn.execute("SELECT url FROM urls WHERE id=?", (uid,)).fetchone()
        if not url.startswith(("http://", "https://")):
            raise ValueError("Unsupported URL")
        subprocess.Popen(["google-chrome-stable", "--profile-directory=" + source, url],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    elif mode in RUNNERS and re.fullmatch(re.escape(SERVICE) + r"(-\d+)?", source):
        call(source, RUNNERS[mode], "org.kde.krunner1", "Run", "(ss)", (uid, ""))
    else:
        raise ValueError("Invalid action")


if __name__ == "__main__":
    if sys.argv[1] == "search":
        print(json.dumps(search(sys.argv[2]), ensure_ascii=False))
    elif sys.argv[1] == "open":
        activate(json.loads(sys.argv[2]))
        print("ok")
