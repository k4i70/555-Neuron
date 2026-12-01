"""Split each NEURON net's extracted C into the part already present inside the leaf cells
(standalone per-cell xACT runs) and the part added by routing/placement at NEURON level.

usage: python3 pexsplit.py <NEURON.pex.netlist> <golden cdl> <dir with CELL/CELL.pex.netlist>
"""
import sys
from collections import defaultdict
import cdl as C, pexstat as P

top_pex, gold, celldir = sys.argv[1:4]
subs = C.parse(gold)
tabs = C.leaf_tables(subs)
rows, _ = P.analyse(top_pex, 'NEURON')
cell_rows = {}


def crow(cell):
    if cell not in cell_rows:
        r, _ = P.analyse('%s/%s/%s.pex.netlist' % (celldir, cell, cell), cell)
        cell_rows[cell] = {k.upper(): v for k, v in r.items()}
    return cell_rows[cell]


# walk the schematic hierarchy: flat net name (xACT style, 'XI2/NET3' or top pin) -> [(leaf cell, cell net)]
occ = defaultdict(list)
mod = {}


def walk(cell, pfx, netmap):
    for inst in subs[cell]['inst']:
        sub = subs[inst['cell']]
        m = {p: netmap.get(n, pfx + n) for p, n in zip(sub['pins'], inst['nets'])}
        path = pfx + inst['name'] + '/'
        if inst['cell'] in tabs:
            for net in {x for mo in sub['mos'] for x in (mo['d'], mo['g'], mo['s'])} - {'VDD', 'VSS'}:
                occ[(m.get(net, path + net)).upper()].append((inst['cell'], net.upper(), path.rstrip('/')))
        else:
            walk(inst['cell'], path, m)


walk('NEURON', '', {p: p for p in subs['NEURON']['pins']})
HN = {'XI2': 'NCNT', 'XI3': 'UCNT', 'XI4': 'OUT', 'XI5': 'FRONT2', 'XI6': 'tie', 'XI7': 'tie'}
print('%-16s %8s %8s %8s %6s  %s' % ('net', 'Ctot fF', 'in-cell', 'routing', 'rout%', 'leaf pins on net'))
tot = defaultdict(float)
for net, r in sorted(rows.items(), key=lambda kv: -(kv[1]['cg'] + kv[1]['cc'])):
    ct = r['cg'] + r['cc']
    cin = 0.0
    pins = []
    for cell, cnet, path in occ.get(net.upper(), []):
        cr = crow(cell).get(cnet)
        if cr:
            cin += cr['cg'] + cr['cc']
        top = path.split('/')[0]
        pins.append('%s/%s.%s' % (HN.get(top, top), path.split('/', 1)[1] if '/' in path else cell, cnet))
    kind = 'inter' if '/' not in net else 'intra'
    if net.upper() in [p.upper() for p in subs['NEURON']['pins']]:
        kind = 'pin'
    tot[(kind, 'tot')] += ct
    tot[(kind, 'in')] += cin
    if ct > 0.15e-15:
        print('%-16s %8.3f %8.3f %8.3f %5.0f%%  %s' % (net, ct * 1e15, cin * 1e15, (ct - cin) * 1e15,
                                                        100 * (ct - cin) / ct, ' '.join(sorted(pins))))
print()
for kind in ('inter', 'intra', 'pin'):
    a, b = tot[(kind, 'tot')], tot[(kind, 'in')]
    print('%-6s nets: total %.2f fF, inside cells %.2f fF, added by routing %.2f fF' % (kind, a * 1e15, b * 1e15, (a - b) * 1e15))
