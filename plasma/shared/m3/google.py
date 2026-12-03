#!/usr/bin/env python3
"""Google helper for the Material Glass widgets: one sign-in for Tasks, Gmail and Calendar.

The widgets run this script (python3 google.py COMMAND ...) and read one JSON
object from stdout:

    {"ok": true, "data": ...}
    {"ok": true, "data": ..., "stale": true, "message": ...}    offline: last saved answer
    {"ok": false, "error": CODE, "message": TEXT, "url": URL}   url only for api_disabled

CODE is one of: not_configured, not_signed_in, api_disabled, network, api,
timeout, denied, usage.

Commands:
    status
    setup --client-id ID --client-secret SECRET
    setup --json FILE                     the client JSON downloaded from Google Cloud
    login                                 sign in in the default browser, wait up to 5 minutes
    logout                                revoke the token, keep the OAuth client
    reset                                 forget the token and the OAuth client
    tasks overview [--list ID]
    tasks complete LIST TASK | tasks reopen LIST TASK | tasks add LIST TITLE
    gmail summary [--max N]
    calendar events --start RFC3339 --end RFC3339

Every user brings their own OAuth client (a "Desktop app" client in their own
Google Cloud project), so nothing secret ships with Material Glass. Sign-in uses
the system browser with a loopback redirect and PKCE, as Google requires for
desktop apps.

Storage: the client and the account email live in ~/.config/material-glass/google
(mode 600). The refresh token goes to KWallet (folder "Material Glass", over
D-Bus) when it is available, otherwise into that directory. Access tokens (one hour) and
the last answer of every read command are cached in ~/.cache/material-glass/google
so the widgets keep showing data while offline.
"""

from __future__ import annotations

import argparse
import base64
import concurrent.futures
import contextlib
import email.utils
import fcntl
import hashlib
import json
import os
import secrets
import shutil
import socket
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

SCOPES = [
    "openid",
    "email",
    "https://www.googleapis.com/auth/tasks",
    "https://www.googleapis.com/auth/calendar.readonly",
    "https://www.googleapis.com/auth/gmail.metadata",
]
API_SCOPES = [s for s in SCOPES if s.startswith("https://")]

AUTH_URL = "https://accounts.google.com/o/oauth2/v2/auth"
TOKEN_URL = "https://oauth2.googleapis.com/token"
REVOKE_URL = "https://oauth2.googleapis.com/revoke"
TASKS = "https://tasks.googleapis.com/tasks/v1"
GMAIL = "https://gmail.googleapis.com/gmail/v1/users/me"
CALENDAR = "https://www.googleapis.com/calendar/v3"

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "material-glass" / "google"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "material-glass" / "google"
CLIENT_FILE = CONFIG / "client.json"
ACCOUNT_FILE = CONFIG / "account.json"
ACCESS_FILE = CACHE / "access.json"

KWALLET_SERVICES = (("org.kde.kwalletd6", "/modules/kwalletd6"),
                    ("org.kde.kwalletd5", "/modules/kwalletd5"))
APP_ID = "Material Glass"
WALLET_FOLDER = "Material Glass"
WALLET_ENTRY = "google-refresh-token"
LOGIN_TIMEOUT = 300


class Fail(Exception):
    def __init__(self, code: str, message: str = "", url: str = ""):
        super().__init__(message or code)
        self.code, self.message, self.url = code, message, url


class HttpError(Exception):
    def __init__(self, status: int, payload: dict):
        super().__init__(f"HTTP {status}")
        self.status, self.payload = status, payload


# ---- Files -------------------------------------------------------------------

def private_dir(path: Path) -> None:
    path.mkdir(parents=True, exist_ok=True)
    os.chmod(path, 0o700)


