#!/usr/bin/env python3
"""Forever function check, run before every update.

1. Lists every game global Ledger reads (luac -l, GETGLOBAL) and every
   C_Namespace.Function it names.
2. C_ functions are compared with the Forever API dump
   (WoW-APIs-list data/forever.json): unknown ones are printed.
3. Writes Core/ApiUsed.lua, the list /loa selftest checks in the game, so
   one self-test run shows any missing function (like MouseIsOver) before
   a player meets it.

Usage: check_api.py <addon folder> [forever.json]
"""
import json, os, re, subprocess, sys

root = sys.argv[1]
dump = sys.argv[2] if len(sys.argv) > 2 else None

LUA = set("""_G arg assert collectgarbage date debug error getfenv getmetatable ipairs load loadfile loadstring math next os pairs pcall print
rawequal rawget rawset select setfenv setmetatable string table tonumber tostring type unpack xpcall coroutine bit time gcinfo
strsplit strjoin strtrim strlower strupper strlen strsub strfind strmatch strrep strbyte strchar gsub format tinsert tremove wipe
sort floor ceil abs max min mod random sqrt geterrorhandler seterrorhandler hooksecurefunc issecretvalue issecret securecall
tostringall strconcat""".split())

own = set()
files = []
toc = open(os.path.join(root, "LedgerOfAzeroth.toc"), encoding="utf-8").read()
for line in toc.splitlines():
    line = line.strip()
    if line.endswith(".lua") and not line.startswith("Libs"):
        files.append(os.path.join(root, line.replace("\\", "/")))

globals_read, globals_set, c_funcs = {}, set(), {}
for f in files:
    out = subprocess.run(["luac5.1", "-l", "-p", f], capture_output=True, text=True).stdout
    for m in re.finditer(r"\b(GETGLOBAL|SETGLOBAL)\b.*?;\s*(\S+)", out):
        kind, name = m.group(1), m.group(2)
        if kind == "SETGLOBAL":
            globals_set.add(name)
        else:
            globals_read.setdefault(name, set()).add(os.path.relpath(f, root))
    src = open(f, encoding="utf-8").read()
    for m in re.finditer(r"\b(C_[A-Za-z]+)\.([A-Za-z_]+)\b", src):
        c_funcs.setdefault(m.group(1) + "." + m.group(2), set()).add(os.path.relpath(f, root))

skip = LUA | globals_set | {"LedgerOfAzeroth", "LedgerOfAzerothDB", "LedgerOfAzerothReports"}
used = sorted(n for n in globals_read if n not in skip and not n.startswith(("SLASH_", "BINDING_", "LedgerOfAzeroth")))

problems = 0
if dump and os.path.exists(dump):
    d = json.load(open(dump, encoding="utf-8"))
    known = set()
    for t in d.get("tables", []):
        ns = t.get("Namespace")
        for fn in t.get("Functions", []):
            known.add((ns + "." if ns else "") + fn["Name"])
        for fld in ("Tables", "Events"):
            pass
    namespaces = {k.split(".")[0] for k in known if "." in k}
    unknown = []
    for name in sorted(c_funcs):
        ns_ = name.split(".")[0]
        if name not in known:
            unknown.append((name, "namespace missing" if ns_ not in namespaces else "function missing"))
    print("C_ functions named: %d, not in the Forever dump: %d" % (len(c_funcs), len(unknown)))
    for name, why in unknown:
        print("  %-55s %s  (%s)" % (name, why, ", ".join(sorted(c_funcs[name]))[:80]))
    problems += len(unknown)
    # Plain globals that the dump does know as functions.
    plain = {k for k in known if "." not in k}
    print("Plain game globals read: %d (%d in the dump, the rest are legacy globals checked by /loa selftest)" % (
        len(used), len([u for u in used if u in plain])))

# The list the self-test checks in the game.
c_used = sorted(c_funcs)
with open(os.path.join(root, "Core", "ApiUsed.lua"), "w", encoding="utf-8", newline="\n") as fh:
    fh.write("-- Written by tools/api/check_api.py: every game global and C_ function\n")
    fh.write("-- Ledger names. /loa selftest reports any that this game does not have.\n")
    fh.write("local _, ns = ...\nns.API_USED = {\n")
    line = "  "
    for n in used + c_used:
        item = '"%s", ' % n
        if len(line) + len(item) > 118:
            fh.write(line.rstrip() + "\n")
            line = "  "
        line += item
    fh.write(line.rstrip() + "\n}\n")
print("Core/ApiUsed.lua: %d globals + %d C_ functions" % (len(used), len(c_used)))
sys.exit(0)
