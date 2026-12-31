#!/usr/bin/env python3
"""App Store Connect from the command line: see where a release stands,
build and upload it, write its notes, and send it for review.

    Tools/dev asc status            # start here: the app, its versions, builds, groups

Every command that changes anything (App Store Connect, the developer
account's signing, or project.pbxproj) is a DRY RUN unless given
--confirm. A dry run prints exactly what would be done (each request's
method, path and body) and does nothing.

    SUBMITTING FOR REVIEW: a Claude session must ask Abraham in chat, and
    have his yes for that version, before running `submit --confirm`.
    Every time. A yes for one version is not a yes for the next.

Credentials (never in the repository, never printed):
    ~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8   the API key
    ~/.appstoreconnect/config.json   {"key_id": "...", "issuer_id": "..."}
or the environment: ASC_KEY_ID, ASC_ISSUER_ID, and optionally ASC_KEY_PATH.
`asc setup` checks them. Tools/AppStore/README.md says how to make the key.

Python 3 standard library and the openssl CLI (for the ES256 signature).
"""
import argparse
import base64
import difflib
import hashlib
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
PBXPROJ = ROOT / "app.xcodeproj" / "project.pbxproj"
BUNDLE_ID = "com.lumenviae.app"
TEAM_ID = "UMW55JA6M2"
API = "https://api.appstoreconnect.apple.com"
CONFIG_DIR = pathlib.Path(os.environ.get("ASC_CONFIG_DIR", pathlib.Path.home() / ".appstoreconnect"))
ARCHIVES = ROOT / ".build" / "archives"
TOKEN_LIFETIME = 19 * 60  # Apple allows at most 20 minutes
DEFAULT_LOCALE = "en-US"


class Fail(Exception):
    """An error the user can act on; printed without a traceback."""


# --- Credentials ---------------------------------------------------------------

def credentials():
    """(key_id, issuer_id, key_path) from the environment or the config file."""
    config = {}
    path = CONFIG_DIR / "config.json"
    if path.exists():
        try:
            config = json.loads(path.read_text())
        except ValueError:
            raise Fail(f"{path} is not valid JSON")
    key_id = os.environ.get("ASC_KEY_ID") or config.get("key_id")
    issuer = os.environ.get("ASC_ISSUER_ID") or config.get("issuer_id")
    if not key_id or not issuer:
        raise Fail("no App Store Connect key configured: set ASC_KEY_ID and ASC_ISSUER_ID, "
                   f"or write {path} (see Tools/AppStore/README.md), then run `asc setup`")
    key_path = pathlib.Path(os.environ.get("ASC_KEY_PATH") or config.get("key_path")
                            or CONFIG_DIR / "private_keys" / f"AuthKey_{key_id}.p8").expanduser()
    if not key_path.exists():
        raise Fail(f"the key file is missing: {key_path}")
    return key_id, issuer, key_path


# --- The token -------------------------------------------------------------------

def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def der_to_raw(der, size=32):
    try:
        return _der_to_raw(der, size)
    except IndexError:
        raise ValueError("truncated DER signature") from None


def _der_to_raw(der, size=32):
    """An ECDSA signature as openssl writes it (DER: a SEQUENCE of two
    INTEGERs) to the raw r||s that JWS's ES256 wants, each left-padded to
    `size` bytes."""
    def read_length(buf, i):
        first = buf[i]
        if first < 0x80:
            return first, i + 1
        count = first & 0x7F
        if count == 0 or count > 2:
            raise ValueError("unsupported DER length")
        return int.from_bytes(buf[i + 1:i + 1 + count], "big"), i + 1 + count

    if not der or der[0] != 0x30:
        raise ValueError("not a DER SEQUENCE")
    length, i = read_length(der, 1)
    if i + length != len(der):
        raise ValueError("DER SEQUENCE length does not match")
    parts = []
    for _ in range(2):
        if der[i] != 0x02:
            raise ValueError("expected a DER INTEGER")
        n, i = read_length(der, i + 1)
        value = der[i:i + n].lstrip(b"\x00")
        if len(value) > size:
            raise ValueError("INTEGER longer than the curve")
        parts.append(value.rjust(size, b"\x00"))
        i += n
    if i != len(der):
        raise ValueError("trailing bytes after the signature")
    return b"".join(parts)


def raw_to_der(raw):
    """The inverse of der_to_raw, for the tests' verification."""
    def integer(b):
        b = b.lstrip(b"\x00") or b"\x00"
        if b[0] & 0x80:
            b = b"\x00" + b
        return b"\x02" + bytes([len(b)]) + b
    half = len(raw) // 2
    body = integer(raw[:half]) + integer(raw[half:])
    return b"\x30" + bytes([len(body)]) + body


def sign_es256(message, key_path):
    if not shutil.which("openssl"):
        raise Fail("openssl is not on the PATH")
    proc = subprocess.run(["openssl", "dgst", "-sha256", "-sign", str(key_path)],
                          input=message, capture_output=True)
    if proc.returncode != 0:
        # openssl's message names the file at most, never the key's contents
        raise Fail("openssl could not sign with the API key (is it an App Store Connect .p8?)")
    return der_to_raw(proc.stdout)


def make_token(key_id, issuer, key_path, now=None):
    now = int(time.time() if now is None else now)
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    claims = {"iss": issuer, "iat": now, "exp": now + TOKEN_LIFETIME, "aud": "appstoreconnect-v1"}
    signing_input = (b64url(json.dumps(header, separators=(",", ":")).encode()) + "." +
                     b64url(json.dumps(claims, separators=(",", ":")).encode()))
    signature = sign_es256(signing_input.encode("ascii"), key_path)
    return signing_input + "." + b64url(signature)


# --- The API ---------------------------------------------------------------------

class Client:
    def __init__(self, dry_run=True):
        self.dry_run = dry_run
        self._token = None
        self._token_made = 0
        self._creds = None

    def token(self):
        if self._token is None or time.time() - self._token_made > TOKEN_LIFETIME - 60:
            self._creds = self._creds or credentials()
            self._token = make_token(*self._creds)
            self._token_made = time.time()
        return self._token

    def request(self, method, path, body=None, params=None):
        url = API + path
        if params:
            url += "?" + urllib.parse.urlencode(params, safe="[],")
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": "Bearer " + self.token(),
            "Content-Type": "application/json",
        })
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                raw = resp.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            raise Fail(f"{method} {path}: HTTP {e.code}: {api_errors(e.read())}") from None
        except urllib.error.URLError as e:
            raise Fail(f"{method} {path}: {e.reason}") from None

    def get(self, path, **params):
        return self.request("GET", path, params=params or None)

    def get_all(self, path, **params):
        """Every page of a list."""
        out = self.get(path, **params)
        data = list(out.get("data", []))
        nxt = out.get("links", {}).get("next")
        while nxt:
            out = self.request("GET", nxt[len(API):])
            data += out.get("data", [])
            nxt = out.get("links", {}).get("next")
        return data

    def write(self, method, path, body=None):
        """A change: printed always, sent only when not a dry run."""
        print(f"  {method} {path}")
        if body is not None:
            print("  " + json.dumps(body, indent=2, ensure_ascii=False).replace("\n", "\n  "))
        if self.dry_run:
            return None
        return self.request(method, path, body)


