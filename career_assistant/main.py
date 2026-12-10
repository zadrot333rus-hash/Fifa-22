from __future__ import annotations
import csv,json,sys,os
from pathlib import Path
from datetime import datetime
from PySide6.QtCore import Qt, QObject, Signal
from PySide6.QtGui import QFont
from PySide6.QtWidgets import (QApplication,QMainWindow,QWidget,QVBoxLayout,QHBoxLayout,QLabel,
 QPushButton,QTabWidget,QTableWidget,QTableWidgetItem,QFileDialog,QMessageBox,QComboBox,
 QSpinBox,QGroupBox,QFormLayout,QTextEdit,QHeaderView)
from analysis_engine import recommend_lineup,squad_gaps,rank_transfers,youth_priority,opponent_notes
from live_bridge import export_lineup_command,apply_rotation_fallback,save_rotation_snapshot
from memory_diagnostics import inspect_process
from youth_automation import YouthMacro
from hotkey_service import HotkeyService
ROOT=Path(__file__).resolve().parent
DATA=ROOT/"data";BRIDGE=ROOT/"bridge"
DARK="""
QWidget{background:#11151d;color:#e8edf5;font-family:'Segoe UI';font-size:10pt}
QMainWindow{background:#0b0f16}
QTabWidget::pane{border:1px solid #293241;border-radius:8px}
QTabBar::tab{background:#1a2230;padding:12px 18px;margin:3px;border-radius:6px}
QTabBar::tab:selected{background:#2764a5;color:white}
QPushButton{background:#2764a5;border:0;border-radius:6px;padding:9px 14px;font-weight:600}
QPushButton:hover{background:#347fc9}
QTableWidget{background:#171e29;gridline-color:#2b3545;border:1px solid #293241}
QHeaderView::section{background:#202b3b;padding:7px;border:0;font-weight:600}
QGroupBox{border:1px solid #2b3545;border-radius:8px;margin-top:12px;padding:12px;font-weight:600}
QTextEdit{background:#171e29;border:1px solid #293241;border-radius:6px;padding:8px}
QComboBox,QSpinBox{background:#202b3b;padding:7px;border:1px solid #36445a;border-radius:5px}
"""
class HotkeyRelay(QObject):
 triggered=Signal()