def write_private(path: Path, obj) -> None:
    private_dir(path.parent)
    tmp = path.with_suffix(".tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(obj, f)
    os.replace(tmp, path)


def read_json(path: Path, default=None):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


@contextlib.contextmanager
def token_lock():
    """Several widgets refresh at once; only one of them may refresh the token."""
    private_dir(CACHE)
    with open(CACHE / "lock", "w") as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        try:
            yield
        finally:
            fcntl.flock(f, fcntl.LOCK_UN)


# ---- Refresh token store (KWallet, else a private file) ---------------------------

def _wallet():
    """(api, handle) of the user's default KWallet over D-Bus, or None.

    kwallet-query is not used: it cannot create a folder and still exits 0 when
    a write into a missing folder stores nothing. Opening a locked wallet shows
    KWallet's own unlock prompt, so the call may wait for the user.
    """
    if os.environ.get("MG_GOOGLE_STORE") == "file":
        return None
    try:
        import dbus
        bus = dbus.SessionBus()
    except Exception:  # no dbus-python or no session bus
        return None
    for service, path in KWALLET_SERVICES:
        try:
            api = dbus.Interface(bus.get_object(service, path), "org.kde.KWallet")
            if not api.isEnabled():
                return None
            handle = int(api.open(api.networkWallet(), dbus.Int64(0), APP_ID, timeout=120))
            return (api, handle) if handle >= 0 else None
        except Exception:  # service missing, prompt cancelled or timed out
            continue
    return None


def wallet_write(token: str) -> bool:
    """Store the token in KWallet and read it back; False if it did not stick."""
    wallet = _wallet()
    if not wallet:
        return False
    api, handle = wallet
    try:
        if not api.hasFolder(handle, WALLET_FOLDER, APP_ID):
            api.createFolder(handle, WALLET_FOLDER, APP_ID)
        api.writePassword(handle, WALLET_FOLDER, WALLET_ENTRY, token, APP_ID)
        return str(api.readPassword(handle, WALLET_FOLDER, WALLET_ENTRY, APP_ID)) == token
    except Exception:
        return False


def save_refresh_token(account: dict, token: str) -> None:
    if wallet_write(token):
        account["store"] = "kwallet"
        account.pop("refresh_token", None)
    else:
        account["store"] = "file"
        account["refresh_token"] = token
    write_private(ACCOUNT_FILE, account)


def load_refresh_token() -> str:
    account = read_json(ACCOUNT_FILE, {})
    if not account.get("email"):
        raise Fail("not_signed_in", "Sign in to Google in the widget settings.")
    if account.get("store") != "kwallet":
        token = account.get("refresh_token")
    else:
        wallet = _wallet()
        if not wallet:
            raise Fail("not_signed_in", "KWallet is locked or turned off. Unlock it, or sign in again.")
        api, handle = wallet
        try:
            token = str(api.readPassword(handle, WALLET_FOLDER, WALLET_ENTRY, APP_ID))
        except Exception:
            token = ""
    if not token:
        raise Fail("not_signed_in", "The saved sign-in is gone. Sign in again.")
    return token


def forget_token() -> None:
    account = read_json(ACCOUNT_FILE, {})
    if account.get("store") == "kwallet":
        wallet = _wallet()
        if wallet:
            api, handle = wallet
            with contextlib.suppress(Exception):
                api.removeEntry(handle, WALLET_FOLDER, WALLET_ENTRY, APP_ID)
                if not api.entryList(handle, WALLET_FOLDER, APP_ID):
                    api.removeFolder(handle, WALLET_FOLDER, APP_ID)
    with contextlib.suppress(OSError):
        ACCOUNT_FILE.unlink()
    with contextlib.suppress(OSError):
        ACCESS_FILE.unlink()


# ---- HTTP --------------------------------------------------------------------------

def http(method: str, url: str, *, token: str | None = None, form: dict | None = None,
         body: dict | None = None, params: dict | None = None, timeout: float = 20):
    if params:
        url += "?" + urllib.parse.urlencode(params, doseq=True)
    headers = {"Accept": "application/json", "User-Agent": "material-glass-google/1"}
    data = None
    if form is not None:
        data = urllib.parse.urlencode(form).encode()
        headers["Content-Type"] = "application/x-www-form-urlencoded"
    elif body is not None:
        data = json.dumps(body).encode()
        headers["Content-Type"] = "application/json"
    if token:
        headers["Authorization"] = "Bearer " + token
    request = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            raw = response.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        try:
            payload = json.loads(e.read() or b"{}")
        except ValueError:
            payload = {}
        raise HttpError(e.code, payload if isinstance(payload, dict) else {}) from None
    except (urllib.error.URLError, TimeoutError, socket.timeout, ConnectionError) as e:
        raise Fail("network", str(getattr(e, "reason", e))) from None


def client() -> dict:
    c = read_json(CLIENT_FILE, {})
    if not c.get("client_id") or not c.get("client_secret"):
        raise Fail("not_configured", "Add your OAuth client in the widget settings.")
    return c


def access_token(force: bool = False) -> str:
    c = client()
    with token_lock():
        cached = read_json(ACCESS_FILE, {})
        if (not force and cached.get("client_id") == c["client_id"]
                and cached.get("expires", 0) > time.time() + 60):
            return cached["token"]
        refresh = load_refresh_token()
        try:
            r = http("POST", TOKEN_URL, form={
                "client_id": c["client_id"], "client_secret": c["client_secret"],
                "refresh_token": refresh, "grant_type": "refresh_token"})
        except HttpError as e:
            if e.payload.get("error") in ("invalid_grant", "invalid_client", "unauthorized_client"):
                forget_token()
                raise Fail("not_signed_in", "Google ended the session. Sign in again.") from None
            raise Fail("api", e.payload.get("error_description") or str(e)) from None
        write_private(ACCESS_FILE, {"token": r["access_token"], "client_id": c["client_id"],
                                    "expires": time.time() + int(r.get("expires_in", 3600))})
        return r["access_token"]


def api_failure(e: HttpError) -> Fail:
    error = e.payload.get("error")
    error = error if isinstance(error, dict) else {}
    message = error.get("message") or f"Google answered HTTP {e.status}"
    reasons, activation = set(), ""
    for detail in error.get("details", []) or []:
        reasons.add(detail.get("reason", ""))
        activation = activation or (detail.get("metadata") or {}).get("activationUrl", "")
    for item in error.get("errors", []) or []:
        reasons.add(item.get("reason", ""))
    if reasons & {"SERVICE_DISABLED", "accessNotConfigured"}:
        return Fail("api_disabled", message, activation)
    if "ACCESS_TOKEN_SCOPE_INSUFFICIENT" in reasons or "insufficientPermissions" in reasons:
        return Fail("not_signed_in", "Sign in again to give Material Glass access to this service.")
    return Fail("api", message)


def api(method: str, url: str, **kwargs):
    for attempt in (0, 1):
        try:
            return http(method, url, token=access_token(force=attempt == 1), **kwargs)
        except HttpError as e:
            if e.status == 401 and attempt == 0:
                continue
            raise api_failure(e) from None
    raise Fail("not_signed_in", "Sign in again.")


def cached(key: str, fetch):
    """Run a read command; save the answer, or fall back to the saved one offline."""
    path = CACHE / ("answer-" + hashlib.sha1(key.encode()).hexdigest()[:16] + ".json")
    try:
        data = fetch()
    except Fail as f:
        saved = read_json(path)
        if f.code == "network" and saved is not None:
            return {"ok": True, "data": saved, "stale": True, "message": f.message}
        raise
    write_private(path, data)
    return {"ok": True, "data": data}


# ---- Account -----------------------------------------------------------------------

def status() -> dict:
    c = read_json(CLIENT_FILE, {})
    a = read_json(ACCOUNT_FILE, {})
    configured = bool(c.get("client_id") and c.get("client_secret"))
    granted = set(a.get("scopes", []))
    return {
        "configured": configured,
        "clientId": c.get("client_id", ""),
        "signedIn": configured and bool(a.get("email")),
        "email": a.get("email", ""),
        "store": a.get("store", ""),
        "missingScopes": [s for s in API_SCOPES if a.get("email") and s not in granted],
    }


def setup(client_id: str | None, client_secret: str | None, json_file: str | None) -> dict:
    if json_file:
        try:
            data = json.loads(Path(json_file).expanduser().read_text())
        except (OSError, ValueError) as e:
            raise Fail("usage", f"Cannot read {json_file}: {e}") from None
        if "web" in data:
            raise Fail("usage", "This is a 'Web application' client. Create a 'Desktop app' client instead.")
        data = data.get("installed", data)
        client_id, client_secret = data.get("client_id"), data.get("client_secret")
    client_id, client_secret = (client_id or "").strip(), (client_secret or "").strip()
    if not client_id.endswith(".apps.googleusercontent.com"):
        raise Fail("usage", "The client ID ends with .apps.googleusercontent.com.")
    if not client_secret:
        raise Fail("usage", "The client secret is empty.")
    if read_json(CLIENT_FILE, {}).get("client_id") != client_id:
        forget_token()
    write_private(CLIENT_FILE, {"client_id": client_id, "client_secret": client_secret})
    return status()


PAGE = """<!doctype html><meta charset="utf-8"><title>Material Glass</title>
<style>body{{margin:0;height:100vh;display:grid;place-items:center;background:#131313;color:#e2e2e2;
font:16px "Google Sans",system-ui,sans-serif}}div{{padding:32px 40px;border-radius:28px;background:#1f1f1f;
max-width:420px;text-align:center}}h1{{font-weight:400;font-size:24px;margin:0 0 8px}}</style>
<div><h1>{title}</h1><p>{text}</p></div>"""


def login() -> dict:
    c = client()
    verifier = secrets.token_urlsafe(64)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    state = secrets.token_urlsafe(16)
    result: dict = {}

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            query = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            if query.get("state", [""])[0] != state:
                self.send_response(404)
                self.end_headers()
                return
            result["code"] = query.get("code", [""])[0]
            result["error"] = query.get("error", [""])[0]
            ok = bool(result["code"])
            page = PAGE.format(
                title="Connected" if ok else "Not connected",
                text="Material Glass can now show your Google data. You can close this tab."
                if ok else "Google did not grant access. You can close this tab and try again.")
            body = page.encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    server = HTTPServer(("127.0.0.1", 0), Handler)
    server.timeout = 2
    redirect = f"http://127.0.0.1:{server.server_port}"
    url = AUTH_URL + "?" + urllib.parse.urlencode({
        "client_id": c["client_id"], "redirect_uri": redirect, "response_type": "code",
        "scope": " ".join(SCOPES), "code_challenge": challenge, "code_challenge_method": "S256",
        "state": state, "access_type": "offline", "prompt": "consent"})
    print(url, file=sys.stderr, flush=True)
    if not os.environ.get("MG_GOOGLE_NO_BROWSER"):
        subprocess.Popen(["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         start_new_session=True)
    deadline = time.time() + LOGIN_TIMEOUT
    try:
        while "code" not in result and time.time() < deadline:
            server.handle_request()
    finally:
        server.server_close()
    if "code" not in result:
        raise Fail("timeout", "Sign-in was not finished in the browser within 5 minutes.")
    if not result["code"]:
        raise Fail("denied", "Google did not grant access" + (f" ({result['error']})." if result["error"] else "."))
    try:
        r = http("POST", TOKEN_URL, form={
            "code": result["code"], "client_id": c["client_id"], "client_secret": c["client_secret"],
            "redirect_uri": redirect, "grant_type": "authorization_code", "code_verifier": verifier})
    except HttpError as e:
        raise Fail("api", e.payload.get("error_description") or e.payload.get("error") or str(e)) from None
    if not r.get("refresh_token"):
        raise Fail("api", "Google sent no refresh token. Remove Material Glass at "
                          "myaccount.google.com/permissions and sign in again.")
    # The ID token comes straight from Google over TLS, so its payload is read as is.
    payload = r.get("id_token", "..").split(".")[1]
    claims = json.loads(base64.urlsafe_b64decode(payload + "=" * (-len(payload) % 4)) or b"{}")
    forget_token()
    save_refresh_token({"email": claims.get("email", "Google account"), "scopes": r.get("scope", "").split()},
                       r["refresh_token"])
    write_private(ACCESS_FILE, {"token": r["access_token"], "client_id": c["client_id"],
                                "expires": time.time() + int(r.get("expires_in", 3600))})
    return status()


def logout() -> dict:
    with contextlib.suppress(Fail, HttpError):
        token = load_refresh_token()
        http("POST", REVOKE_URL, form={"token": token}, timeout=10)
    forget_token()
    return status()


def reset() -> dict:
    logout()
    with contextlib.suppress(OSError):
        CLIENT_FILE.unlink()
    shutil.rmtree(CACHE, ignore_errors=True)
    return status()


# ---- Tasks -------------------------------------------------------------------------

def task_lists() -> list[dict]:
    items = api("GET", f"{TASKS}/users/@me/lists", params={"maxResults": 100}).get("items", [])
    return [{"id": l["id"], "title": l.get("title", "")} for l in items]


def tasks_overview(list_id: str) -> dict:
    lists = task_lists()
    if not lists:
        return {"lists": [], "list": None, "tasks": []}
    current = next((l for l in lists if l["id"] == list_id), lists[0])  # first list = default
    items, page = [], None
    while True:
        params = {"showCompleted": "false", "showHidden": "false", "maxResults": 100}
        if page:
            params["pageToken"] = page
        r = api("GET", f"{TASKS}/lists/{urllib.parse.quote(current['id'])}/tasks", params=params)
        items += r.get("items", [])
        page = r.get("nextPageToken")
        if not page:
            break
    tasks = [{"id": t["id"], "title": t.get("title", ""), "notes": t.get("notes", ""),
              "due": (t.get("due") or "")[:10], "parent": t.get("parent", ""),
              "position": t.get("position", "")} for t in items if t.get("title")]
    # Google's order: top-level tasks by position, each followed by its subtasks.
    top = sorted((t for t in tasks if not t["parent"]), key=lambda t: t["position"])
    children: dict[str, list] = {}
    for t in tasks:
        if t["parent"]:
            children.setdefault(t["parent"], []).append(t)
    ordered = []
    for t in top:
        ordered.append(t)
        ordered += sorted(children.get(t["id"], []), key=lambda c: c["position"])
    return {"lists": lists, "list": current, "tasks": ordered}


def task_path(list_id: str, task_id: str = "") -> str:
    path = f"{TASKS}/lists/{urllib.parse.quote(list_id)}/tasks"
    return path + (f"/{urllib.parse.quote(task_id)}" if task_id else "")


# ---- Gmail -------------------------------------------------------------------------

def gmail_summary(limit: int) -> dict:
    inbox = api("GET", f"{GMAIL}/labels/INBOX")
    ids = api("GET", f"{GMAIL}/messages",
              params={"labelIds": ["INBOX", "UNREAD"], "maxResults": limit}).get("messages", [])

    def message(item):
        m = api("GET", f"{GMAIL}/messages/{item['id']}",
                params={"format": "metadata", "metadataHeaders": ["From", "Subject"]})
        headers = {h["name"].lower(): h["value"] for h in m.get("payload", {}).get("headers", [])}
        name, address = email.utils.parseaddr(headers.get("from", ""))
        return {"id": m["id"], "threadId": m.get("threadId", m["id"]), "from": name or address,
                "address": address, "subject": headers.get("subject", ""),
                "time": int(m.get("internalDate", 0))}

    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        messages = list(pool.map(message, ids))
    return {"account": read_json(ACCOUNT_FILE, {}).get("email", ""),
            "unread": inbox.get("threadsUnread", 0), "messages": messages}


# ---- Calendar ----------------------------------------------------------------------

def calendar_events(start: str, end: str) -> dict:
    calendars = api("GET", f"{CALENDAR}/users/me/calendarList",
                    params={"minAccessRole": "reader", "maxResults": 250}).get("items", [])
    calendars = [c for c in calendars if c.get("selected") and not c.get("hidden")]

    def events(cal):
        r = api("GET", f"{CALENDAR}/calendars/{urllib.parse.quote(cal['id'], safe='')}/events",
                params={"timeMin": start, "timeMax": end, "singleEvents": "true",
                        "orderBy": "startTime", "maxResults": 250})
        out = []
        for e in r.get("items", []):
            if e.get("status") == "cancelled":
                continue
            all_day = "date" in e.get("start", {})
            out.append({
                "title": e.get("summary") or "(No title)",
                "start": e["start"].get("date") or e["start"].get("dateTime", ""),
                "end": e.get("end", {}).get("date") or e.get("end", {}).get("dateTime", ""),
                "allDay": all_day,
                "color": cal.get("backgroundColor", ""),
                "calendar": cal.get("summaryOverride") or cal.get("summary", ""),
                "link": e.get("htmlLink", ""),
            })
        return out

    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        found = [e for chunk in pool.map(events, calendars) for e in chunk]
    found.sort(key=lambda e: (e["start"][:10], not e["allDay"], e["start"]))
    return {"events": found}


# ---- Command line ------------------------------------------------------------------

class ArgumentError(Exception):
    pass


class Parser(argparse.ArgumentParser):
    """Answers bad arguments in JSON like everything else (subcommands inherit it)."""

    def error(self, message):
        raise ArgumentError(message)


def parser() -> argparse.ArgumentParser:
    p = Parser(prog="google.py", description="Google helper for Material Glass widgets")
    sub = p.add_subparsers(dest="command", required=True)
    sub.add_parser("status")
    s = sub.add_parser("setup")
    s.add_argument("--client-id")
    s.add_argument("--client-secret")
    s.add_argument("--json")
    for name in ("login", "logout", "reset"):
        sub.add_parser(name)

    t = sub.add_parser("tasks").add_subparsers(dest="action", required=True)
    t.add_parser("overview").add_argument("--list", default="")
    for name in ("complete", "reopen"):
        a = t.add_parser(name)
        a.add_argument("list")
        a.add_argument("task")
    a = t.add_parser("add")
    a.add_argument("list")
    a.add_argument("title")

    g = sub.add_parser("gmail").add_subparsers(dest="action", required=True)
    g.add_parser("summary").add_argument("--max", type=int, default=5)

    c = sub.add_parser("calendar").add_subparsers(dest="action", required=True)
    e = c.add_parser("events")
    e.add_argument("--start", required=True)
    e.add_argument("--end", required=True)
    return p


def run(args) -> dict:
    if args.command == "status":
        return {"ok": True, "data": status()}
    if args.command == "setup":
        return {"ok": True, "data": setup(args.client_id, args.client_secret, args.json)}
    if args.command in ("login", "logout", "reset"):
        return {"ok": True, "data": {"login": login, "logout": logout, "reset": reset}[args.command]()}
    if args.command == "tasks":
        if args.action == "overview":
            return cached("tasks:" + args.list, lambda: tasks_overview(args.list))
        if args.action == "add":
            return {"ok": True, "data": api("POST", task_path(args.list), body={"title": args.title})}
        body = {"status": "completed"} if args.action == "complete" else {"status": "needsAction", "completed": None}
        return {"ok": True, "data": api("PATCH", task_path(args.list, args.task), body=body)}
    if args.command == "gmail":
        limit = max(1, min(args.max, 20))
        return cached(f"gmail:{limit}", lambda: gmail_summary(limit))
    if args.command == "calendar":
        return cached(f"calendar:{args.start}:{args.end}", lambda: calendar_events(args.start, args.end))
    raise Fail("usage", "Unknown command")


def main() -> int:
    try:
        reply = run(parser().parse_args())
    except ArgumentError as e:
        reply = {"ok": False, "error": "usage", "message": str(e)}
    except Fail as f:
        reply = {"ok": False, "error": f.code, "message": f.message}
        if f.url:
            reply["url"] = f.url
    except HttpError as e:
        reply = {"ok": False, "error": "api", "message": str(e)}
    print(json.dumps(reply, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
