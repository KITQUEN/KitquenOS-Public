#!/usr/bin/env python3
import json, subprocess, sys
from PySide6.QtCore import QProcess
from PySide6.QtWidgets import (QApplication,QWidget,QVBoxLayout,QFormLayout,QLabel,QComboBox,QLineEdit,QPushButton,QPlainTextEdit,QMessageBox)

class Installer(QWidget):
    def __init__(self):
        super().__init__(); self.setWindowTitle('Zainstaluj kitquenOS 1.7 Alpha'); self.resize(760,640)
        box=QVBoxLayout(self); title=QLabel('kitquenOS 1.7 Alpha — instalacja'); title.setStyleSheet('font-size:25px;font-weight:bold'); box.addWidget(title)
        text=QLabel('Instalacja UEFI na pustym dysku (minimum 32 GiB).\nWybrany dysk zostanie podzielony i sformatowany. Dyski zawierające dane są blokowane.'); text.setWordWrap(True); box.addWidget(text)
        form=QFormLayout(); box.addLayout(form)
        self.disk=QComboBox(); self.disk.addItem('Wybierz pusty dysk…','')
        data=json.loads(subprocess.check_output(['lsblk','-J','-b','-o','PATH,TYPE,SIZE,MODEL,MOUNTPOINTS']))
        for d in data['blockdevices']:
            if d['type']=='disk' and not d.get('children') and not any(d.get('mountpoints') or []) and int(d['size'])>=32*1024**3:
                self.disk.addItem(f"{d['path']} — {int(d['size'])/1024**3:.0f} GiB — {d.get('model','')}",d['path'])
        self.user=QLineEdit(); self.host=QLineEdit('kitos'); self.password=QLineEdit(); self.password.setEchoMode(QLineEdit.Password)
        self.again=QLineEdit(); self.again.setEchoMode(QLineEdit.Password); self.confirm=QLineEdit(); self.confirm.setPlaceholderText('np. /dev/sda')
        for label,w in [('Dysk docelowy',self.disk),('Nazwa użytkownika',self.user),('Nazwa komputera',self.host),('Hasło (min. 8 znaków)',self.password),('Powtórz hasło',self.again),('Potwierdź ścieżkę dysku',self.confirm)]: form.addRow(label,w)
        self.start=QPushButton('Zainstaluj kitquenOS'); self.start.clicked.connect(self.install); box.addWidget(self.start)
        self.log=QPlainTextEdit(); self.log.setReadOnly(True); box.addWidget(self.log)
        self.process=QProcess(self); self.process.setProcessChannelMode(QProcess.MergedChannels); self.process.readyReadStandardOutput.connect(self.output); self.process.finished.connect(self.finished)
    def install(self):
        disk=self.disk.currentData()
        if not disk or self.confirm.text()!=disk: QMessageBox.warning(self,'Dysk','Wybierz dysk i wpisz jego dokładną ścieżkę.'); return
        if self.password.text()!=self.again.text() or len(self.password.text())<8: QMessageBox.warning(self,'Hasło','Hasła muszą być identyczne i mieć co najmniej 8 znaków.'); return
        if QMessageBox.question(self,'Potwierdzenie formatowania',f'Sformatować pusty dysk {disk} i zainstalować kitquenOS?',QMessageBox.Yes|QMessageBox.No,QMessageBox.No)!=QMessageBox.Yes: return
        req={'disk':disk,'confirmation':disk,'username':self.user.text(),'hostname':self.host.text(),'password':self.password.text()}
        self.start.setEnabled(False); self.process.start('pkexec',['/usr/local/lib/kitos/installer-backend'])
        if not self.process.waitForStarted(5000): self.start.setEnabled(True); QMessageBox.warning(self,'Błąd','Nie uruchomiono instalatora.'); return
        self.process.write(json.dumps(req).encode()); self.process.closeWriteChannel(); self.password.clear(); self.again.clear()
    def output(self): self.log.appendPlainText(bytes(self.process.readAllStandardOutput()).decode(errors='replace'))
    def finished(self,code,status):
        self.start.setEnabled(True)
        if code==0: QMessageBox.information(self,'Gotowe','kitquenOS został zainstalowany. Wyłącz komputer, odłącz ISO i uruchom system z dysku.')
        else: QMessageBox.warning(self,'Instalacja przerwana','Sprawdź dziennik. Nie deklarujemy zakończenia instalacji.')

if __name__=='__main__':
    app=QApplication(sys.argv); app.setStyleSheet('QWidget{background:#14141b;color:#eee;font-size:13px} QLineEdit,QComboBox,QPushButton{padding:9px;background:#292331;border:1px solid #6e5b83;border-radius:4px}'); w=Installer(); w.show(); sys.exit(app.exec())