def api_errors(raw):
    try:
        errors = json.loads(raw).get("errors", [])
        return "; ".join(f"{e.get('title', '')}: {e.get('detail', '')}".strip(": ") for e in errors) or raw[:300]
    except ValueError:
        return raw[:300].decode("utf-8", "replace") if isinstance(raw, bytes) else str(raw)[:300]


# --- Lookups ---------------------------------------------------------------------

def find_app(client):
    apps = client.get("/v1/apps", **{"filter[bundleId]": BUNDLE_ID, "fields[apps]": "name,bundleId,sku"})["data"]
    if not apps:
        raise Fail(f"no app with bundle id {BUNDLE_ID} in this App Store Connect account")
    return apps[0]


def app_versions(client, app_id, limit=10):
    return client.get(f"/v1/apps/{app_id}/appStoreVersions", **{
        "filter[platform]": "IOS", "limit": str(limit),
        "fields[appStoreVersions]": "versionString,appVersionState,appStoreState,releaseType,createdDate,build",
        "include": "build",
    })


def find_version(client, app_id, version_string):
    out = client.get(f"/v1/apps/{app_id}/appStoreVersions", **{
        "filter[platform]": "IOS", "filter[versionString]": version_string, "include": "build"})
    if not out["data"]:
        raise Fail(f"no App Store version {version_string}; create it with `asc create-version {version_string}`")
    return out["data"][0], out.get("included", [])


def find_build(client, app_id, build_number, version_string=None):
    params = {"filter[app]": app_id, "filter[version]": str(build_number), "sort": "-uploadedDate",
              "include": "preReleaseVersion",
              "fields[builds]": "version,processingState,uploadedDate,expired,preReleaseVersion",
              "fields[preReleaseVersions]": "version"}
    if version_string:
        params["filter[preReleaseVersion.version]"] = version_string
    out = client.get("/v1/builds", **params)
    if not out["data"]:
        raise Fail(f"no build {build_number}" + (f" of {version_string}" if version_string else "") +
                   " in App Store Connect (still uploading? `asc builds` lists what has arrived)")
    return out["data"][0]


def state_of(version):
    a = version["attributes"]
    return a.get("appVersionState") or a.get("appStoreState") or "?"


# --- The project's version numbers ---------------------------------------------------

def app_config_blocks(text):
    """(start, end) of every XCBuildConfiguration block of what ships: the
    app and all it carries (the widgets, the watch app), whose bundle ids
    are the app's own or one under it, not the tests'. App Store Connect
    refuses a build whose parts are of different versions."""
    blocks = []
    for m in re.finditer(r"\n\t\t[0-9A-F]{24} /\* \w+ \*/ = \{\n\t\t\tisa = XCBuildConfiguration;.*?\n\t\t\};",
                         text, re.S):
        if re.search(r"PRODUCT_BUNDLE_IDENTIFIER = " + re.escape(BUNDLE_ID) + r"(\.[\w.-]+)?;", m.group(0)):
            blocks.append((m.start(), m.end()))
    return blocks


def project_versions(text=None):
    text = PBXPROJ.read_text() if text is None else text
    found = set()
    for start, end in app_config_blocks(text):
        block = text[start:end]
        mv = re.search(r"MARKETING_VERSION = ([^;]+);", block)
        bn = re.search(r"CURRENT_PROJECT_VERSION = ([^;]+);", block)
        found.add((mv.group(1) if mv else None, bn.group(1) if bn else None))
    if len(found) != 1:
        raise Fail(f"the shipped targets' configurations disagree on their version: {sorted(found)}")
    return found.pop()


def bumped(text, version=None, build=None):
    out, last = [], 0
    for start, end in app_config_blocks(text):
        block = text[start:end]
        if version:
            block = re.sub(r"MARKETING_VERSION = [^;]+;", f"MARKETING_VERSION = {version};", block)
        if build:
            block = re.sub(r"CURRENT_PROJECT_VERSION = [^;]+;", f"CURRENT_PROJECT_VERSION = {build};", block)
        out += [text[last:start], block]
        last = end
    out.append(text[last:])
    return "".join(out)


# --- Commands ------------------------------------------------------------------------

def cmd_setup(args):
    print(f"config dir: {CONFIG_DIR}")
    key_id, issuer, key_path = credentials()
    print(f"key id:     {key_id}")
    print(f"issuer id:  {issuer[:8]}…")
    print(f"key file:   {key_path}")
    mode = key_path.stat().st_mode & 0o777
    if mode & 0o077:
        print(f"warning: the key file is readable by others (mode {mode:o}); run: chmod 600 '{key_path}'")
    make_token(key_id, issuer, key_path)
    print("token:      signed (not shown)")
    app = find_app(Client())
    print(f"app:        {app['attributes']['name']} ({BUNDLE_ID}), id {app['id']}")
    print("setup: ok")


def cmd_status(args):
    client = Client()
    version, build = project_versions()
    print(f"project:   {version} ({build})   [app.xcodeproj]")
    app = find_app(client)
    print(f"app:       {app['attributes']['name']} ({BUNDLE_ID}), id {app['id']}")
    out = app_versions(client, app["id"], limit=5)
    builds_by_id = {b["id"]: b for b in out.get("included", []) if b["type"] == "builds"}
    print("versions:")
    for v in out["data"]:
        rel = (v.get("relationships", {}).get("build", {}) or {}).get("data")
        b = builds_by_id.get(rel["id"]) if rel else None
        attached = f"build {b['attributes']['version']}" if b else "no build"
        print(f"  {v['attributes']['versionString']:8} {state_of(v):28} {attached}")
    cmd_builds(argparse.Namespace(limit=5, version=None), client, app)
    _, actions = versioning_report(client)
    print("versioning:" + ("" if actions else " up to date"))
    for a in actions:
        print(f"  - {a}")


def cmd_versions(args):
    client = Client()
    app = find_app(client)
    for v in app_versions(client, app["id"], limit=args.limit)["data"]:
        a = v["attributes"]
        print(f"{a['versionString']:8} {state_of(v):28} {a.get('releaseType') or '':10} {a.get('createdDate', '')[:10]}")


def cmd_builds(args, client=None, app=None):
    client = client or Client()
    app = app or find_app(client)
    params = {"filter[app]": app["id"], "sort": "-uploadedDate", "limit": str(args.limit),
              "include": "preReleaseVersion",
              "fields[builds]": "version,processingState,uploadedDate,expired,preReleaseVersion",
              "fields[preReleaseVersions]": "version"}
    if args.version:
        params["filter[preReleaseVersion.version]"] = args.version
    out = client.get("/v1/builds", **params)
    pre = {p["id"]: p["attributes"]["version"] for p in out.get("included", [])}
    print("builds:")
    if not out["data"]:
        print("  (none)")
    for b in out["data"]:
        a = b["attributes"]
        rel = b.get("relationships", {}).get("preReleaseVersion", {}).get("data")
        ver = pre.get(rel["id"], "?") if rel else "?"
        print(f"  {ver:8} ({a['version']:>4})  {a['processingState']:10} uploaded {a.get('uploadedDate', '')[:16]}"
              + ("  EXPIRED" if a.get("expired") else ""))


