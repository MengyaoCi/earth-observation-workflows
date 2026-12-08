"""Synthetic illustration, unrelated to confidential field observations."""
import sys
import json
import random
from pathlib import Path
ROOT = Path(__file__).absolute().parents[1]
sys.path.insert(0, str(ROOT))
from src.geodetector import interaction
rng = random.Random(42)
a = [i % 2 for i in range(200)]
b = [(i // 2) % 2 for i in range(200)]
y = [3*x + 2*z + 4*x*z + rng.gauss(0,1) for x,z in zip(a,b)]
result = interaction(y,a,b,min_count=10)
(ROOT/'outputs').mkdir(exist_ok=True)
(ROOT/'outputs/demo_results.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,indent=2))

