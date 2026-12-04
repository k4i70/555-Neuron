"""Print the NEURON key-case results (reads neuron_key_tb.mt0.csv)."""
import csv, sys
VDD = 0.9
# case: (B, WA, XA, WB, XB, purpose)
CASES = [
    ('C0',   0,  0,  0,  0,  0, 'reset / all zero'),
    ('C1',  +1,  0,  0,  0,  0, 'bias passes through'),
    ('C2',  -1,  0,  0,  0,  0, 'ReLU clamps negative'),
    ('C3',   0,  0, +1,  0, +1, 'zero weights block inputs'),
    ('C4',   0, +1, +1,  0, -1, 'one product, other ignored'),
    ('C5',   0, -1, -1, +1, +1, '(-1)(-1)=+1 sign handling'),
    ('C6',  +1, +1, +1, -1, -1, 'maximum output'),
    ('C7',  -1, +1, -1, -1, +1, 'minimum sum, Z 11->00'),
    ('C8',  +1, +1, -1,  0,  0, 'exact cancellation'),
    ('C9',  +1, +1, +1, -1, -1, 'Z 00->11'),
    ('W1a', +1, -1,  0, +1,  0, 'setup'),
    ('W1b', +1, -1, -1, +1,  0, 'WORST CASE: XA 0->-1'),
    ('W2a',  0, -1,  0, +1, -1, 'setup'),
    ('W2b',  0, -1,  0, -1, -1, 'worst Z0 rise: WB +1->-1'),
    ('W3a', +1, -1,  0, -1,  0, 'setup'),
    ('W3b', +1, -1, -1, -1,  0, 'worst Z1 rise: XA 0->-1'),
    ('W3c', +1, -1,  0, -1,  0, 'Z1 fall: XA -1->0'),
]
rows = [l for l in open(sys.argv[1] if len(sys.argv) > 1 else 'neuron_key_tb.mt0.csv')
        if not l.startswith(('$', '.'))]
m = {k: float(v) for k, v in zip(*csv.reader(rows))}
fails = 0
print('case  B  WA XA WB XB  sum  exp  got   Z1(V)   Z0(V)  result  purpose')
for c, b, wa, xa, wb, xb, why in CASES:
    s = b + wa * xa + wb * xb
    z = max(s, 0)
    exp = '%d%d' % (z >> 1, z & 1)
    z1, z0 = m['z1_' + c.lower()], m['z0_' + c.lower()]
    got = '%d%d' % (z1 > VDD / 2, z0 > VDD / 2)
    ok = got == exp
    fails += not ok
    f = lambda v: '%+d' % v if v else ' 0'
    print('%-4s %s %s %s %s %s   %s   %s   %s  %6.3f  %6.3f  %s    %s' % (
        c, f(b), f(wa), f(xa), f(wb), f(xb), f(s), exp, got, z1, z0, 'PASS' if ok else 'FAIL', why))
print('\n%d/%d cases pass\n' % (len(CASES) - fails, len(CASES)))
print('Propagation delays (DUT input pin 50% -> output 50%):')
for k, v in m.items():
    if k.startswith('tpd_'):
        print('  %-18s %6.1f ps' % (k[4:], v * 1e12))