def cmd_groups(args):
    client = Client()
    app = find_app(client)
    for g in client.get_all(f"/v1/apps/{app['id']}/betaGroups", **{"fields[betaGroups]": "name,isInternalGroup"}):
        kind = "internal" if g["attributes"].get("isInternalGroup") else "external"
        print(f"{g['attributes']['name']:30} {kind:9} id {g['id']}")


def cmd_bump(args):
    text = PBXPROJ.read_text()
    old_version, old_build = project_versions(text)
    build = args.build
    if args.next_build:
        if not old_build or not old_build.isdigit():
            raise Fail(f"CURRENT_PROJECT_VERSION is {old_build!r}; give --build N")
        highest = highest_uploaded_build()
        build = str(max(int(old_build), highest or 0) + 1)
        if highest is not None:
            print(f"highest build in App Store Connect: {highest}; project: {old_build}")
        else:
            print("App Store Connect not reachable or not configured; counting from the project alone")
    if not args.version and not build:
        raise Fail("give --version X.Y, --build N or --next-build")
    if args.version and not re.fullmatch(r"\d+(\.\d+){0,2}", args.version):
        raise Fail(f"{args.version!r} is not a version (X, X.Y or X.Y.Z)")
    new = bumped(text, args.version, build)
    if new == text:
        print("nothing to change")
        return
    diff = difflib.unified_diff(text.splitlines(), new.splitlines(), "a/app.xcodeproj/project.pbxproj",
                                "b/app.xcodeproj/project.pbxproj", lineterm="", n=0)
    print("\n".join(diff))
    print(f"{old_version} ({old_build}) -> {args.version or old_version} ({build or old_build})")
    if args.version and args.version != old_version:
        print("note: the in-app What's New sheet shows notes only for a version WhatsNewRelease.all lists "
              "(app/Views/WhatsNew); the App Store's What's New text is set separately with `asc whats-new`.")
    if not args.confirm:
        print("dry run: add --confirm to write project.pbxproj")
        return
    PBXPROJ.write_text(new)
    print("wrote app.xcodeproj/project.pbxproj")


def highest_uploaded_build():
    """The highest build number App Store Connect holds for the app, or
    None when it cannot be asked. Xcode's own uploads renumber builds, so
    the project's CURRENT_PROJECT_VERSION can trail far behind."""
    try:
        client = Client()
        app = find_app(client)
        out = client.get("/v1/builds", **{"filter[app]": app["id"], "sort": "-uploadedDate", "limit": "50",
                                          "fields[builds]": "version"})
    except Fail:
        return None
    numbers = [int(b["attributes"]["version"]) for b in out["data"] if b["attributes"]["version"].isdigit()]
    return max(numbers) if numbers else None


def version_tuple(v):
    return tuple(int(x) for x in re.findall(r"\d+", v or ""))


LIVE_STATES = {"READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "PROCESSING_FOR_DISTRIBUTION",
               "PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE"}


def versioning_report(client=None):
    """What the project's version and build need, against App Store
    Connect, the changelog and the in-app What's New. Returns (lines,
    actions): actions are the things to do before the next upload."""
    version, build = project_versions()
    lines, actions = [f"project:        {version} ({build})"], []
    client = client or Client()
    app = find_app(client)
    versions = app_versions(client, app["id"], limit=20)["data"]
    live = [v["attributes"]["versionString"] for v in versions if state_of(v) in LIVE_STATES]
    newest_live = max(live, key=version_tuple) if live else None
    lines.append(f"live on store:  {newest_live or 'none'}")
    if newest_live and version_tuple(version) <= version_tuple(newest_live):
        actions.append(f"the project's version {version} is not past the live {newest_live}: "
                       f"`asc bump --version X.Y --confirm` before the next release")
    here = next((v for v in versions if v["attributes"]["versionString"] == version), None)
    lines.append(f"ASC version:    {version} " + (f"exists ({state_of(here)})" if here else
                                                  "not created yet (`asc create-version`)"))
    highest = highest_uploaded_build()
    lines.append(f"highest build:  {highest if highest is not None else '?'} in App Store Connect")
    if highest is not None and build.isdigit() and int(build) <= highest:
        actions.append(f"build {build} is not past App Store Connect's {highest}: "
                       f"`asc bump --next-build --confirm` (gives {highest + 1})")
    changelog = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8") if (ROOT / "CHANGELOG.md").exists() else ""
    if re.search(r"^## " + re.escape(version) + r"\b", changelog, re.M):
        lines.append(f"CHANGELOG.md:   has a {version} section")
    else:
        actions.append(f"CHANGELOG.md has no `## {version}` section")
    whats_new = "\n".join(f.read_text(encoding="utf-8") for f in (ROOT / "app" / "Views" / "WhatsNew").glob("*.swift"))
    if re.search(r'WhatsNewRelease\(version:\s*"' + re.escape(version) + '"', whats_new):
        lines.append(f"in-app notes:   WhatsNewRelease {version} exists")
    else:
        lines.append(f"in-app notes:   none for {version} (fine for a point release; the sheet stays quiet)")
    return lines, actions


def cmd_versioning(args):
    lines, actions = versioning_report()
    print("\n".join(lines))
    if actions:
        print("to do before the next upload:")
        for a in actions:
            print(f"  - {a}")
    else:
        print("versioning: up to date")
    return 1 if actions and args.strict else 0


def require_fresh_build():
    """archive and upload refuse a build number App Store Connect already
    has, which it would reject only after the whole upload."""
    _, build = project_versions()
    highest = highest_uploaded_build()
    if highest is not None and build.isdigit() and int(build) <= highest:
        raise Fail(f"build {build} is not past App Store Connect's highest ({highest}); "
                   f"run `asc bump --next-build --confirm` first")


def auth_flags():
    key_id, issuer, key_path = credentials()
    return ["-allowProvisioningUpdates", "-authenticationKeyPath", str(key_path),
            "-authenticationKeyID", key_id, "-authenticationKeyIssuerID", issuer]


def shown(cmd):
    out, skip = [], False
    for part in cmd:
        if skip:
            out.append("<redacted>")
            skip = False
            continue
        out.append(part)
        skip = part in ("-authenticationKeyIssuerID",)
    return " ".join(out)


def archive_path(version, build):
    return ARCHIVES / f"LumenViae-{version}-{build}.xcarchive"


def cmd_archive(args):
    require_fresh_build()
    version, build = project_versions()
    path = archive_path(version, build)
    cmd = ["xcodebuild", "archive", "-project", str(ROOT / "app.xcodeproj"), "-scheme", "app",
           "-configuration", "Release", "-destination", "generic/platform=iOS",
           "-archivePath", str(path)] + auth_flags()
    print(f"archive {version} ({build}) -> {path.relative_to(ROOT)}")
    print("+ " + shown(cmd))
    if not args.confirm:
        print("dry run: add --confirm to archive (it may create signing assets in the developer account)")
        return
    ARCHIVES.mkdir(parents=True, exist_ok=True)
    log = ARCHIVES / f"archive-{version}-{build}.log"
    with open(log, "w") as fh:
        rc = subprocess.run(cmd, stdout=fh, stderr=subprocess.STDOUT).returncode
    if rc != 0:
        tail = log.read_text().splitlines()[-25:]
        raise Fail("archive failed; last lines of " + str(log.relative_to(ROOT)) + ":\n" + "\n".join(tail))
    print(f"archived; log at {log.relative_to(ROOT)}")


