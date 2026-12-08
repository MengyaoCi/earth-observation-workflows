"""Dependency-free educational implementation; see docs/PROVENANCE.md."""
import math
import random
from collections import Counter, defaultdict

def _valid(y, x):
    return x is not None and not (isinstance(x, float) and not math.isfinite(x)) and isinstance(y, (int, float)) and math.isfinite(y)

def q_stat(y, groups):
    """Return 1 - within-group SS / total SS; undefined cases return None."""
    if len(y) != len(groups):
        raise ValueError('Lengths must match')
    if not all(_valid(v, g) for v, g in zip(y, groups)):
        raise ValueError('q_stat requires finite complete data')
    if len(y) < 2 or len(set(groups)) < 2:
        return None
    mean = sum(y) / len(y)
    total = sum((v - mean)**2 for v in y)
    if total == 0:
        return None
    strata = defaultdict(list)
    for v, g in zip(y, groups):
        strata[g].append(v)
    within = sum(sum((v-sum(a)/len(a))**2 for v in a) for a in strata.values())
    return max(0.0, min(1.0, 1-within/total))

def interaction(y, x1, x2, min_count=2, permutations=199, seed=42):
    """Compute comparable q values after filtering sparse JOINT strata."""
    if len(y) != len(x1) or len(y) != len(x2):
        raise ValueError('Lengths must match')
    if not isinstance(min_count, int) or min_count < 1:
        raise ValueError('min_count must be a positive integer')
    if not isinstance(permutations, int) or permutations < 0:
        raise ValueError('permutations must be a nonnegative integer')
    rows = [(v,a,b) for v,a,b in zip(y,x1,x2) if _valid(v,a) and _valid(v,b)]
    counts = Counter((a,b) for _,a,b in rows)
    rows = [(v,a,b) for v,a,b in rows if counts[a,b] >= min_count]
    yy = [v for v,_,_ in rows]
    aa = [a for _,a,_ in rows]; bb = [b for _,_,b in rows]
    joint = list(zip(aa,bb))
    q1, q2, q12 = q_stat(yy,aa), q_stat(yy,bb), q_stat(yy,joint)
    p = None
    if q12 is not None and permutations:
        rng = random.Random(seed); exceed = 0
        for _ in range(permutations):
            shuffled = yy.copy(); rng.shuffle(shuffled)
            exceed += q_stat(shuffled,joint) >= q12 - 1e-12
        p = (exceed+1)/(permutations+1)
    return dict(n_input=len(y), n_retained=len(rows), q1=q1, q2=q2, q_joint=q12, permutation_p=p, permutations=permutations, seed=seed)
