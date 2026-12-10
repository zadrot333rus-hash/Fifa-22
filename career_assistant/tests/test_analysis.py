import unittest
from analysis_engine import recommend_lineup, rank_transfers, youth_priority
class Tests(unittest.TestCase):
 def test_unfit_and_injured_never_selected(self):
  ps=[{"name":"GK","position":"GK","ovr":70,"fitness":90,"stamina":80},{"name":"Tired","position":"CB","ovr":99,"fitness":20,"stamina":90},{"name":"Injured","position":"CB","ovr":99,"fitness":99,"injured":True}]
  names=[x["player"]["name"] for x in recommend_lineup(ps)["players"]]
  self.assertNotIn("Tired",names);self.assertNotIn("Injured",names)
 def test_budget(self):
  g=[{"position":"ST","priority":20}];t=[{"name":"Cheap","position":"ST","ovr":70,"potential":80,"age":20,"value":10},{"name":"Costly","position":"ST","ovr":90,"potential":90,"age":20,"value":1000}]
  self.assertEqual([x["name"] for x in rank_transfers(t,g,100)],["Cheap"])
 def test_youth(self):
  r=youth_priority([], [{"name":"Academy","position":"ST","ovr":50,"potential":90,"age":16}])
  self.assertEqual(r["prospects"][0]["name"],"Academy")
if __name__=="__main__":unittest.main()