def cmd_upload(args):
    require_fresh_build()
    version, build = project_versions()
    path = archive_path(version, build)
    if not path.exists() and args.confirm:
        raise Fail(f"no archive at {path.relative_to(ROOT)}; run `asc archive --confirm` first")
    options = {
        "method": "app-store-connect", "destination": "upload", "teamID": TEAM_ID,
        "signingStyle": "automatic", "uploadSymbols": True, "manageAppVersionAndBuildNumber": False,
    }
    with tempfile.TemporaryDirectory(prefix="asc-export-") as tmp:
        plist = pathlib.Path(tmp) / "ExportOptions.plist"
        plist.write_text(to_plist(options))
        cmd = ["xcodebuild", "-exportArchive", "-archivePath", str(path),
               "-exportOptionsPlist", str(plist), "-exportPath", str(pathlib.Path(tmp) / "export")] + auth_flags()
        print(f"upload {version} ({build}) to App Store Connect, export options {json.dumps(options)}")
        print("+ " + shown(cmd))
        if not args.confirm:
            print("dry run: add --confirm to upload")
            return
        log = ARCHIVES / f"upload-{version}-{build}.log"
        with open(log, "w") as fh:
            rc = subprocess.run(cmd, stdout=fh, stderr=subprocess.STDOUT).returncode
    if rc != 0:
        tail = log.read_text().splitlines()[-25:]
        raise Fail("upload failed; last lines of " + str(log.relative_to(ROOT)) + ":\n" + "\n".join(tail))
    print(f"uploaded; App Store Connect takes some minutes to process it (`asc builds`). Log: {log.relative_to(ROOT)}")


def to_plist(d):
    def value(v):
        if isinstance(v, bool):
            return "<true/>" if v else "<false/>"
        return f"<string>{v}</string>"
    body = "".join(f"\t<key>{k}</key>\n\t{value(v)}\n" for k, v in d.items())
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n'
            f'<plist version="1.0">\n<dict>\n{body}</dict>\n</plist>\n')


def cmd_create_version(args):
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    print(f"create App Store version {args.version} ({args.release_type}):")
    client.write("POST", "/v1/appStoreVersions", {"data": {
        "type": "appStoreVersions",
        "attributes": {"platform": "IOS", "versionString": args.version, "releaseType": args.release_type},
        "relationships": {"app": {"data": {"type": "apps", "id": app["id"]}}},
    }})
    done(client)


def read_text_arg(args):
    if args.file:
        return pathlib.Path(args.file).read_text(encoding="utf-8").strip()
    if args.text:
        return args.text.strip()
    raise Fail("give --text '...' or --file notes.txt")


NOTES_LINES = 4
NOTES_LINE_LENGTH = 80


def notes_shape(text):
    """What makes App Store notes longer than they should be: one headline,
    then at most four short lines. Advice, never a refusal."""
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    warnings = []
    if len(lines) > NOTES_LINES + 1:
        warnings.append(f"{len(lines) - 1} lines under the headline; keep it to {NOTES_LINES}")
    warnings += [f"{len(line)} characters, over {NOTES_LINE_LENGTH}: {line}"
                 for line in lines if len(line) > NOTES_LINE_LENGTH]
    return warnings


def cmd_whats_new(args):
    client = Client(dry_run=not args.confirm)
    text = read_text_arg(args)
    if len(text) > 4000:
        raise Fail(f"What's New is {len(text)} characters; App Store Connect allows 4000")
    for warning in notes_shape(text):
        print(f"note: {warning}")
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    locs = client.get(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations")["data"]
    loc = next((l for l in locs if l["attributes"]["locale"] == args.locale), None)
    if not loc:
        raise Fail(f"version {args.version} has no {args.locale} localization (has: "
                   + ", ".join(l["attributes"]["locale"] for l in locs) + ")")
    current = loc["attributes"].get("whatsNew") or ""
    print(f"What's New for {args.version} ({args.locale}), now:\n  " + (current.replace("\n", "\n  ") or "(empty)"))
    print("set to:")
    client.write("PATCH", f"/v1/appStoreVersionLocalizations/{loc['id']}", {"data": {
        "type": "appStoreVersionLocalizations", "id": loc["id"], "attributes": {"whatsNew": text}}})
    done(client)


def cmd_attach_build(args):
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    build = find_build(client, app["id"], args.build, args.version)
    state = build["attributes"]["processingState"]
    if state != "VALID":
        raise Fail(f"build {args.build} is {state}, not VALID yet; wait for processing (`asc builds`)")
    print(f"attach build {args.build} to version {args.version}:")
    client.write("PATCH", f"/v1/appStoreVersions/{version['id']}/relationships/build",
                 {"data": {"type": "builds", "id": build["id"]}})
    done(client)


def cmd_testflight(args):
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    build = find_build(client, app["id"], args.build, args.version)
    groups = client.get_all(f"/v1/apps/{app['id']}/betaGroups", **{"fields[betaGroups]": "name,isInternalGroup"})
    group = next((g for g in groups if g["attributes"]["name"].lower() == args.group.lower()), None)
    if not group:
        raise Fail(f"no TestFlight group {args.group!r}; groups: " + ", ".join(g["attributes"]["name"] for g in groups))
    if args.notes or args.notes_file:
        notes = pathlib.Path(args.notes_file).read_text("utf-8").strip() if args.notes_file else args.notes.strip()
        locs = client.get(f"/v1/builds/{build['id']}/betaBuildLocalizations")["data"]
        loc = next((l for l in locs if l["attributes"]["locale"] == args.locale), None)
        print(f"What to Test ({args.locale}):")
        if loc:
            client.write("PATCH", f"/v1/betaBuildLocalizations/{loc['id']}", {"data": {
                "type": "betaBuildLocalizations", "id": loc["id"], "attributes": {"whatsNew": notes}}})
        else:
            client.write("POST", "/v1/betaBuildLocalizations", {"data": {
                "type": "betaBuildLocalizations", "attributes": {"locale": args.locale, "whatsNew": notes},
                "relationships": {"build": {"data": {"type": "builds", "id": build["id"]}}}}})
    print(f"add build {args.build} to the group {group['attributes']['name']}:")
    client.write("POST", f"/v1/betaGroups/{group['id']}/relationships/builds",
                 {"data": [{"type": "builds", "id": build["id"]}]})
    done(client)


def cmd_submit(args):
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, included = find_version(client, app["id"], args.version)
    rel = (version.get("relationships", {}).get("build", {}) or {}).get("data")
    if not rel:
        raise Fail(f"version {args.version} has no build attached; `asc attach-build {args.version} N` first")
    build = next((b for b in included if b["type"] == "builds" and b["id"] == rel["id"]), None)
    locs = client.get(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations")["data"]
    missing = [l["attributes"]["locale"] for l in locs if not (l["attributes"].get("whatsNew") or "").strip()]
    if missing and not args.allow_empty_notes:
        raise Fail("What's New is empty for " + ", ".join(missing) +
                   " (`asc whats-new`), or pass --allow-empty-notes for a first release")
    print(f"submit {args.version} (build {build['attributes']['version'] if build else '?'}, "
          f"now {state_of(version)}) for App Review:")
    open_subs = client.get("/v1/reviewSubmissions", **{
        "filter[app]": app["id"], "filter[platform]": "IOS",
        "filter[state]": "READY_FOR_REVIEW"})["data"]
    if open_subs:
        sub_id = open_subs[0]["id"]
        print(f"  (reusing the open review submission {sub_id})")
    else:
        made = client.write("POST", "/v1/reviewSubmissions", {"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": app["id"]}}}}})
        sub_id = made["data"]["id"] if made else "<new submission>"
    client.write("POST", "/v1/reviewSubmissionItems", {"data": {
        "type": "reviewSubmissionItems",
        "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub_id}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": version["id"]}}}}})
    client.write("PATCH", f"/v1/reviewSubmissions/{sub_id}", {"data": {
        "type": "reviewSubmissions", "id": sub_id, "attributes": {"submitted": True}}})
    if client.dry_run:
        print("dry run. A Claude session must ask Abraham in chat, and have his yes for this version, "
              "before running this again with --confirm.")
    else:
        print("submitted for review")


