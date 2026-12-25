"""Adds or replaces texts: python tools/python/text.py names|ui|guests|people < lines "key | polski | english"."""
import json, sys, os
sys.stdin.reconfigure(encoding='utf-8')
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'data', 'text', sys.argv[1] + '.json')
d = json.load(open(p, encoding='utf8'))
n = 0
for l in sys.stdin:
    if not l.strip():
        continue
    k, pl, en = [x.strip().replace('\\n', '\n') for x in l.rstrip('\n').split(' | ')]
    d[k] = [pl, en]
    n += 1
open(p, 'w', encoding='utf8', newline='\n').write('{\n' + ',\n'.join(' %s: %s' % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in d.items()) + '\n}\n')
print(sys.argv[1], '+', n, '=', len(d))
