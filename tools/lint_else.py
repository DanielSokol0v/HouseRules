"""Ищет опасное место GDScript: однострочный if с вложенным if, а следом elif/else. Такой else прилипает к внутреннему if."""
import re, glob, sys
bad = 0
for f in glob.glob('scripts/**/*.gd', recursive=True) + glob.glob('tests/*.gd'):
    L = open(f, encoding='utf8').read().split('\n')
    for i in range(1, len(L)):
        a, b = L[i - 1], L[i]; ind = lambda s: len(s) - len(s.lstrip('\t'))
        if re.match(r'\t*(elif |else:)', b) and ind(a) == ind(b) and re.match(r'\t*(if|elif|for|while) ', a) and re.search(r'[:;] (if|for|while) [^;]*: ', re.sub(r'"[^"]*"', '""', a)):
            print(f'{f}:{i}: {a.strip()[:150]}\n      -> {b.strip()[:70]}'); bad += 1
print('опасных мест', bad); sys.exit(bad > 0)
