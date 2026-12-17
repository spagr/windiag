#!/usr/bin/env python3
"""Vyhodnoti heartbeat.csv z monitor.ps1: mezery > 90 s (zamrznuti/restart),
minimum volne RAM, maximum commitu, vytizeni disku. Pouziti:
  analyze_heartbeat.py raw/heartbeat.csv [OD 'YYYY-MM-DD HH:MM'] [DO ...]"""
import csv, sys
from datetime import datetime
rows = []
for r in csv.DictReader(open(sys.argv[1], encoding='utf-8-sig')):
    try:
        r['t'] = datetime.strptime(r['time'], '%Y-%m-%d %H:%M:%S'); rows.append(r)
    except Exception: pass
lo = datetime.strptime(sys.argv[2], '%Y-%m-%d %H:%M') if len(sys.argv) > 2 else rows[0]['t']
hi = datetime.strptime(sys.argv[3], '%Y-%m-%d %H:%M') if len(sys.argv) > 3 else rows[-1]['t']
sel = [r for r in rows if lo <= r['t'] <= hi]
def num(r, k):
    try: return float(r[k])
    except Exception: return None
def stat(k):
    v = [num(r, k) for r in sel]; v = [x for x in v if x is not None]
    return (min(v), sum(v) / len(v), max(v)) if v else (0, 0, 0)
print(f"okno {lo:%H:%M}-{hi:%H:%M}, radku {len(sel)}")
for k in ('cpu_pct', 'free_mb', 'commit_pct', 'pagefile_used_mb', 'pages_per_sec', 'disk_active_pct', 'disk_queue'):
    a, b, c = stat(k); print(f"  {k:18s} min {a:7.0f}  prumer {b:7.0f}  max {c:7.0f}")
gaps = [(a['t'], b['t'], (b['t'] - a['t']).total_seconds()) for a, b in zip(sel, sel[1:]) if (b['t'] - a['t']).total_seconds() > 90]
print(f"  mezery > 90 s: {len(gaps)}")
for a, b, s in gaps: print(f"    {a:%H:%M:%S} -> {b:%H:%M:%S} ({s:.0f} s)")
low = min(sel, key=lambda r: num(r, 'free_mb') or 1e9)
print(f"  nejmene volne RAM: {low['time']} free={low['free_mb']} MB commit={low['commit_pct']} % top_mem={low['top_mem']} top_cpu={low['top_cpu']}")
