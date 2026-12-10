import unittest
from master_log_import import is_master_log, parse_master_log


SAMPLE = """
[20:00] [INFO] [LUA] FIFA22CA_MASTER_CAREER|teamid|47|teamname|Milan
[20:00] [INFO] [LUA] FIFA22CA_MASTER_SQUAD_LINK|10|shirt|9|position|25|form|3|injury|0|apps|12|goals|4|yellow|1|red|0
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|playerid|10
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|firstnameid|100
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|lastnameid|200
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|overallrating|82
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|potential|88
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|stamina|91
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|acceleration|80
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|10|sprintspeed|86
[20:00] [INFO] [LUA] FIFA22CA_MASTER_NAME|100|Test
[20:00] [INFO] [LUA] FIFA22CA_MASTER_NAME|200|Player
[20:00] [INFO] [LUA] FIFA22CA_MASTER_ROW|career_youthplayers|monthsinsquad=4|playerid=20|playertier=1|playertype=2|potentialvariance=3|swinglowpotential=1
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|20|playerid|20
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|20|firstnameid|100
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|20|lastnameid|200
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|20|overallrating|55
[20:00] [INFO] [LUA] FIFA22CA_MASTER_PLAYER_FIELD|20|potential|85
[20:00] [INFO] [LUA] FIFA22CA_MASTER_DONE
"""


class MasterImportTests(unittest.TestCase):
    def test_detects_master_report(self):
        self.assertTrue(is_master_log(SAMPLE))

    def test_maps_roster_and_names_without_inventing_fitness_or_age(self):
        data = parse_master_log(SAMPLE)
        self.assertEqual(data["club"]["name"], "Milan")
        self.assertEqual(len(data["players"]), 1)
        p = data["players"][0]
        self.assertEqual(p["name"], "Test Player")
        self.assertEqual(p["ovr"], 82)
        self.assertEqual(p["potential"], 88)
        self.assertEqual(p["stamina"], 91)
        self.assertEqual(p["fitness"], None)
        self.assertEqual(p["age"], None)
        self.assertEqual(p["position"], "ID 25")
        self.assertEqual(p["pace"], 83)

    def test_imports_youth_rows(self):
        data = parse_master_log(SAMPLE)
        self.assertEqual(len(data["youth_reports"]), 1)
        self.assertEqual(data["youth_reports"][0]["months_in_academy"], 4)
        self.assertEqual(data["youth_reports"][0]["potential"], 85)

    def test_real_saved_report_counts(self):
        from pathlib import Path
        report = Path(__file__).resolve().parents[1] / "log_10-12-2026_master"
        if not report.exists():
            self.skipTest("Repository diagnostic report is not present in this checkout")
        data = parse_master_log(report.read_text(encoding="utf-8"))
        self.assertEqual(data["club"]["name"], "Milan")
        self.assertEqual(len(data["players"]), 21)
        self.assertEqual(len(data["youth_reports"]), 9)


if __name__ == "__main__":
    unittest.main()
