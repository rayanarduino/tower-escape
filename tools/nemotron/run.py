#!/usr/bin/env python3
"""Feeds the local writing model one job after another, with no other agent watching.

    NEMOTRON_CMD="python my_client.py" python tools/nemotron/run.py          all jobs not done yet
    python tools/nemotron/run.py --check                                     only checks the queue file

NEMOTRON_CMD is any command that reads a prompt on standard input and prints the answer. Keep addresses and keys in it, never here: this repository is public.
For each job in queue.json: ask, throw out what breaks the rules, ask again for what is missing, then let the model pick its own best. The result is out/<id>.json.
Only the finished file is worth anybody's reading."""
import json, os, re, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "out"); ROUNDS = 6

def ask(prompt):
    r = subprocess.run(os.environ["NEMOTRON_CMD"], shell=True, input=prompt, capture_output=True, text=True, encoding="utf-8", timeout=900)
    if r.returncode: raise RuntimeError(r.stderr.strip()[-300:])
    return re.sub(r"<think>.*?</think>", "", r.stdout, flags=re.S)

def items(text):
    """The first JSON list in an answer, whatever is written round it."""
    for m in re.finditer(r"\[", text):
        try: v, _ = json.JSONDecoder().raw_decode(text[m.start():])
        except ValueError: continue
        if isinstance(v, list): return v
    return []

def wrong(it, job, rules, have):
    """Why this item cannot be used, or nothing."""
    if not isinstance(it, dict) or set(it) != set(job["fields"]): return "needs exactly the fields " + ", ".join(job["fields"])
    said = []
    for k, limit in job["fields"].items():
        v = it[k]; many = isinstance(limit, list)
        if many and (not isinstance(v, list) or len(v) != len(limit)): return "%s needs %d lines" % (k, len(limit))
        for s, n in zip(v if many else [v], limit if many else [limit]):
            if not isinstance(s, str) or not s.strip(): return k + " is empty"
            if len(s.split()) > n: return "%s is over %d words: %s" % (k, n, s[:60])
            said.append(s)
    for k, allowed in job.get("only", {}).items():
        if it[k] not in allowed: return "%s must be one of: %s" % (k, ", ".join(allowed))
    text = " ".join(said)
    for w in rules["never"]:
        if re.search(r"\b" + w + r"\b", text, re.I): return "uses a word we do not use: " + w
    if re.search("[\u2013\u2014*#_]", text): return "has a dash or a mark in it"
    key = re.sub(r"[^a-z ]", "", text.lower())
    for h in have:
        a, b = set(key.split()), set(re.sub(r"[^a-z ]", "", json.dumps(h).lower()).split())
        if a and len(a & b) / len(a | b) > .6: return "too close to another one"
    opening = " ".join(key.split()[:2])
    if sum(re.sub(r"[^a-z ]", "", " ".join(str(x) if not isinstance(x, list) else " ".join(x) for x in h.values()).lower()).startswith(opening) for h in have) >= 2 and not job.get("only"): return "a third one that opens with the same words"

def run(job, rules):
    want = job["count"] * 2; have, last = [], ""; shape = {k: (["..."] * len(v) if isinstance(v, list) else "...") for k, v in job["fields"].items()}
    limits = "; ".join("%s: %s" % (k, "%d lines, each at most %d words" % (len(v), max(v)) if isinstance(v, list) else "at most %d words" % v) for k, v in job["fields"].items())
    for n in range(ROUNDS):
        if len(have) >= want: break
        p = "%s\n\n%s\n\nWrite %d items. Answer with a JSON list and nothing else. Each item looks like %s. Limits: %s." % (rules["voice"], job["prompt"], min(20, want - len(have) + 4), json.dumps(shape), limits)
        for k, v in job.get("only", {}).items(): p += "\n%s must be one of: %s." % (k, ", ".join(v))
        if have: p += "\nAlready written, do not repeat: " + json.dumps(have[-12:], ensure_ascii=False)
        if last: p += "\nThe last batch had these faults, avoid them:\n" + last
        faults = []
        for it in items(ask(p)):
            w = wrong(it, job, rules, have)
            if w: faults.append(w)
            else: have.append(it)
        last = "\n".join(sorted(set(faults))[:6]); print("  round %d: %d kept, %d thrown out" % (n + 1, len(have), len(faults)), flush=True)
    if len(have) > job["count"]:
        t = ask("%s\n\nHere are %d drafts for this job: %s\n\n%s\n\nChoose the %d best: concrete, funny or touching, true to the task, sounding like a person and not like a writer. Answer with a JSON list of their numbers and nothing else." % (rules["voice"], len(have), job["prompt"], "\n".join("%d. %s" % (i, json.dumps(h, ensure_ascii=False)) for i, h in enumerate(have)), job["count"]))
        pick = [i for i in dict.fromkeys(x for x in items(t) if isinstance(x, int)) if 0 <= i < len(have)][:job["count"]]
        have = [have[i] for i in pick] if len(pick) >= job["count"] // 2 else have[:job["count"]]
    return have

def main():
    q = json.load(open(os.path.join(HERE, "queue.json"), encoding="utf-8")); ids = [j["id"] for j in q["jobs"]]
    assert len(set(ids)) == len(ids), "two jobs share a name"
    for j in q["jobs"]: assert j["count"] > 0 and j["prompt"] and j["fields"] and set(j.get("only", {})) <= set(j["fields"]), j["id"]
    if "--check" in sys.argv: print("%d jobs, all well formed" % len(ids)); return
    os.makedirs(OUT, exist_ok=True)
    for j in q["jobs"]:
        path = os.path.join(OUT, j["id"] + ".json")
        if os.path.exists(path): continue
        print(j["id"], flush=True); t = time.time()
        try: got = run(j, q["rules"])
        except Exception as e: print("  gave up: %s" % e, flush=True); continue      # the next one may still work, and this one is tried again next time
        if len(got) < max(1, j["count"] // 2): print("  too few good ones (%d), left for next time" % len(got), flush=True); continue
        json.dump(got, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print("  done: %d in %d s" % (len(got), time.time() - t), flush=True)
if __name__ == "__main__": main()