def done(client):
    print("dry run: nothing was sent; add --confirm to send" if client.dry_run else "done")


# --- The store listing -------------------------------------------------------------------

DESCRIPTION_LIMIT = 4000
KEYWORDS_LIMIT = 100
PROMO_LIMIT = 170
SCREENSHOTS_PER_SET = 10
# The pixel sizes App Store Connect takes for each display type this app uses (portrait)
SCREENSHOT_SIZES = {
    "APP_IPHONE_67": {(1290, 2796), (1320, 2868)},
    "APP_IPHONE_65": {(1242, 2688), (1284, 2778)},
    "APP_IPHONE_61": {(1179, 2556), (1206, 2622)},
    "APP_IPHONE_55": {(1242, 2208)},
    "APP_WATCH_SERIES_10": {(416, 496)},
}
UPLOAD_POLL_SECONDS = 3
UPLOAD_TIMEOUT_SECONDS = 300


def version_localization(client, version_id, locale):
    locs = client.get(f"/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations")["data"]
    loc = next((l for l in locs if l["attributes"]["locale"] == locale), None)
    if not loc:
        raise Fail(f"the version has no {locale} localization (has: "
                   + ", ".join(l["attributes"]["locale"] for l in locs) + ")")
    return loc


def screenshot_sets(client, loc_id):
    return client.get_all(f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets",
                          **{"fields[appScreenshotSets]": "screenshotDisplayType"})


def set_screenshots(client, set_id):
    return client.get_all(f"/v1/appScreenshotSets/{set_id}/appScreenshots",
                          **{"fields[appScreenshots]": "fileName,fileSize,imageAsset,assetDeliveryState"})


def cmd_listing(args):
    client = Client()
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    loc = version_localization(client, version["id"], args.locale)
    a = loc["attributes"]
    print(f"{app['attributes']['name']} {args.version} ({state_of(version)}), {args.locale}")
    for label, key, limit in (("description", "description", DESCRIPTION_LIMIT),
                              ("keywords", "keywords", KEYWORDS_LIMIT),
                              ("promotional text", "promotionalText", PROMO_LIMIT),
                              ("what's new", "whatsNew", DESCRIPTION_LIMIT)):
        text = a.get(key) or ""
        print(f"\n{label} ({len(text)}/{limit}):")
        print("  " + (text.replace("\n", "\n  ") if text else "(empty)"))
    print(f"\nsupport URL:   {a.get('supportUrl') or '(none)'}")
    print(f"marketing URL: {a.get('marketingUrl') or '(none)'}")
    print("\nscreenshots:")
    sets = screenshot_sets(client, loc["id"])
    if not sets:
        print("  (none)")
    for s in sets:
        shots = set_screenshots(client, s["id"])
        print(f"  {s['attributes']['screenshotDisplayType']}: {len(shots)}")
        for shot in shots:
            sa = shot["attributes"]
            size = sa.get("imageAsset") or {}
            state = (sa.get("assetDeliveryState") or {}).get("state", "?")
            print(f"    {sa.get('fileName')}  {size.get('width', '?')}x{size.get('height', '?')}  {state}")


def check_listing_text(description=None, keywords=None, promo=None):
    """Apple's limits, checked here rather than after the PATCH is refused."""
    if description is not None and len(description) > DESCRIPTION_LIMIT:
        raise Fail(f"the description is {len(description)} characters; App Store Connect allows {DESCRIPTION_LIMIT}")
    if keywords is not None:
        if len(keywords) > KEYWORDS_LIMIT:
            raise Fail(f"the keywords are {len(keywords)} characters; App Store Connect allows {KEYWORDS_LIMIT}")
        if ", " in keywords:
            raise Fail("keywords are comma separated with no spaces after the commas (each space counts)")
    if promo is not None and len(promo) > PROMO_LIMIT:
        raise Fail(f"the promotional text is {len(promo)} characters; App Store Connect allows {PROMO_LIMIT}")


def file_or_text(path, text):
    if path:
        return pathlib.Path(path).read_text(encoding="utf-8").strip()
    return text.strip() if text is not None else None


def cmd_set_listing(args):
    description = file_or_text(args.description_file, args.description)
    keywords = file_or_text(args.keywords_file, args.keywords)
    promo = file_or_text(args.promo_file, args.promo_text)
    if description is None and keywords is None and promo is None:
        raise Fail("give at least one of --description(-file), --keywords(-file), --promo-text/--promo-file")
    check_listing_text(description, keywords, promo)
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    loc = version_localization(client, version["id"], args.locale)
    attributes = {}
    for key, new in (("description", description), ("keywords", keywords), ("promotionalText", promo)):
        if new is None:
            continue
        old = loc["attributes"].get(key) or ""
        if old == new:
            print(f"{key}: unchanged")
            continue
        attributes[key] = new
        print(f"{key}: {len(old)} -> {len(new)} characters")
        diff = difflib.unified_diff(old.splitlines(), new.splitlines(), "now", "new", lineterm="", n=0)
        print("  " + "\n  ".join(list(diff)[2:]))
    if not attributes:
        print("nothing to change")
        return
    editable = state_of(version) in EDITABLE_STATES
    if not editable and set(attributes) - {"promotionalText"}:
        print(f"note: {args.version} is {state_of(version)}; App Store Connect takes a new description or "
              f"keywords only while the version is editable (`asc cancel-review {args.version}` first)")
    print(f"set the {args.version} listing ({args.locale}):")
    client.write("PATCH", f"/v1/appStoreVersionLocalizations/{loc['id']}", {"data": {
        "type": "appStoreVersionLocalizations", "id": loc["id"], "attributes": attributes}})
    done(client)


EDITABLE_STATES = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED",
                   "INVALID_BINARY"}


def png_info(path):
    """(width, height, has_alpha) read from a PNG's header."""
    with open(path, "rb") as fh:
        head = fh.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n" or head[12:16] != b"IHDR":
        raise Fail(f"{path} is not a PNG")
    width, height = int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")
    color_type = head[25]
    return width, height, color_type in (4, 6)


