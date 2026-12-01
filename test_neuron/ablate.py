"""Write a copy of a Calibre xACT netlist with the parasitics of selected nets removed.

usage: python3 ablate.py <in.pex.netlist> <out> <mode> <net regex> [...]
  mode R  : resistors of the matching nets shorted (1 mohm), caps kept
  mode C  : grounded caps of the matching nets dropped, and every coupling cap
            with at least one terminal on a matching net
  mode RC : both
Net names are xACT/SOURCENAMES names (e.g. 'XI5/.*', 'NET20', 'R[12]'); regexes are
matched case-insensitively against the full name. 'ALL' matches every net.
"""
import re, sys

src, out, mode = sys.argv[1:4]
pats = [re.compile('.*' if p == 'ALL' else p + '$', re.I) for p in sys.argv[4:]]
hit = lambda net: any(p.match(net) for p in pats)


def node_net(node):
    m = re.match(r'^N_(.*)_\d+$', node)
    return m.group(1) if m else None


raw = open(src).read().split('\n')
# join continuation lines so element lines can be judged whole
lines = []
for ln in raw:
    if ln.startswith('+') and lines:
        lines[-1] += '\n' + ln
    else:
        lines.append(ln)
res, cur, ndrop_c, nshort_r = [], None, 0, 0
for ln in lines:
    t = ln.split()
    k = t[0].lower() if t else ''
    if k == '.subckt':
        cur = t[1].split('%', 1)[1] if t[1].upper().startswith('PM_') else None
    elif k == '.ends':
        cur = None
    elif cur is not None and hit(cur):
        if k.startswith('c') and 'C' in mode:
            ndrop_c += 1
            continue
        if k.startswith('r') and 'R' in mode:
            nshort_r += 1
            t[3] = '1e-3'
            ln = ' '.join(t[:4])
    elif cur is None and k.startswith('c') and 'C' in mode and len(t) >= 4:
        na, nb = node_net(t[1]), node_net(t[2])
        if (na and hit(na)) or (nb and hit(nb)):
            ndrop_c += 1
            continue
    res.append(ln)
open(out, 'w').write('\n'.join(res))
print('%s: dropped %d caps, shorted %d resistors' % (out, ndrop_c, nshort_r))
