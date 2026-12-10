import unittest
from analysis_engine import recommend_lineup, rank_transfers, youth_priority
class Tests(unittest.TestCase):
 def test_unfit_and_injured_never_selected(self):
  ps=[{"name":"GK","position":"GK","ovr":70,"fitness":90,"stamina":80},{"name":"Tired","position":"CB","ovr":99,"fitness":20,"stamina":90},{"name":"Injured","position":"CB","ovr":99,"fitness":99,"injured":True}]
  names=[x["player"]["name"] for x in recommend_lineup(ps)["players"]]
  self.assertNotIn("Tired",names);self.assertNotIn("Injured",names)
 def test_missing_fitness_is_not_selected(self):
  ps=[{"name":"NoFitness","position":"GK","ovr":90},{"name":"StaminaAttributeOnly","position":"GK","ovr":91,"stamina":99}]
  self.assertEqual(recommend_lineup(ps)["players"],[])
 def test_budget(self):
  g=[{"position":"ST","priority":20}];t=[{"name":"Cheap","position":"ST","ovr":70,"potential":80,"age":20,"value":10},{"name":"Costly","position":"ST","ovr":90,"potential":90,"age":20,"value":1000}]
  self.assertEqual([x["name"] for x in rank_transfers(t,g,100)],["Cheap"])
 def test_age_risk_creates_future_need(self):
  ps=[{"name":"Old CB","position":"CB","ovr":80,"age":31,"potential":80}]
  result=youth_priority(ps,[],horizon=3)
  self.assertIn("CB",[x["position"] for x in result["future_positions"]])
 def test_youth(self):
  r=youth_priority([], [{"name":"Academy","position":"ST","ovr":50,"potential":90,"age":16}])
  self.assertEqual(r["prospects"][0]["name"],"Academy")
if __name__=="__main__":unittest.main()

class BridgeTests(unittest.TestCase):
 def test_lineup_lua_requires_exact_11_and_explicit_schema(self):
  import tempfile,json
  from pathlib import Path
  import live_bridge
  old_config,old_out=live_bridge.CONFIG,live_bridge.OUT
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);live_bridge.CONFIG=root/"schema.json";live_bridge.OUT=root/"out"
   live_bridge.CONFIG.write_text(json.dumps({"table":"teamsheets","team_field":"teamid","player_field":"playerid","slot_field":"slot","team_id":1,
    "slot_values":{"GK":"gk","RB":"rb","CB1":"cb1","CB2":"cb2","LB":"lb","CDM1":"d1","CDM2":"d2","RM":"rm","CAM":"cam","LM":"lm","ST":"st"}}))
   lineup=[{"slot":slot,"player":{"playerid":i+1}} for i,slot in enumerate(["GK","RB","CB","CB","LB","CDM","CDM","RM","CAM","LM","ST"])]
   path=live_bridge.export_lineup_command(lineup,"4-2-3-1")
   self.assertTrue(path.exists())
   self.assertTrue((root/"out"/"lineup_command.json").exists())
   self.assertIn("EditDBTableField",path.read_text())
   self.assertIn('slot="cb2"',path.read_text())
  live_bridge.CONFIG,live_bridge.OUT=old_config,old_out
 def test_rotation_fallback_not_real_fitness(self):
  from analysis_engine import fitness
  p={"estimated_fitness":73}
  self.assertEqual(fitness(p),73)
 def test_rotation_estimate_not_blocked_by_stamina_attribute(self):
  import tempfile,json
  from pathlib import Path
  import live_bridge
  old=live_bridge.BRIDGE
  with tempfile.TemporaryDirectory() as d:
   live_bridge.BRIDGE=Path(d)
   (Path(d)/"rotation_history.json").write_text(json.dumps({"players":{"10":{"estimated_fitness":68}}}))
   players=[{"playerid":10,"stamina":91}]
   live_bridge.apply_rotation_fallback(players)
   self.assertEqual(players[0]["estimated_fitness"],68)
  live_bridge.BRIDGE=old