class Assistant(QMainWindow):
 def __init__(self):
  super().__init__();self.setWindowTitle("FIFA 22 Career Assistant");self.resize(1240,800)
  self.data={};self.logs=[];self.last_lineup=None
  self.hotkey_relay=HotkeyRelay();self.hotkey_relay.triggered.connect(self.run_armed_youth_macro)
  self.hotkey_service=None
  tabs=QTabWidget();self.setCentralWidget(tabs)
  self.dashboard=QWidget();self.pre=QWidget();self.transfers=QWidget();self.youth=QWidget();self.logtab=QWidget();self.settings=QWidget()
  for w,n in [(self.dashboard,"Дашборд и состав"),(self.pre,"Предматчевый анализ"),(self.transfers,"Трансферные цели"),(self.youth,"Молодёжная академия"),(self.logtab,"Логи автоматизации"),(self.settings,"Настройки подключения")]:tabs.addTab(w,n)
  self.build_dashboard();self.build_pre();self.build_transfers();self.build_youth();self.build_logs();self.build_settings()
  self.load_path(DATA/"sample_career.json")
 def log(self,msg):
  s=f"[{datetime.now():%H:%M:%S}] {msg}";self.logs.append(s)
  if hasattr(self,"log_text"):self.log_text.append(s)
 def table(self,headers):
  t=QTableWidget(0,len(headers));t.setHorizontalHeaderLabels(headers);t.horizontalHeader().setSectionResizeMode(QHeaderView.Stretch);t.setAlternatingRowColors(True);return t
 def fill(self,t,rows,keys):
  t.setRowCount(0)
  for row in rows:
   i=t.rowCount();t.insertRow(i)
   for j,k in enumerate(keys):t.setItem(i,j,QTableWidgetItem(str(round(row[k],1) if isinstance(row.get(k),float) else row.get(k,""))))
 def build_dashboard(self):
  l=QVBoxLayout(self.dashboard);self.club_title=QLabel("Клуб не загружен");self.club_title.setStyleSheet("font-size:22pt;font-weight:700");l.addWidget(self.club_title)
  bar=QHBoxLayout();self.kpis=[]
  for title in ["Игроки","Средний OVR","Форма (вкл. оценку)","Недоступны"]:
   box=QGroupBox(title);v=QVBoxLayout(box);val=QLabel("—");val.setStyleSheet("font-size:20pt;font-weight:700;color:#64b5f6");v.addWidget(val);bar.addWidget(box);self.kpis.append(val)
  l.addLayout(bar);self.squad_table=self.table(["Игрок","Позиция","OVR","POT","Возраст","Fitness","Stamina","Статус"]);l.addWidget(self.squad_table)
  b=QPushButton("Импортировать карьеру");b.clicked.connect(self.import_data);l.addWidget(b)
  b=QPushButton("Загрузить пример");b.clicked.connect(lambda:self.load_path(DATA/"sample_career.json"));l.addWidget(b)
 def build_pre(self):
  l=QVBoxLayout(self.pre);r=QHBoxLayout();self.formation=QComboBox();self.formation.addItems(["4-2-3-1","4-3-3","4-4-2","4-1-2-1-2","3-5-2"])
  self.minfit=QSpinBox();self.minfit.setRange(0,100);self.minfit.setValue(65)
  r.addWidget(QLabel("Схема"));r.addWidget(self.formation);r.addWidget(QLabel("Минимальная форма"));r.addWidget(self.minfit)
  b=QPushButton("Рассчитать состав");b.clicked.connect(self.run_pre);r.addWidget(b);l.addLayout(r)
  self.pre_table=self.table(["Слот","Игрок","OVR","Fitness","Оценка роли"]);l.addWidget(self.pre_table)
  self.pre_notes=QTextEdit();self.pre_notes.setReadOnly(True);l.addWidget(self.pre_notes)
  b=QPushButton("Экспортировать Lua-команду для состава");b.clicked.connect(self.export_lineup_lua);l.addWidget(b)
 def build_transfers(self):
  l=QVBoxLayout(self.transfers);b=QPushButton("Проанализировать позиции и трансферы");b.clicked.connect(self.run_transfers);l.addWidget(b)
  self.transfer_table=self.table(["Позиция","Глубина","Лучший OVR","Запасной OVR","Приоритет"]);l.addWidget(self.transfer_table)
  self.target_table=self.table(["Игрок","Позиция","OVR","POT","Возраст","Стоимость","Оценка"]);l.addWidget(self.target_table)
 def build_youth(self):
  l=QVBoxLayout(self.youth);b=QPushButton("Оценить будущие потребности и отчёты");b.clicked.connect(self.run_youth);l.addWidget(b)
  self.youth_table=self.table(["Игрок","Позиция","OVR","POT","Возраст","Стоимость","Потенциал"]);l.addWidget(self.youth_table)
  self.youth_notes=QTextEdit();self.youth_notes.setReadOnly(True);l.addWidget(self.youth_notes)
 def build_logs(self):
  l=QVBoxLayout(self.logtab);self.log_text=QTextEdit();self.log_text.setReadOnly(True);l.addWidget(self.log_text)
 def build_settings(self):
  l=QVBoxLayout(self.settings);g=QGroupBox("Папки обмена данными");f=QFormLayout(g)
  f.addRow("Входящие снимки",QLabel(str(BRIDGE/"inbox")));f.addRow("Экспорт рекомендаций",QLabel(str(BRIDGE/"outbox")));l.addWidget(g)
  b=QPushButton("Открыть папку входящих файлов");b.clicked.connect(lambda:self.open_folder(BRIDGE/"inbox"));l.addWidget(b)
  b=QPushButton("Экспортировать план действий");b.clicked.connect(self.export_plan);l.addWidget(b)
  g2=QGroupBox("Live Editor и физическая готовность");f2=QFormLayout(g2)
  self.memory_status=QLabel("Не проверено")
  f2.addRow("Диагностика FIFA22.exe",self.memory_status)
  b=QPushButton("Проверить FIFA22.exe (без записи памяти)");b.clicked.connect(self.check_memory);f2.addRow(b)
  b=QPushButton("Открыть папку Lua-скриптов");b.clicked.connect(lambda:self.open_folder(ROOT/"lua"));f2.addRow(b)
  b=QPushButton("Открыть папку Lua-отчётов");b.clicked.connect(lambda:self.open_folder(BRIDGE));f2.addRow(b)
  l.addWidget(g2)
  g3=QGroupBox("Молодёжная академия — макрос F8");f3=QFormLayout(g3)
  self.youth_action=QComboBox();self.youth_action.addItem("Отправить скаута","send_scout");self.youth_action.addItem("Подписать выбранного юниора","sign_youth_candidate")
  f3.addRow("Действие по F8",self.youth_action)
  b=QPushButton("Создать / открыть конфигурацию координат");b.clicked.connect(self.open_youth_config);f3.addRow(b)
  b=QPushButton("Включить / выключить горячую клавишу F8");b.clicked.connect(self.toggle_hotkey);f3.addRow(b)
  l.addWidget(g3)
  note=QLabel("Lua DB-запись разрешается только после диагностики реальной схемы и настройки полей. Макросы требуют калибровки координат и подтверждения каждого клика.");note.setWordWrap(True);l.addWidget(note);l.addStretch()
 def open_folder(self,p):
  p.mkdir(parents=True,exist_ok=True);os.startfile(str(p))
 def import_data(self):
  path,_=QFileDialog.getOpenFileName(self,"Импортировать карьеру",str(DATA),"Данные (*.json *.csv *.log *.txt)")
  if path:self.load_path(Path(path))
 def load_path(self,path):
  try:
   if path.suffix.lower()==".json":self.data=json.loads(path.read_text(encoding="utf-8-sig"))
   elif path.suffix.lower()==".csv":
    with path.open(encoding="utf-8-sig",newline="") as f:self.data={"club":{"name":"Imported CSV","budget":0},"players":list(csv.DictReader(f))}
   elif path.suffix.lower() in (".log",".txt"):
    lines=path.read_text(encoding="utf-8-sig",errors="replace").splitlines()
    chunks={}
    for line in lines:
     marker="FIFA22CA_JSON_PART|"
     if marker in line:
      tail=line.split(marker,1)[1]
      try:
       part,chunk=tail.split("|",1);chunks[int(part)]=chunk
      except (ValueError,TypeError):pass
    if not chunks:raise ValueError("В файле не найдены строки FIFA22CA_JSON_PART|номер|данные")
    expected=list(range(1,max(chunks)+1))
    if sorted(chunks)!=expected:raise ValueError("Экспорт Live Editor неполный: отсутствуют части JSON")
    self.data=json.loads("".join(chunks[i] for i in expected))
    by_id={str(p.get("playerid")):p for p in self.data.get("players",[]) if p.get("playerid") is not None}
    for line in lines:
     if "FIFA22CA_STATUS|" not in line: continue
     try:
      tail=line.split("FIFA22CA_STATUS|",1)[1].split("|")
      pid=tail[1].split("=",1)[1]
      player=by_id.get(pid)
      if not player: continue
      for pair in "|".join(tail[2:]).split(";"):
       if "=" not in pair: continue
       key,value=pair.split("=",1);low=key.lower()
       try: parsed=float(value)
       except ValueError: parsed=value
       if "fitness" in low:player["fitness"]=parsed
       elif "stamina" in low:player["stamina"]=parsed
       elif "morale" in low:player["morale"]=parsed
       elif "sharpness" in low:player["sharpness"]=parsed
       elif "injur" in low:player["injured"]=str(value).lower() not in ("0","false","none","")
       elif "suspend" in low or "ban" in low:player["suspended"]=str(value).lower() not in ("0","false","none","")
     except (IndexError,ValueError): continue
   else:raise ValueError("Поддерживаются JSON, CSV и LOG/TXT из Live Editor")
   self.data["players"]=apply_rotation_fallback(self.data.get("players",[]))
   if any(float(p.get("minutes_played",0) or 0)>0 for p in self.data.get("players",[])):
    hist=save_rotation_snapshot(self.data.get("players",[]),self.data.get("current_date"))
    self.log(f"Обновлена локальная история ротации: {hist}")
    self.data["players"]=apply_rotation_fallback(self.data.get("players",[]))
   self.refresh();self.log(f"Загружен файл: {path.name}")
  except Exception as e:QMessageBox.critical(self,"Ошибка импорта",str(e))
 def refresh(self):
  ps=self.data.get("players",[]);self.club_title.setText(f'{self.data.get("club",{}).get("name","Unknown club")} | FIFA 22 Career')
  ovrs=[float(p["ovr"]) for p in ps if p.get("ovr") is not None]
  forms=[min(float(p[k]) for k in ("fitness","stamina","estimated_fitness") if p.get(k) is not None) for p in ps if any(p.get(k) is not None for k in ("fitness","stamina","estimated_fitness"))]
  avg=sum(ovrs)/len(ovrs) if ovrs else None;fit=sum(forms)/len(forms) if forms else None
  unavailable=sum(bool(p.get("injured") or p.get("suspended")) for p in ps)
  for w,v in zip(self.kpis,[len(ps),f"{avg:.1f}" if avg is not None else "Н/Д",f"{fit:.1f}" if fit is not None else "Н/Д",unavailable]):w.setText(str(v))
  rows=[{**p,"fitness_display":p.get("fitness",p.get("stamina",p.get("estimated_fitness","Н/Д"))),"status":"Травма" if p.get("injured") else "Дисквалификация" if p.get("suspended") else "Оценка ротации" if p.get("estimated_fitness") is not None and p.get("fitness") is None and p.get("stamina") is None else "Доступен"} for p in ps]
  self.fill(self.squad_table,rows,["name","position","ovr","potential","age","fitness_display","stamina","status"])
 def run_pre(self):
  r=recommend_lineup(self.data.get("players",[]),self.formation.currentText(),self.minfit.value())
  rows=[{"slot":x["slot"],"name":x["player"].get("name"),"ovr":x["player"].get("ovr"),"fitness":x["player"].get("fitness",x["player"].get("stamina",x["player"].get("estimated_fitness","Н/Д")) ),"score":x["score"]} for x in r["players"]]
  self.last_lineup=r["players"]
  self.fill(self.pre_table,rows,["slot","name","ovr","fitness","score"]);notes=opponent_notes(self.data.get("opponent",{}))
  if any(p.get("estimated_fitness") is not None for p in self.data.get("players",[])):notes.append("В расчёте есть локальная оценка ротации. Это не реальный Fitness из FIFA; проверяйте игроков вручную перед матчем.")
  if any(p.get("fitness") is None and p.get("stamina") is None and p.get("estimated_fitness") is None for p in self.data.get("players",[])):notes.append("У части игроков нет ни Fitness, ни Stamina, ни истории минут: они исключены из старта.")
  if r["missing_slots"]:notes.append("Не хватает игроков: "+", ".join(r["missing_slots"]))
  notes.append(f"Исключено из старта из-за травмы/дисквалификации/формы: {len(r['excluded'])}.")
  self.pre_notes.setPlainText("\n".join(notes));self.log("Выполнен предматчевый расчёт состава.")
 def export_lineup_lua(self):
  if not self.last_lineup:self.run_pre()
  try:
   path=export_lineup_command(self.last_lineup or [],self.formation.currentText(),self.data.get("club",{}).get("team_id"))
   self.log(f"Сформирована проверяемая Lua-команда: {path}")
   QMessageBox.information(self,"Lua-команда",f"Создан файл:\\n{path}\\n\\nСначала проверьте live_editor_schema.json и резервную копию карьеры. Затем вручную выполните файл через Lua Engine.")
  except Exception as e:QMessageBox.warning(self,"Состав не экспортирован",str(e))
 def check_memory(self):
  result=inspect_process();self.memory_status.setText("Процесс найден" if result.get("process_found") else "Нет подключения")
  self.log("Проверка памяти: "+result.get("reason",""))
  QMessageBox.information(self,"Проверка адресов памяти",json.dumps(result,ensure_ascii=False,indent=2))
 def open_youth_config(self):
  try:
   YouthMacro()
   os.startfile(str(BRIDGE/"youth_macro_config.json"))
   self.log("Открыта конфигурация макроса молодёжной академии.")
  except Exception as e:QMessageBox.warning(self,"Макрос молодёжки",str(e))
 def toggle_hotkey(self):
  if self.hotkey_service:
   self.hotkey_service.stop();self.hotkey_service=None
   self.log("Глобальная клавиша F8 отключена.")
   QMessageBox.information(self,"F8","Горячая клавиша отключена.");return
  try:
   self.hotkey_service=HotkeyService(lambda:self.hotkey_relay.triggered.emit(),"F8")
   self.hotkey_service.start()
   self.log("Глобальная клавиша F8 включена.")
   QMessageBox.information(self,"F8","F8 включена. Сначала откройте нужное меню FIFA 22 и убедитесь, что игра активна.")
  except Exception as e:self.hotkey_service=None;QMessageBox.warning(self,"F8",str(e))
 def run_armed_youth_macro(self):
  try:
   action=self.youth_action.currentData();macro=YouthMacro()
   ok=macro.run_action(action,lambda msg:QMessageBox.question(self,"Подтверждение макроса",msg,QMessageBox.Yes|QMessageBox.No)==QMessageBox.Yes)
   self.log(f"Макрос {action}: {'выполнен' if ok else 'отменён'}")
  except Exception as e:
   self.log("Макрос остановлен: "+str(e));QMessageBox.warning(self,"Макрос молодёжки",str(e))
 def closeEvent(self,event):
  if self.hotkey_service:self.hotkey_service.stop()
  event.accept()
 def run_transfers(self):
  ps=self.data.get("players",[]);g=squad_gaps(ps,self.formation.currentText());self.fill(self.transfer_table,g,["position","depth","best_ovr","backup_ovr","priority"])
  budget=float(self.data.get("club",{}).get("budget",0) or 0);targets=rank_transfers(self.data.get("transfer_pool",[]),g,budget)
  self.fill(self.target_table,targets,["name","position","ovr","potential","age","value","recommendation_score"]);self.log(f"Трансферный анализ: бюджет {budget:,.0f}; кандидатов {len(targets)}.")
 def run_youth(self):
  r=youth_priority(self.data.get("players",[]),self.data.get("youth_reports",[]));self.fill(self.youth_table,r["prospects"],["name","position","ovr","potential","age","value","youth_score"])
  gaps=r["future_positions"];text="Приоритетные позиции на горизонте 3 сезонов:\n"+("\n".join(f"{x['position']}: приоритет {x['priority']}" for x in gaps) or "Критических дефицитов не найдено")
  text+="\n\nАвтоматическая отправка скаутов и подписание юниоров не выполняются: приложение формирует список для подтверждения в игре."
  self.youth_notes.setPlainText(text);self.log("Обновлён анализ молодёжной академии.")
 def export_plan(self):
  ps=self.data.get("players",[]);form=self.formation.currentText();lineup=recommend_lineup(ps,form,self.minfit.value())
  plan={"created_at":datetime.now().isoformat(),"club":self.data.get("club",{}).get("name"),"recommended_formation":form,
   "lineup":[{"slot":x["slot"],"name":x["player"].get("name")} for x in lineup["players"]],
   "missing_slots":lineup["missing_slots"],"position_gaps":squad_gaps(ps,form),"note":"Recommendation only; no in-game action was executed."}
  target=BRIDGE/"outbox"/"recommendation_plan.json";target.parent.mkdir(parents=True,exist_ok=True);target.write_text(json.dumps(plan,ensure_ascii=False,indent=2),encoding="utf-8")
  self.log(f"План экспортирован: {target}");QMessageBox.information(self,"Экспорт",f"Файл сохранён:\n{target}")
def main():
 app=QApplication(sys.argv);app.setStyleSheet(DARK);app.setFont(QFont("Segoe UI",10));w=Assistant();w.show();sys.exit(app.exec())
if __name__=="__main__":main()
