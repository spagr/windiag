#!/usr/bin/env python3
"""Vyhodnoti zaznam odezvy plochy (odezva.csv z listy windiag banner).

Pouziti: analyze_response.py odezva.csv [od 'YYYY-MM-DD HH:MM'] [do 'YYYY-MM-DD HH:MM']
Radek: cas;plocha_ms;hlavni_panel_ms;okno_v_popredi_ms;program_v_popredi  (-1 = okno nenalezeno)
"""
import collections
import sys
from datetime import datetime


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    od = sys.argv[2] if len(sys.argv) > 2 else ""
    do = sys.argv[3] if len(sys.argv) > 3 else "9"
    rows = []
    for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
        p = line.strip().split(";")
        if len(p) >= 5 and od <= p[0] < do:
            try:
                rows.append((p[0], float(p[1]), float(p[2]), float(p[3]), p[4]))
            except ValueError:
                pass
    if not rows:
        sys.exit("v zadanem obdobi neni zadny zaznam")
    print(f"zaznam {rows[0][0]} az {rows[-1][0]}, {len(rows)} mereni")
    for i, name in ((1, "plocha"), (2, "hlavni panel"), (3, "okno v popredi")):
        v = sorted(r[i] for r in rows if r[i] >= 0)
        if not v:
            print(f"{name:15} bez dat")
            continue
        n = len(v)
        print(f"{name:15} median {v[n // 2]:.1f} ms, 99 % do {v[int(n * 0.99)]:.1f} ms, nejhorsi {v[-1]:.0f} ms, "
              f"nad 0,2 s: {sum(x > 200 for x in v)}x, nad 1 s: {sum(x > 1000 for x in v)}x")
    worst = sorted(rows, key=lambda r: -max(r[1], r[2], r[3]))[:5]
    if max(worst[0][1:4]) > 200:
        print("nejhorsi okamziky:")
        for r in worst:
            if max(r[1:4]) > 200:
                print(f"  {r[0]}  plocha {r[1]:.0f} ms, panel {r[2]:.0f} ms, okno {r[3]:.0f} ms ({r[4]})")
    prev, gaps = None, 0
    for r in rows:
        t = datetime.strptime(r[0], "%Y-%m-%d %H:%M:%S")
        if prev and (t - prev).total_seconds() > 60:
            gaps += 1
            print(f"mezera v zaznamu {prev:%m-%d %H:%M:%S} az {t:%m-%d %H:%M:%S} (restart, odhlaseni nebo zasek delsi nez minuta)")
        prev = t
    top = collections.Counter(r[4] for r in rows if r[4]).most_common(3)
    print("v popredi nejcasteji: " + ", ".join(f"{k} {100 * c // len(rows)} %" for k, c in top))


if __name__ == "__main__":
    main()
