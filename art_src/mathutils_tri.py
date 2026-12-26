# разрезание плоского многоугольника на треугольники, лицо вверх (+Y)
def area(P): return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(P, P[1:] + P[:1])) / 2
def ears(P):
    I = list(range(len(P))); I = I if area(P) < 0 else I[::-1]; out = []; X = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(I) > 2:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if X(P[a], P[b], P[c]) < 0 and not any(X(P[a], P[b], P[q]) <= 0 and X(P[b], P[c], P[q]) <= 0 and X(P[c], P[a], P[q]) <= 0 for q in I if q not in (a, b, c)): out.append((a, b, c)); I.pop(k); break
        else: raise Exception('не разрезать')
    return out