def screenshot_files(directory, display_type):
    """The PNGs in a directory, in file-name order, checked against what
    App Store Connect takes: the size of the display type, no alpha, at
    most ten."""
    files = sorted(p for p in pathlib.Path(directory).iterdir() if p.suffix.lower() == ".png")
    if not files:
        raise Fail(f"no .png files in {directory}")
    if len(files) > SCREENSHOTS_PER_SET:
        raise Fail(f"{len(files)} screenshots; a set holds at most {SCREENSHOTS_PER_SET}")
    sizes = SCREENSHOT_SIZES.get(display_type)
    for f in files:
        w, h, alpha = png_info(f)
        if sizes and (w, h) not in sizes:
            raise Fail(f"{f.name} is {w}x{h}; {display_type} takes "
                       + " or ".join(f"{a}x{b}" for a, b in sorted(sizes)))
        if alpha:
            raise Fail(f"{f.name} has an alpha channel; App Store Connect refuses transparent screenshots")
    return files


def md5_of(path):
    return hashlib.md5(pathlib.Path(path).read_bytes()).hexdigest()


def put_parts(path, operations):
    """Each part of the file to the URL Apple gave for it. These go to
    Apple's asset store, not the API, and carry no token."""
    data = pathlib.Path(path).read_bytes()
    for op in operations:
        chunk = data[op["offset"]:op["offset"] + op["length"]]
        headers = {h["name"]: h["value"] for h in op.get("requestHeaders") or []}
        req = urllib.request.Request(op["url"], data=chunk, method=op.get("method", "PUT"), headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=120):
                pass
        except urllib.error.HTTPError as e:
            raise Fail(f"uploading {pathlib.Path(path).name} (bytes {op['offset']}+{op['length']}): "
                       f"HTTP {e.code}") from None
        except urllib.error.URLError as e:
            raise Fail(f"uploading {pathlib.Path(path).name}: {e.reason}") from None


def wait_until_complete(client, shot_ids, sleep=time.sleep, poll=UPLOAD_POLL_SECONDS,
                        timeout=UPLOAD_TIMEOUT_SECONDS):
    """Until Apple has processed every new screenshot. A FAILED one stops it."""
    waiting, waited = list(shot_ids), 0
    while waiting:
        still = []
        for sid in waiting:
            a = client.get(f"/v1/appScreenshots/{sid}", **{"fields[appScreenshots]": "fileName,assetDeliveryState"})
            a = a["data"]["attributes"]
            delivery = a.get("assetDeliveryState") or {}
            state = delivery.get("state")
            if state == "COMPLETE":
                print(f"  {a.get('fileName')}: COMPLETE")
            elif state == "FAILED":
                errors = "; ".join(e.get("description") or e.get("code", "") for e in delivery.get("errors") or [])
                raise Fail(f"Apple could not process {a.get('fileName')}: {errors or 'FAILED'}")
            else:
                still.append(sid)
        waiting = still
        if waiting:
            if waited >= timeout:
                raise Fail(f"{len(waiting)} screenshot(s) still processing after {timeout}s. "
                           "Check `asc listing`.")
            sleep(poll)
            waited += poll


