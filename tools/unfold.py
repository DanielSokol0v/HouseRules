"""разворачивает однострочные блоки, за которыми идёт строка с большим отступом: python tools/unfold.py файлы.gd"""
import sys, re
KW = re.compile(r'(if|elif|else|for|while|match|func|static func)\b')
ARM = re.compile(r'("[^"]*"|[A-Z_][\w.]*|\d+)(, ?("[^"]*"|[A-Z_][\w.]*))*:(?!=)')
def scan(s):   # -> точки с запятой и двоеточия на верхнем уровне, начало комментария
    d = 0; q = None; semi = []; col = []; i = 0
    while i < len(s):
        c = s[i]
        if q:
            if c == '\\': i += 1
            elif c == q: q = None
        elif c in '"\'': q = c
        elif c == '#': return semi, col, i
        elif c in '([{': d += 1
        elif c in ')]}': d -= 1
        elif d == 0 and c == ';': semi.append(i)
        elif d == 0 and c == ':' and s[i + 1:i + 2] != '=': col.append(i)
        i += 1
    return semi, col, len(s)
def head(s):   # длина заголовка блока вместе с двоеточием, 0 если это не блок
    m = ARM.match(s)
    if m: return m.end()
    m = KW.match(s)
    if not m: return 0
    _, col, end = scan(s); a = 0
    if m[1] == 'for': a = s.index(' in ')
    c = [k for k in col if k > a and not re.match(r':\s*(int|float|String|bool|Vector\d\w*|Array|Dictionary|Node3D|Player)\b\s*(=|in\b)', s[k:])]
    return c[0] + 1 if c else 0
def run(p):
    L = open(p, encoding='utf8').read().split('\n'); i = 0; n = 0
    ind = lambda l: len(l) - len(l.lstrip('\t'))
    while i < len(L):
        l = L[i]; s = l.strip('\t'); k = ind(l)
        if not s or s[0] == '#': i += 1; continue
        j = i + 1
        while j < len(L) and not L[j].strip(): j += 1
        deep = j < len(L) and ind(L[j]) > k; semi, col, end = scan(s); body = s[:end].rstrip()
        if deep and body and not re.search(r'[,(\[{]$', body) and not s.startswith('class'):
            cuts = [0] + [x + 1 for x in semi]; h = [c for c in cuts if KW.match(s[c:].lstrip()) or (c == 0 and ARM.match(s))]
            if h:
                c = h[0]; pre = s[:c].rstrip().rstrip(';'); r = s[c:].lstrip(); e = head(r); rest = r[e:].strip() if e else ''
                if (pre or rest) and e and not rest.startswith('#'):
                    out = (['\t' * k + pre] if pre else []) + ['\t' * k + r[:e]] + (['\t' * (k + 1) + rest] if rest else []); L[i:i + 1] = out; n += 1; i += 1 if pre else 0; continue
        i += 1
    open(p, 'w', encoding='utf8', newline='\n').write('\n'.join(L)); print(p, n)
for p in sys.argv[1:]: run(p)
