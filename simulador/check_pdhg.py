# Sanity check of the dual (D) and the PDHG updates in proyecto.tex against EM on a grid.
import numpy as np
rng = np.random.default_rng(0)
n, m = 200, 80
x = np.concatenate([rng.normal(-2, 1, n//2), rng.normal(1.5, 1, n - n//2)])
y = np.linspace(x.min(), x.max(), m)
A = np.exp(-(x[:, None] - y[None, :])**2 / 2) / np.sqrt(2*np.pi)
ell = lambda w: np.mean(np.log(A @ w))

def proj_simplex(v):
    u = np.sort(v)[::-1]; css = np.cumsum(u) - 1
    k = np.nonzero(u - css/np.arange(1, len(v)+1) > 0)[0][-1]
    return np.maximum(v - css[k]/(k+1), 0)

# reference: EM on weights, w_j <- w_j D_j
w = np.ones(m)/m
for _ in range(200000):
    w = w * (A.T @ (1/(A @ w))) / n
D = A.T @ (1/(A @ w)) / n
print(f"EM   : ell={ell(w):.10f}  max D-1={D.max()-1:.2e}")

# PDHG, eqs (pdhg-w), (pdhg-nu)
L = np.linalg.norm(A, 2); tau = sigma = 0.99/L
w2 = np.ones(m)/m; nu = 1/(n*(A @ w2))
for _ in range(200000):
    w_new = proj_simplex(w2 + tau*(A.T @ nu))
    wbar = 2*w_new - w2; w2 = w_new
    a = nu - sigma*(A @ wbar)
    nu = (a + np.sqrt(a*a + 4*sigma/n))/2
D2 = A.T @ (1/(A @ w2)) / n
dual = np.mean(np.log(n*nu))            # dual objective = -ell at optimum
print(f"PDHG : ell={ell(w2):.10f}  max D-1={D2.max()-1:.2e}")
print(f"dual : -obj={-dual:.10f}  max A^T nu={ (A.T@nu).max():.8f}")
print(f"nu vs 1/(n Aw): {np.abs(nu - 1/(n*(A@w2))).max():.2e}")
# Jensen bound check on a rough iterate
w0 = np.ones(m)/m; D0 = A.T @ (1/(A @ w0))/n
print(f"gap bound: true gap={ell(w)-ell(w0):.4f} <= log max D={np.log(D0.max()):.4f} <= max D-1={D0.max()-1:.4f}")
assert abs(ell(w2)-ell(w)) < 1e-6 and abs(-dual-ell(w)) < 1e-6