def cmd_screenshots(args):
    files = screenshot_files(args.dir, args.display_type)
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    if state_of(version) not in EDITABLE_STATES:
        print(f"note: {args.version} is {state_of(version)}; App Store Connect changes screenshots only while "
              f"the version is editable (`asc cancel-review {args.version}` first)")
    loc = version_localization(client, version["id"], args.locale)
    existing = next((s for s in screenshot_sets(client, loc["id"])
                     if s["attributes"]["screenshotDisplayType"] == args.display_type), None)
    old = set_screenshots(client, existing["id"]) if existing else []
    print(f"{args.display_type} for {args.version} ({args.locale}): {len(old)} now, {len(files)} new")
    for f in files:
        w, h, _ = png_info(f)
        print(f"  {f.name}  {w}x{h}  {f.stat().st_size} bytes")

    if existing:
        set_id = existing["id"]
    else:
        print("create the screenshot set:")
        made = client.write("POST", "/v1/appScreenshotSets", {"data": {
            "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": args.display_type},
            "relationships": {"appStoreVersionLocalization": {
                "data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}}}})
        set_id = made["data"]["id"] if made else "<new set>"

    def delete_old():
        for shot in old:
            print(f"  ({shot['attributes'].get('fileName')})")
            client.write("DELETE", f"/v1/appScreenshots/{shot['id']}")

    # A set holds at most ten. When the old and the new together would be
    # more, the old go first and the set stands empty until the new are in;
    # otherwise the old stay until every new one is processed.
    old_first = len(old) + len(files) > SCREENSHOTS_PER_SET
    if old and old_first:
        print(f"the old and the new are {len(old) + len(files)}, more than a set holds "
              f"({SCREENSHOTS_PER_SET}), so delete the old screenshots first:")
        delete_old()

    new_ids = []
    try:
        for f in files:
            print(f"reserve {f.name}:")
            made = client.write("POST", "/v1/appScreenshots", {"data": {
                "type": "appScreenshots", "attributes": {"fileName": f.name, "fileSize": f.stat().st_size},
                "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}}}})
            sid = made["data"]["id"] if made else f"<{f.name}>"
            new_ids.append(sid)
            operations = (made["data"]["attributes"].get("uploadOperations") or []) if made else []
            print(f"  PUT {len(operations) or 'each'} part(s) to the upload URLs Apple returns")
            if not client.dry_run:
                put_parts(f, operations)
            client.write("PATCH", f"/v1/appScreenshots/{sid}", {"data": {
                "type": "appScreenshots", "id": sid,
                "attributes": {"uploaded": True, "sourceFileChecksum": md5_of(f)}}})

        print("wait for Apple to process them (assetDeliveryState COMPLETE)")
        if not client.dry_run:
            wait_until_complete(client, new_ids)
    except Fail:
        if new_ids and not client.dry_run:
            print("the upload failed; delete the new screenshots added so far:", file=sys.stderr)
            for sid in new_ids:
                try:
                    client.write("DELETE", f"/v1/appScreenshots/{sid}")
                except Fail as e:
                    print(f"  could not delete {sid}: {e}", file=sys.stderr)
        if old_first and old:
            print("the old screenshots were already deleted; the set is empty until this is run again",
                  file=sys.stderr)
        raise

    if old and not old_first:
        print("then delete the old screenshots:")
        delete_old()
    print("and put the new ones in file-name order:")
    client.write("PATCH", f"/v1/appScreenshotSets/{set_id}/relationships/appScreenshots",
                 {"data": [{"type": "appScreenshots", "id": sid} for sid in new_ids]})
    done(client)


# The app preview (the old set-based resources, as the screenshots use) and
# the creative assets of iOS 27: the product page header and the search
# results asset, which exist only in the App Asset Library.

VIDEO_MIME = {".mp4": "video/mp4", ".m4v": "video/x-m4v", ".mov": "video/quicktime"}
IMAGE_EXT = {".png", ".jpg", ".jpeg"}
CREATIVE_PLACEMENTS = {"header": "PRODUCT_PAGE_HEADER_ASSET", "search": "APP_STORE_SEARCH_RESULTS_ASSET"}


def media_file(path, kinds):
    f = pathlib.Path(path)
    if not f.is_file():
        raise Fail(f"{f} is not a file")
    if f.suffix.lower() not in kinds:
        raise Fail(f"{f.name}: expected one of {', '.join(sorted(kinds))}")
    return f


def poll_until(read, what, sleep=time.sleep, poll=UPLOAD_POLL_SECONDS, timeout=UPLOAD_TIMEOUT_SECONDS):
    """read() returns (state, detail); COMPLETE-like states end it, FAILED stops it."""
    waited = 0
    while True:
        state, detail = read()
        if state in ("COMPLETE", "PREPARE_FOR_SUBMISSION", "APPROVED"):
            print(f"  {what}: {state}")
            return
        if state == "FAILED":
            raise Fail(f"Apple could not process {what}: {detail or 'FAILED'}")
        if waited >= timeout:
            raise Fail(f"{what} still {state} after {timeout}s")
        sleep(poll)
        waited += poll


def cmd_preview(args):
    f = media_file(args.file, VIDEO_MIME)
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    if state_of(version) not in EDITABLE_STATES:
        print(f"note: {args.version} is {state_of(version)}; a preview changes only while the version is editable")
    loc = version_localization(client, version["id"], args.locale)
    sets = client.get_all(f"/v1/appStoreVersionLocalizations/{loc['id']}/appPreviewSets")
    existing = next((s for s in sets if s["attributes"]["previewType"] == args.preview_type), None)
    old = client.get_all(f"/v1/appPreviewSets/{existing['id']}/appPreviews") if existing else []
    print(f"{args.preview_type} preview for {args.version} ({args.locale}): {len(old)} now, 1 new")
    print(f"  {f.name}  {f.stat().st_size} bytes")
    if existing:
        set_id = existing["id"]
    else:
        print("create the preview set:")
        made = client.write("POST", "/v1/appPreviewSets", {"data": {
            "type": "appPreviewSets", "attributes": {"previewType": args.preview_type},
            "relationships": {"appStoreVersionLocalization": {
                "data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}}}})
        set_id = made["data"]["id"] if made else "<new set>"
    print(f"reserve {f.name}:")
    attributes = {"fileName": f.name, "fileSize": f.stat().st_size, "mimeType": VIDEO_MIME[f.suffix.lower()]}
    if args.poster:
        attributes["previewFrameTimeCode"] = args.poster
    made = client.write("POST", "/v1/appPreviews", {"data": {
        "type": "appPreviews", "attributes": attributes,
        "relationships": {"appPreviewSet": {"data": {"type": "appPreviewSets", "id": set_id}}}}})
    pid = made["data"]["id"] if made else f"<{f.name}>"
    try:
        operations = (made["data"]["attributes"].get("uploadOperations") or []) if made else []
        print(f"  PUT {len(operations) or 'each'} part(s) to the upload URLs Apple returns")
        if not client.dry_run:
            put_parts(f, operations)
        client.write("PATCH", f"/v1/appPreviews/{pid}", {"data": {
            "type": "appPreviews", "id": pid,
            "attributes": {"uploaded": True, "sourceFileChecksum": md5_of(f)}}})
        print("wait for Apple to process it (assetDeliveryState and videoDeliveryState COMPLETE)")
        if not client.dry_run:
            def read():
                a = client.get(f"/v1/appPreviews/{pid}")["data"]["attributes"]
                d = a.get("assetDeliveryState") or {}
                errors = "; ".join(e.get("description") or e.get("code", "") for e in d.get("errors") or [])
                # The file is delivered before Apple has converted the video: wait for both,
                # so the old preview is not deleted while the new one cannot yet be shown.
                v = a.get("videoDeliveryState") or {}
                if d.get("state") == "COMPLETE" and v.get("state") not in (None, "COMPLETE"):
                    errors = "; ".join(e.get("description") or e.get("code", "") for e in v.get("errors") or [])
                    return ("FAILED" if v.get("state") == "FAILED" else v.get("state")), errors
                return d.get("state"), errors
            poll_until(read, f.name)
    except Fail:
        if made and not client.dry_run:
            print("the upload failed; delete the new preview, the old one stays:", file=sys.stderr)
            try:
                client.write("DELETE", f"/v1/appPreviews/{pid}")
            except Fail as e:
                print(f"  could not delete {pid}: {e}", file=sys.stderr)
        raise
    if old:
        print("then delete the old preview(s):")
        for o in old:
            print(f"  ({o['attributes'].get('fileName')})")
            client.write("DELETE", f"/v1/appPreviews/{o['id']}")
    done(client)


def cmd_creative_specs(args):
    """Read-only: what the App Asset Library accepts for the creative placements."""
    client = Client(dry_run=True)
    ref = client.get("/v1/appAssetLibraryRefData")
    data = ref.get("data")
    attrs = (data[0] if isinstance(data, list) else data or {}).get("attributes", ref)
    wanted = set(CREATIVE_PLACEMENTS.values()) | {"APP_PREVIEW"}
    for kind in ("imageSpecs", "videoSpecs"):
        for spec in attrs.get(kind) or []:
            types = set(spec.get("compatiblePlacementTypes") or [])
            if types & wanted or args.all:
                print(kind, json.dumps(spec, sort_keys=True))
    for key in ("placementTypes", "placementProfileGroups", "features"):
        if key in attrs:
            print(key, json.dumps(attrs[key], sort_keys=True)[:6000 if not args.all else None])


def cmd_creative(args):
    chosen = [(slot, media_file(path, set(VIDEO_MIME) | IMAGE_EXT))
              for slot, path in (("header", args.header), ("search", args.search)) if path]
    if not chosen:
        raise Fail("give --header and/or --search")
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    if state_of(version) not in EDITABLE_STATES:
        print(f"note: {args.version} is {state_of(version)}; a placement is made only while the version is editable")
    loc = version_localization(client, version["id"], args.locale)
    library = client.get(f"/v1/apps/{app['id']}/assetLibrary")["data"]["id"]
    for slot, f in chosen:
        placement_type = CREATIVE_PLACEMENTS[slot]
        video = f.suffix.lower() in VIDEO_MIME
        resource = "appAssetLibraryVideos" if video else "appAssetLibraryImages"
        current = client.get_all(f"/v1/appStoreVersionLocalizations/{loc['id']}/placements",
                                 **{"filter[placementType]": placement_type})
        print(f"{placement_type} for {args.version} ({args.locale}): {len(current)} now, 1 new")
        print(f"  {f.name}  {f.stat().st_size} bytes  ({'video' if video else 'image'})")
        print(f"reserve {f.name} in the asset library:")
        made = client.write("POST", f"/v1/{resource}", {"data": {
            "type": resource,
            "attributes": {"fileName": f.name, "fileSize": f.stat().st_size, "category": args.category,
                           "referenceName": f"{f.stem} ({args.locale})"},
            "relationships": {"assetLibrary": {"data": {"type": "appAssetLibraries", "id": library}}}}})
        aid = made["data"]["id"] if made else f"<{f.name}>"
        operations = (made["data"]["attributes"].get("uploadOperations") or []) if made else []
        print(f"  {len(operations) or 'each'} part(s) to the upload URLs Apple returns")
        try:
            if not client.dry_run:
                put_parts(f, operations)
            client.write("PATCH", f"/v1/{resource}/{aid}", {"data": {
                "type": resource, "id": aid, "attributes": {"uploaded": True}}})
            print("wait for Apple to process it (state PREPARE_FOR_SUBMISSION)")
            if not client.dry_run:
                def read():
                    a = client.get(f"/v1/{resource}/{aid}")["data"]["attributes"]
                    return a.get("state"), json.dumps(a.get("stateDetails"))
                poll_until(read, f.name)
            if current:
                print("take the placement there now off the version (its asset stays in the library):")
                for c in current:
                    client.write("DELETE", f"/v1/appAssetLibraryPlacements/{c['id']}")
            print("place it on the version:")
            client.write("POST", "/v1/appAssetLibraryPlacements", {"data": {
                "type": "appAssetLibraryPlacements",
                "attributes": {"placementType": placement_type, "placementGroup": args.group},
                "relationships": {
                    "video" if video else "image": {"data": {"type": resource, "id": aid}},
                    "appStoreVersionLocalization": {
                        "data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}}}})
        except Fail:
            if made and not client.dry_run:
                print(f"it failed; the asset {aid} may be left in the library unplaced "
                      f"(delete it there, or with DELETE /v1/{resource}/{aid})", file=sys.stderr)
            raise
    done(client)


REVIEW_STATES = ("WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES")


def cmd_cancel_review(args):
    client = Client(dry_run=not args.confirm)
    app = find_app(client)
    version, _ = find_version(client, app["id"], args.version)
    subs = client.get("/v1/reviewSubmissions", **{
        "filter[app]": app["id"], "filter[platform]": "IOS", "filter[state]": ",".join(REVIEW_STATES)})["data"]
    match = None
    for sub in subs:
        items = client.get(f"/v1/reviewSubmissions/{sub['id']}/items", include="appStoreVersion")["data"]
        ids = {((i.get("relationships", {}).get("appStoreVersion", {}) or {}).get("data") or {}).get("id")
               for i in items}
        if version["id"] in ids:
            match = sub
            break
    if not match:
        raise Fail(f"{args.version} ({state_of(version)}) is in no review submission waiting or in review")
    print(f"pull {args.version} (now {state_of(version)}) back from App Review, submission {match['id']} "
          f"({match['attributes'].get('state')}):")
    client.write("PATCH", f"/v1/reviewSubmissions/{match['id']}", {"data": {
        "type": "reviewSubmissions", "id": match["id"], "attributes": {"canceled": True}}})
    if not client.dry_run:
        print("canceled; the version becomes editable once App Store Connect has processed it "
              "(`asc versions`). Submitting it again needs Abraham's yes, as always.")
    else:
        done(client)


# --- Entry -----------------------------------------------------------------------------

def main(argv=None):
    parser = argparse.ArgumentParser(prog="asc", description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)

    def command(name, fn, help, writes=False):
        p = sub.add_parser(name, help=help, description=help)
        p.set_defaults(fn=fn)
        if writes:
            p.add_argument("--confirm", action="store_true", help="really do it (default: dry run)")
        return p

    command("setup", cmd_setup, "check the key and config, sign a token, find the app")
    command("status", cmd_status, "the project's version, the App Store versions, the latest builds")
    p = command("versions", cmd_versions, "list App Store versions")
    p.add_argument("--limit", type=int, default=10)
    p = command("builds", cmd_builds, "list uploaded builds and their processing state")
    p.add_argument("--limit", type=int, default=10)
    p.add_argument("--version", help="only builds of this version (e.g. 4.1)")
    command("groups", cmd_groups, "list TestFlight groups")
    p = command("versioning", cmd_versioning,
                "is the project's version and build ready for the next upload? (read-only)")
    p.add_argument("--strict", action="store_true", help="exit 1 when something needs doing")

    p = command("bump", cmd_bump, "set MARKETING_VERSION and/or CURRENT_PROJECT_VERSION for the app target",
                writes=True)
    p.add_argument("--version", help="the marketing version, e.g. 4.1")
    p.add_argument("--build", help="the build number")
    p.add_argument("--next-build", action="store_true",
                   help="one past the highest of the project's build number and App Store Connect's")

    command("archive", cmd_archive, "archive a Release build for the App Store (.build/archives)", writes=True)
    command("upload", cmd_upload, "export the archive and upload it to App Store Connect", writes=True)

    p = command("create-version", cmd_create_version, "create an App Store version", writes=True)
    p.add_argument("version")
    p.add_argument("--release-type", default="AFTER_APPROVAL",
                   choices=["AFTER_APPROVAL", "MANUAL", "SCHEDULED"])

    p = command("whats-new", cmd_whats_new, "set a version's App Store What's New text", writes=True)
    p.add_argument("version")
    p.add_argument("--text")
    p.add_argument("--file")
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("attach-build", cmd_attach_build, "choose the build a version ships", writes=True)
    p.add_argument("version")
    p.add_argument("build")

    p = command("testflight", cmd_testflight, "add a build to a TestFlight group, with What to Test",
                writes=True)
    p.add_argument("build")
    p.add_argument("--group", required=True)
    p.add_argument("--version", help="the build's marketing version, if build numbers repeat")
    p.add_argument("--notes")
    p.add_argument("--notes-file")
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("submit", cmd_submit,
                "submit a version for App Review. A Claude session must ask Abraham in chat first, every time.",
                writes=True)
    p.add_argument("version")
    p.add_argument("--allow-empty-notes", action="store_true")

    p = command("listing", cmd_listing,
                "a version's store listing: description, keywords, promotional text, URLs, screenshots (read-only)")
    p.add_argument("version")
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("set-listing", cmd_set_listing,
                "set a version's description, keywords and/or promotional text", writes=True)
    p.add_argument("version")
    p.add_argument("--description")
    p.add_argument("--description-file")
    p.add_argument("--keywords", help="comma separated, no spaces after the commas")
    p.add_argument("--keywords-file")
    p.add_argument("--promo-text")
    p.add_argument("--promo-file")
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("screenshots", cmd_screenshots,
                "replace a version's screenshots with the PNGs in a directory, in file-name order", writes=True)
    p.add_argument("version")
    p.add_argument("--dir", required=True)
    p.add_argument("--display-type", default="APP_IPHONE_67", choices=sorted(SCREENSHOT_SIZES))
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("preview", cmd_preview,
                "replace a version's app preview video for one language", writes=True)
    p.add_argument("version")
    p.add_argument("--file", required=True)
    p.add_argument("--preview-type", default="IPHONE_67")
    p.add_argument("--poster", help="the poster frame's timecode, as 00:00:03:00")
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("creative-specs", cmd_creative_specs,
                "what the App Asset Library accepts for the header, search results and preview (read-only)")
    p.add_argument("--all", action="store_true")

    p = command("creative", cmd_creative,
                "put a product page header and/or search results asset (image or video) on a version", writes=True)
    p.add_argument("version")
    p.add_argument("--header")
    p.add_argument("--search")
    p.add_argument("--category", default="CREATIVE_ASSETS")
    p.add_argument("--group", default="DEFAULT_PROFILE")
    p.add_argument("--locale", default=DEFAULT_LOCALE)

    p = command("cancel-review", cmd_cancel_review,
                "pull a version back from App Review so its listing can be changed", writes=True)
    p.add_argument("version")

    args = parser.parse_args(argv)
    try:
        status = args.fn(args)
        if status:
            return status
    except Fail as e:
        print(f"asc: {e}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        return 130
    return 0


if __name__ == "__main__":
    sys.exit(main())
