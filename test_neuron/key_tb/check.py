"""Print the NEURON key-case results (reads neuron_key_tb.mt0.csv)."""
import csv, sys
VDD = 0.9
# case: (B, WA, XA, WB, XB, purpose)
CASES = [
    ('ALL_ZERO',   0,  0,  0,  0,  0, 'reset / all zero'),
    ('BIAS_POS',  +1,  0,  0,  0,  0, 'bias passes through'),
    ('BIAS_NEG',  -1,  0,  0,  0,  0, 'ReLU clamps negative'),
    ('ZERO_WEIGHT',   0,  0, +1,  0, +1, 'zero weights block inputs'),
    ('ONE_PRODUCT',   0, +1, +1,  0, -1, 'one product, other ignored'),
    ('NEG_TIMES_NEG',   0, -1, -1, +1, +1, '(-1)(-1)=+1 sign handling'),
    ('MAX_OUT',  +1, +1, +1, -1, -1, 'maximum output'),
    ('MIN_SUM',  -1, +1, -1, -1, +1, 'minimum sum, Z 11->00'),
    ('CANCEL',  +1, +1, -1,  0,  0, 'exact cancellation'),
    ('ZERO_TO_MAX',  +1, +1, +1, -1, -1, 'Z 00->11'),
    ('Z0F_SETUP', +1, -1,  0, +1,  0, 'setup'),
    ('Z0_FALL', +1, -1, -1, +1,  0, 'WORST CASE (slowest arc): Z0 fall, XA 0->-1'),
    ('Z0R_SETUP',  0, -1,  0, +1, -1, 'setup'),
    ('Z0_RISE',  0, -1,  0, -1, -1, 'worst Z0 rise: WB +1->-1'),
    ('Z1R_SETUP', +1, -1,  0, -1,  0, 'setup'),
    ('Z1_RISE', +1, -1, -1, -1,  0, 'worst Z1 rise: XA 0->-1'),
    ('Z1_FALL', +1, -1,  0, -1,  0, 'Z1 fall: XA -1->0'),
]
rows = [l for l in open(sys.argv[1] if len(sys.argv) > 1 else 'neuron_key_tb.mt0.csv')
        if not l.startswith(('$', '.'))]
m = {k: float(v) for k, v in zip(*csv.reader(rows))}
fails = 0
print('case           B  WA XA WB XB  sum  exp  got   Z1(V)   Z0(V)  result  purpose')
for c, b, wa, xa, wb, xb, why in CASES:
    s = b + wa * xa + wb * xb
    z = max(s, 0)
    exp = '%d%d' % (z >> 1, z & 1)
    z1, z0 = m['z1_' + c.lower()], m['z0_' + c.lower()]
    got = '%d%d' % (z1 > VDD / 2, z0 > VDD / 2)
    ok = got == exp
    fails += not ok
    f = lambda v: '%+d' % v if v else ' 0'
    print('%-14s %s %s %s %s %s   %s   %s   %s  %6.3f  %6.3f  %s    %s' % (
        c, f(b), f(wa), f(xa), f(wb), f(xb), f(s), exp, got, z1, z0, 'PASS' if ok else 'FAIL', why))
print('\n%d/%d cases pass\n' % (len(CASES) - fails, len(CASES)))
print('Propagation delays (DUT input pin 50% -> output 50%):')
for k, v in m.items():
    if k.startswith('tpd_'):
        print('  %-18s %6.1f ps%s' % (k[4:], v * 1e12, '   <-- WORST CASE' if k == 'tpd_z0_fall' else ''))
