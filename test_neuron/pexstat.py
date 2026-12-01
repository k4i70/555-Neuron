"""Per-net parasitic breakdown of a Calibre xACT (HSPICE, SOURCENAMES) netlist.

usage: python3 pexstat.py <x.pex.netlist> [TOPCELL] [--json out.json]
For every extracted net: grounded C (inside its PM_ RC subckt), coupling C (cc_ caps
touching it; each counted in full on both nets), total wire R, and the worst
driver->gate resistance (shortest resistive path from any drain/source terminal of
a transistor on the net to each gate terminal on it), plus the gate fins it drives.
"""
import heapq, json, re, sys
from collections import defaultdict

UNIT = {'f': 1e-15, 'a': 1e-18, 'p': 1e-12, 'n': 1e-9, 'u': 1e-6, 'm': 1e-3, 'k': 1e3}


def num(s):
    m = re.match(r'^([-+0-9.eE]+)([a-zA-Z]*)$', s)
    v = float(m.group(1))
    u = m.group(2).lower()
    return v * UNIT[u[0]] if u and u[0] in UNIT and not u.startswith('meg') else v


def lines(path):
    out = []
    for raw in open(path):
        raw = raw.rstrip('\n')
        if raw.startswith('+') and out:
            out[-1] += ' ' + raw[1:]
        else:
            out.append(raw)
    return out


def parse(path, top=None):
    pm = {}                     # subckt name -> dict(ports, caps{node:C}, res[(a,b,R)])
    top_lines, cur, curname = [], None, None
    for ln in lines(path):
        t = ln.split()
        if not t or t[0][0] in '*$':
            continue
        k = t[0].lower()
        if k == '.subckt':
            curname = t[1]
            if curname.upper().startswith('PM_'):
                cur = pm[curname] = dict(ports=t[2:], caps=defaultdict(float), res=[])
            else:
                cur = None
                if top is None or curname.lower() == top.lower():
                    top_lines = []
                    topname = curname
            continue
        if k == '.ends':
            cur = None
            curname = None
            continue
        if cur is not None:
            if k[0] == 'c':
                cur['caps'][t[1]] += num(t[3])
            elif k[0] == 'r':
                cur['res'].append((t[1], t[2], num(t[3])))
        elif curname is not None:
            top_lines.append(t)
    nets, cc, dev = {}, [], {}
    for t in top_lines:
        k = t[0].lower()
        if k.startswith('x') and t[-1].upper().startswith('PM_'):
            sub = pm[t[-1]]
            net = t[-1].split('%', 1)[1]
            nets[net] = dict(sub=sub, map=dict(zip(sub['ports'], t[1:-1])))
        elif k.startswith('cc') or k[0] == 'c':
            cc.append((t[1], t[2], num(t[3])))
        elif k[0] == 'm':
            prm = {a.lower(): b for a, b in (p.split('=', 1) for p in t[6:] if '=' in p)}
            dev[t[0][1:]] = dict(d=t[1], g=t[2], s=t[3], model=t[5], nfin=int(prm.get('nfin', 1)))
    return nets, cc, dev


def node_net(node):
    """'N_XI2/NET3_31' -> 'XI2/NET3' (top-level RC node naming of xACT)."""
    m = re.match(r'^N_(.*)_\d+$', node)
    return m.group(1) if m else node


def analyse(path, top=None):
    nets, cc, dev = parse(path, top)
    n2n = {tn: n for n, v in nets.items() for tn in v['map'].values()}
    node_net = lambda x: n2n.get(x, x)
    cgnd = {n: sum(v['sub']['caps'].values()) for n, v in nets.items()}
    ccpl = defaultdict(float)
    for a, b, c in cc:
        for x in (a, b):
            ccpl[node_net(x)] += c
    # which nets' coupling goes where (top partners)
    pair = defaultdict(float)
    for a, b, c in cc:
        na, nb = node_net(a), node_net(b)
        pair[(na, nb)] += c
        pair[(nb, na)] += c
    # terminals: top-node -> list of (dev, term)
    term = defaultdict(list)
    for name, d in dev.items():
        for tt in 'dgs':
            term[d[tt]].append((name, tt))
    rows = {}
    for n, v in nets.items():
        sub, mp = v['sub'], v['map']
        inv = {top_node: port for port, top_node in mp.items()}
        g = defaultdict(list)
        for a, b, r in sub['res']:
            g[a].append((b, r)); g[b].append((a, r))
        drv, sinks, gfins = [], [], 0
        for top_node, port in inv.items():
            for name, tt in term.get(top_node, []):
                if tt == 'g':
                    sinks.append(port); gfins += dev[name]['nfin']
                else:
                    drv.append(port)
        # multi-source Dijkstra from all driver terminals
        dist = {p: 0.0 for p in drv}
        h = [(0.0, p) for p in drv]
        while h:
            dd, x = heapq.heappop(h)
            if dd > dist.get(x, 1e99):
                continue
            for y, r in g[x]:
                if dd + r < dist.get(y, 1e99):
                    dist[y] = dd + r
                    heapq.heappush(h, (dist[y], y))
        rmax = max((dist.get(s, float('nan')) for s in sinks), default=0.0)
        partners = sorted(((c, nb) for (na, nb), c in pair.items() if na == n and nb != n), reverse=True)[:3]
        rows[n] = dict(cg=cgnd[n], cc=ccpl.get(n, 0.0), rtot=sum(r for _, _, r in sub['res']),
                       rmax=rmax, gfins=gfins, ndrv=len(drv), nsink=len(sinks),
                       partners=[(nb, c) for c, nb in partners])
    return rows, dev


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    rows, dev = analyse(args[0], args[1] if len(args) > 1 else None)
    print('%-22s %8s %8s %8s %6s %8s %6s  %s' % ('net', 'Cgnd fF', 'Ccc fF', 'Ctot fF', 'gfins',
                                                 'Rdrv->g', 'Rtot', 'top coupling partners (fF)'))
    for n, r in sorted(rows.items(), key=lambda kv: -(kv[1]['cg'] + kv[1]['cc'])):
        print('%-22s %8.3f %8.3f %8.3f %6d %8.0f %6.0f  %s' % (
            n, r['cg'] * 1e15, r['cc'] * 1e15, (r['cg'] + r['cc']) * 1e15, r['gfins'], r['rmax'], r['rtot'],
            ', '.join('%s %.3f' % (p, c * 1e15) for p, c in r['partners'])))
    print('devices: %d, total fins %d' % (len(dev), sum(d['nfin'] for d in dev.values())))
    if '--json' in sys.argv:
        json.dump(rows, open(sys.argv[sys.argv.index('--json') + 1], 'w'), indent=1)
