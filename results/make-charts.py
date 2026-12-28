#!/usr/bin/env python3
"""Sprint 7 — build BEFORE vs AFTER comparison charts from before.csv / after.csv.
Writes PNGs to results/evidence/sprint7/charts/.
Run with the system Python that has matplotlib:  python results/make-charts.py
"""
import csv, os, collections
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES  = os.path.join(ROOT, "results")
OUT  = os.path.join(RES, "evidence", "sprint7", "charts")
os.makedirs(OUT, exist_ok=True)

NAVY, RED, GREEN, GREY, AMBER = "#1f3a5f", "#c0392b", "#27ae60", "#95a5a6", "#e08e0b"
BREACH = ["A2-ssh", "A2-app", "A3", "A4"]          # attacks that attempt a breach
ALL    = ["A1", "A2-ssh", "A2-app", "A3", "A4"]

def load(path):
    if not os.path.exists(path): return []
    with open(path, newline="") as f:
        return list(csv.DictReader(f))

def is_succ(r):
    return r["success"].strip().lower() in ("yes", "ok")
def is_det(r):
    return r["detected"].strip().lower() == "yes"

def rate(rows, attack, pred):
    v = [1 if pred(r) else 0 for r in rows if r["attack"] == attack]
    return (100.0*sum(v)/len(v)) if v else 0.0

def mean_secs(rows, attack):
    xs = []
    for r in rows:
        if r["attack"] == attack and is_det(r):
            s = r.get("detect_seconds","").strip()
            if s not in ("","-"):
                try: xs.append(float(s))
                except ValueError: pass
    return (sum(xs)/len(xs)) if xs else None

def mean_field(rows, attack, state, idx_key):
    """mean of a numeric field for A1: machines_or_hosts or parse ports."""
    xs = []
    for r in rows:
        if r["attack"]=="A1" and r["state"]==state:
            try: xs.append(float(r[idx_key]))
            except ValueError: pass
    return (sum(xs)/len(xs)) if xs else 0.0

before = load(os.path.join(RES, "before.csv"))
after  = load(os.path.join(RES, "after.csv"))

def grouped(title, ylabel, labels, bvals, avals, fname, pct=True,
            blabel="AVANT (confiance implicite)", alabel="APRÈS (Zero Trust)", colors=(RED, GREEN)):
    x = range(len(labels)); w = 0.38
    fig, ax = plt.subplots(figsize=(8.2, 4.3))
    r1 = ax.bar([i-w/2 for i in x], bvals, w, label=blabel, color=colors[0])
    r2 = ax.bar([i+w/2 for i in x], avals, w, label=alabel, color=colors[1])
    ax.set_title(title, fontweight="bold", color=NAVY)
    ax.set_ylabel(ylabel); ax.set_xticks(list(x)); ax.set_xticklabels(labels)
    ax.legend(fontsize=9); ax.grid(axis="y", alpha=.3)
    if pct: ax.set_ylim(0, 112)
    else:   ax.set_ylim(0, max(bvals+avals+[1])*1.25)
    for r in list(r1)+list(r2):
        h = r.get_height()
        ax.annotate(f"{h:.0f}"+("%" if pct else ""), (r.get_x()+r.get_width()/2, h),
                    ha="center", va="bottom", fontsize=8)
    fig.tight_layout(); fig.savefig(os.path.join(OUT, fname), dpi=140); plt.close(fig); print("wrote", fname)

# 1) breach attacks succeeded
b = [rate(before, a, is_succ) for a in BREACH]
a = [rate(after,  a, is_succ) for a in BREACH]
grouped("Attaques de compromission réussies : AVANT vs APRÈS",
        "% d'essais réussis", BREACH, b, a, "01-attacks-succeeded.png")

# 2) A1 reconnaissance exposure (hosts / open ports found), local and cloud
labels = ["hôtes\n(local)", "ports\n(local)", "hôtes\n(cloud)", "ports\n(cloud)"]
bvals = [mean_field(before,"A1","local","machines_or_hosts"), mean_field(before,"A1","local","ports_or_attempts"),
         mean_field(before,"A1","cloud","machines_or_hosts"), mean_field(before,"A1","cloud","ports_or_attempts")]
avals = [mean_field(after,"A1","local","machines_or_hosts"), mean_field(after,"A1","local","ports_or_attempts"),
         mean_field(after,"A1","cloud","machines_or_hosts"), mean_field(after,"A1","cloud","ports_or_attempts")]
grouped("A1 reconnaissance — surface exposée au scan : AVANT vs APRÈS",
        "nombre moyen trouvé (sur 5 scans)", labels, bvals, avals, "01b-recon-exposure.png",
        pct=False, colors=(RED, GREEN))

# 3) detection rate, all attacks
b = [rate(before, a, is_det) for a in ALL]
a = [rate(after,  a, is_det) for a in ALL]
grouped("Attaques détectées (alerte Wazuh) : AVANT vs APRÈS",
        "% d'essais détectés", ALL, b, a, "02-attacks-detected.png", colors=(GREY, NAVY))

# 4) detection time (mean seconds to first alert); show where detection exists
b = [mean_secs(before, a) for a in ALL]
a = [mean_secs(after,  a) for a in ALL]
b2 = [0 if v is None else v for v in b]; a2 = [0 if v is None else v for v in a]
grouped("Temps de détection (s, 1re alerte) : AVANT vs APRÈS",
        "secondes (0 = non détecté AVANT / <1 s APRÈS)", ALL, b2, a2, "03-detection-time.png",
        pct=False, colors=(GREY, NAVY))

print("charts ->", OUT)
