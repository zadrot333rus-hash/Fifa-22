"""Deterministic FIFA 22 squad, lineup, transfer and youth analysis."""
from __future__ import annotations

FORMATION_SLOTS = {
 "4-2-3-1":["GK","RB","CB","CB","LB","CDM","CDM","RM","CAM","LM","ST"],
 "4-3-3":["GK","RB","CB","CB","LB","CDM","CM","CM","RW","ST","LW"],
 "4-4-2":["GK","RB","CB","CB","LB","RM","CM","CM","LM","ST","ST"],
 "4-1-2-1-2":["GK","RB","CB","CB","LB","CDM","CM","CM","CAM","ST","ST"],
 "3-5-2":["GK","CB","CB","CB","LM","CDM","CM","CM","RM","ST","ST"]}
WEIGHTS={"GK":{"reflexes":1,"handling":.8,"positioning":.8,"diving":.8},
"CB":{"defending":1,"strength":.75,"jumping":.65,"pace":.55},
"LB":{"pace":.9,"defending":.85,"stamina":.55},"RB":{"pace":.9,"defending":.85,"stamina":.55},
"CDM":{"defending":.8,"stamina":.8,"passing":.65,"strength":.45},
"CM":{"passing":.9,"stamina":.7,"dribbling":.55,"defending":.4},
"CAM":{"passing":.85,"dribbling":.85,"vision":.7,"shooting":.55},
"LM":{"pace":.85,"dribbling":.8,"crossing":.6},"RM":{"pace":.85,"dribbling":.8,"crossing":.6},
"LW":{"pace":.95,"dribbling":.9,"shooting":.65},"RW":{"pace":.95,"dribbling":.9,"shooting":.65},
"ST":{"shooting":1,"pace":.65,"positioning":.65,"strength":.35},
"CF":{"shooting":.85,"passing":.75,"dribbling":.75}}
def n(p,k,d=0):
 try:return float(p.get(k,d) if p.get(k) is not None else d)
 except (TypeError,ValueError):return float(d)
def available(p):return not bool(p.get("injured")) and not bool(p.get("suspended"))
def fitness(p):
 vals=[n(p,k) for k in ("fitness","estimated_fitness") if p.get(k) is not None]
 return min(vals) if vals else 0
def role_score(p,role):
 w=WEIGHTS.get(role,{})
 return sum(n(p,k,n(p,"ovr",50))*v for k,v in w.items())/sum(w.values()) if w else n(p,"ovr")
def recommend_lineup(players,formation="4-2-3-1",min_fitness=65):
 slots=FORMATION_SLOTS.get(formation,FORMATION_SLOTS["4-2-3-1"])
 pool=[p for p in players if available(p) and fitness(p)>=min_fitness]
 chosen=[];used=set()
 for slot in slots:
  candidates=[p for p in pool if id(p) not in used]
  if not candidates:break
  best=max(candidates,key=lambda p:role_score(p,slot)+n(p,"ovr")*.18)
  chosen.append({"slot":slot,"player":best,"score":round(role_score(best,slot),1)});used.add(id(best))
 return {"formation":formation,"players":chosen,"missing_slots":slots[len(chosen):],
         "excluded":[p for p in players if not available(p) or fitness(p)<min_fitness]}
def squad_gaps(players,formation="4-2-3-1"):
 result=[]
 for pos in dict.fromkeys(FORMATION_SLOTS.get(formation,FORMATION_SLOTS["4-2-3-1"])):
  ps=sorted([p for p in players if p.get("position")==pos],key=lambda p:n(p,"ovr"),reverse=True)
  a=n(ps[0],"ovr") if ps else 0;b=n(ps[1],"ovr") if len(ps)>1 else 0
  priority=(max(0,82-a)*.7+max(0,75-b)*.3 if ps else 28)+(8 if len(ps)<2 else 0)
  result.append({"position":pos,"depth":len(ps),"best_ovr":a,"backup_ovr":b,"priority":round(priority,1)})
 return sorted(result,key=lambda x:x["priority"],reverse=True)
def rank_transfers(targets,gaps,budget,max_age=29):
 need={g["position"]:g["priority"] for g in gaps};out=[]
 for p in targets:
  if (budget is not None and n(p,"value")>budget) or n(p,"age",99)>max_age:continue
  score=need.get(p.get("position",""),0)*.55+n(p,"ovr")*.35+max(0,n(p,"potential")-n(p,"ovr"))*.8-max(0,n(p,"age")-24)*.7
  out.append({**p,"recommendation_score":round(score,1)})
 return sorted(out,key=lambda p:p["recommendation_score"],reverse=True)
def youth_priority(players,reports,horizon=3):
 vacancies=[g for g in squad_gaps(players) if g["priority"]>=12]
 for gap in squad_gaps(players):
  pos=gap["position"]
  at_pos=[p for p in players if p.get("position")==pos]
  senior=max(at_pos,key=lambda p:n(p,"ovr"),default=None)
  young_cover=[p for p in at_pos if n(p,"age",99)<=23 and n(p,"potential")>=n(p,"ovr")+5]
  if senior and n(senior,"age")>=30-horizon and not young_cover:
   if not any(x["position"]==pos for x in vacancies):
    vacancies.append({**gap,"priority":round(gap["priority"]+6,1),"reason":f"Возрастной риск: {senior.get('name','игрок')}"})
 vacancies.sort(key=lambda x:x["priority"],reverse=True)
 ranked=[]
 for p in reports:
  age=n(p,"age",17)
  if age>19:continue
  score=n(p,"potential")*.65+max(0,n(p,"potential")-n(p,"ovr"))*.8+(12-age)*1.2
  ranked.append({**p,"youth_score":round(score,1)})
 return {"horizon_seasons":horizon,"future_positions":vacancies,"prospects":sorted(ranked,key=lambda p:p["youth_score"],reverse=True)}
def opponent_notes(opponent):
 notes=[];style=str(opponent.get("style","")).lower()
 if "wing" in style or "cross" in style:notes.append("Фланговая игра: приоритет росту и jumping центральных защитников; контролируйте фланги.")
 if "counter" in style or "direct" in style:notes.append("Контратаки: не поднимайте одновременно обоих крайних защитников.")
 if "press" in style:notes.append("Прессинг: выбирайте центральных игроков с высоким passing и composure.")
 fast=[p for p in opponent.get("players",[]) if n(p,"pace")>=85]
 if fast:notes.append("Быстрые игроки соперника: "+", ".join(p.get("name","?") for p in fast[:4])+".")
 return notes or ["Недостаточно данных соперника: используйте сбалансированную схему."]
