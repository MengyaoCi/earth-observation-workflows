import unittest
from src.geodetector import q_stat, interaction
class DetectorTests(unittest.TestCase):
    def test_known_partition(self):
        self.assertAlmostEqual(q_stat([0,0,2,2],['a','a','b','b']),1)
        self.assertAlmostEqual(q_stat([0,2,0,2],['a','a','b','b']),0)
    def test_degenerate(self):
        self.assertIsNone(q_stat([1,1],['a','b']))
        self.assertIsNone(q_stat([],[]))
    def test_common_sample(self):
        r=interaction([0,1,4,5,999],[0,0,1,1,2],[0,0,1,1,2],2,0)
        self.assertEqual(r['n_retained'],4)
        self.assertAlmostEqual(r['q1'],q_stat([0,1,4,5],[0,0,1,1]))
        self.assertEqual(r['q1'],r['q_joint'])
    def test_missing_and_invalid(self):
        self.assertEqual(interaction([0,1,float('nan')],[0,1,1],[0,1,1],1,0)['n_retained'],2)
        with self.assertRaises(ValueError): interaction([1],[],[],1)
    def test_permutation(self):
        r=interaction([0,0,2,2],[0,0,1,1],[0,0,1,1],2,19)
        self.assertEqual(r,interaction([0,0,2,2],[0,0,1,1],[0,0,1,1],2,19))
        self.assertGreater(r['permutation_p'],0)
if __name__ == '__main__': unittest.main()
