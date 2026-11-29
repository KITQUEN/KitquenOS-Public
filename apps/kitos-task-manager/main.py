#!/usr/bin/env python3
"""kitquenOS process viewer. Process termination always requires a user confirmation."""
import os,pathlib,signal,sys
from PySide6.QtCore import Qt,QTimer
from PySide6.QtWidgets import QApplication,QWidget,QVBoxLayout,QHBoxLayout,QLabel,QLineEdit,QTableWidget,QTableWidgetItem,QPushButton,QMessageBox,QHeaderView,QAbstractItemView
from kitos_i18n import preferences

def t(pl,en):return en if preferences().get('language')=='en' else pl

def snapshot(root=pathlib.Path('/proc')):
    ticks=list(map(int,(root/'stat').read_text().splitlines()[0].split()[1:9]))
    memory={line.split(':')[0]:int(line.split()[1]) for line in (root/'meminfo').read_text().splitlines()}
    processes=[]
    for path in root.iterdir():
        if not path.name.isdigit():continue
        try:
            raw=(path/'stat').read_text();end=raw.rfind(')');fields=raw[end+2:].split()
            processes.append({'pid':int(path.name),'name':raw[raw.index('(')+1:end],
                'state':fields[0],'ticks':int(fields[11])+int(fields[12]),'start':int(fields[19]),
                'memory':max(0,int(fields[21]))*os.sysconf('SC_PAGE_SIZE')/1048576,'uid':path.stat().st_uid})
        except (OSError,ValueError,IndexError):continue
    return {'total':sum(ticks),'idle':ticks[3]+ticks[4],
        'memory':100*(1-memory['MemAvailable']/memory['MemTotal']),'processes':processes}

class NumberItem(QTableWidgetItem):
    def __init__(self,text,value):super().__init__(text);self.setData(Qt.UserRole,value)
    def __lt__(self,other):return self.data(Qt.UserRole)<other.data(Qt.UserRole)

class TaskManager(QWidget):
    def __init__(self):
        super().__init__();self.setWindowTitle(t('Menedżer zadań kitquenOS','kitquenOS Task Manager'));self.resize(900,620)
        self.previous=None;self.rows={}
        self.setStyleSheet('''QWidget{background:#1b2028;color:#edf1f7;font:11pt "Noto Sans";}
            QLineEdit,QTableWidget{background:#141920;border:1px solid #3d495a;border-radius:7px;}
            QLineEdit{padding:10px;} QHeaderView::section{background:#283240;border:0;padding:9px;}
            QTableWidget::item:selected{background:#435772;} QPushButton{background:#344255;border:1px solid #52647b;border-radius:7px;padding:9px 16px;}
            QPushButton:disabled{color:#6f7e91;}''')
        box=QVBoxLayout(self);box.setContentsMargins(22,20,22,20);box.setSpacing(14)
        heading=QLabel(t('Menedżer zadań','Task Manager'));heading.setStyleSheet('font-size:23px;font-weight:600;');box.addWidget(heading)
        self.summary=QLabel();box.addWidget(self.summary)
        self.search=QLineEdit();self.search.setPlaceholderText(t('Szukaj procesu lub PID…','Search process or PID…'));self.search.textChanged.connect(self.filter_rows);box.addWidget(self.search)
        self.table=QTableWidget(0,5);self.table.setHorizontalHeaderLabels([t('Proces','Process'),'PID','CPU',t('Pamięć','Memory'),t('Stan','State')])
        self.table.setSelectionBehavior(QAbstractItemView.SelectRows);self.table.setSelectionMode(QAbstractItemView.SingleSelection)
        self.table.setEditTriggers(QAbstractItemView.NoEditTriggers);self.table.verticalHeader().hide()
        self.table.horizontalHeader().setSectionResizeMode(0,QHeaderView.Stretch)
        for col in range(1,5):self.table.horizontalHeader().setSectionResizeMode(col,QHeaderView.ResizeToContents)
        self.table.setSortingEnabled(True);self.table.sortItems(2,Qt.DescendingOrder);box.addWidget(self.table,1)
        footer=QHBoxLayout();self.status=QLabel();footer.addWidget(self.status,1)
        refresh=QPushButton(t('Odśwież','Refresh'));refresh.clicked.connect(self.refresh);footer.addWidget(refresh)
        self.end=QPushButton(t('Zakończ zadanie','End task'));self.end.clicked.connect(self.end_task);footer.addWidget(self.end);box.addLayout(footer)
        self.timer=QTimer(self);self.timer.timeout.connect(self.refresh);self.timer.start(2000);self.refresh()

    def selected_pid(self):
        row=self.table.currentRow()
        return self.table.item(row,1).data(Qt.UserRole) if row>=0 and self.table.item(row,1) else None

    def refresh(self):
        selected=self.selected_pid()
        try:current=snapshot()
        except OSError as error:self.status.setText(str(error));return
        old=self.previous or current;delta=current['total']-old['total'];cpu=100*(1-(current['idle']-old['idle'])/delta) if delta>0 else 0
        self.summary.setText(f"CPU  {max(0,min(100,cpu)):.0f}%    ·    RAM  {current['memory']:.0f}%    ·    {len(current['processes'])} "+t('procesów','processes'))
        previous={(p['pid'],p['start']):p for p in old['processes']};self.rows={p['pid']:p for p in current['processes']}
        self.table.setSortingEnabled(False);self.table.setRowCount(len(current['processes']))
        for row,p in enumerate(current['processes']):
            before=previous.get((p['pid'],p['start']),p);usage=max(0,(p['ticks']-before['ticks'])/delta*100) if delta>0 else 0
            items=[QTableWidgetItem(p['name']),NumberItem(str(p['pid']),p['pid']),NumberItem(f'{usage:.1f}%',usage),NumberItem(f"{p['memory']:.1f} MB",p['memory']),QTableWidgetItem(p['state'])]
            for col,item in enumerate(items):self.table.setItem(row,col,item)
        self.table.setSortingEnabled(True)
        for row in range(self.table.rowCount()):
            if self.table.item(row,1).data(Qt.UserRole)==selected:self.table.selectRow(row);break
        self.previous=current;self.filter_rows()

    def filter_rows(self):
        query=self.search.text().casefold().strip()
        for row in range(self.table.rowCount()):self.table.setRowHidden(row,bool(query and query not in (self.table.item(row,0).text()+' '+self.table.item(row,1).text()).casefold()))

    def end_task(self):
        pid=self.selected_pid();process=self.rows.get(pid)
        if process is None:return
        if pid<=1 or process['uid']!=os.getuid():
            QMessageBox.information(self,t('Proces systemowy','System process'),t('Możesz kończyć zadania swojego konta.','You can end tasks belonging to your account.'));return
        title=t('Zakończyć zadanie?','End task?')
        question=f"{process['name']} (PID {pid})\n\n"+t('Niezapisane zmiany mogą zostać utracone.','Unsaved changes may be lost.')
        if QMessageBox.question(self,title,question,QMessageBox.Yes|QMessageBox.No,QMessageBox.No)!=QMessageBox.Yes:return
        try:
            current=next((p for p in snapshot()['processes'] if p['pid']==pid),None)
            if current and current['start']==process['start']:os.kill(pid,signal.SIGTERM)
        except OSError as error:QMessageBox.warning(self,title,str(error))
        self.refresh()

if __name__=='__main__':
    app=QApplication(sys.argv);app.setDesktopFileName('kitos-task-manager')
    window=TaskManager();window.show();sys.exit(app.exec())
