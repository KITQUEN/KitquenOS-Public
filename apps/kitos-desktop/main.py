#!/usr/bin/env python3
"""kitquenOS file and shortcut desktop, hosted on a dedicated Hyprland workspace."""
import pathlib
import configparser
import json
import os
import subprocess
import sys
from PySide6.QtCore import Qt, QSize, QUrl, QFileSystemWatcher, QStandardPaths, QFileInfo, QPoint, QRect, QFile, QTimer, QEvent
from PySide6.QtGui import QIcon, QDesktopServices
from PySide6.QtWidgets import (QApplication, QWidget, QVBoxLayout, QLabel,
    QListWidget, QListWidgetItem, QListView, QFileIconProvider, QMenu,
    QInputDialog, QMessageBox, QHBoxLayout, QToolButton, QFrame, QLineEdit, QAbstractItemView, QStyledItemDelegate, QStyleOptionViewItem)

from kitos_i18n import tr, preferences

class DesktopIconDelegate(QStyledItemDelegate):
    def initStyleOption(self,option,index):
        super().initStyleOption(option,index)
        option.decorationPosition=QStyleOptionViewItem.Top
        option.displayAlignment=Qt.AlignHCenter|Qt.AlignBottom

class DesktopIconView(QListWidget):
    """Move selected icons as a bounded group without Qt's row-moving drop path."""
    def viewportEvent(self,event):
        if event.type()==QEvent.ToolTip:return True
        return super().viewportEvent(event)
    def mousePressEvent(self, event):
        super().mousePressEvent(event)
        self.drag_origin=event.position().toPoint()
        self.drag_items=[(item,self.visualItemRect(item).topLeft()) for item in self.selectedItems()] if self.itemAt(self.drag_origin) else []
        self.drag_moved=False

    def mouseMoveEvent(self,event):
        if event.buttons() & Qt.LeftButton and getattr(self,'drag_items',[]):
            delta=event.position().toPoint()-self.drag_origin
            if not self.drag_moved and delta.manhattanLength()<QApplication.startDragDistance():return
            self.drag_moved=True
            left=min(p.x() for _,p in self.drag_items);top=min(p.y() for _,p in self.drag_items)
            right=max(p.x()+self.gridSize().width() for _,p in self.drag_items)
            bottom=max(p.y()+self.gridSize().height() for _,p in self.drag_items)
            dx=max(-left,min(delta.x(),self.viewport().width()-right))
            dy=max(-top,min(delta.y(),self.viewport().height()-bottom))
            for item,point in self.drag_items:
                x=max(0,min(point.x()+dx,max(0,self.viewport().width()-self.gridSize().width())))
                y=max(0,min(point.y()+dy,max(0,self.viewport().height()-self.gridSize().height())))
                self.setPositionForIndex(QPoint(x,y),self.indexFromItem(item))
            event.accept();return
        super().mouseMoveEvent(event)

    def mouseReleaseEvent(self,event):
        moved=getattr(self,'drag_moved',False)
        items=getattr(self,'drag_items',[])
        self.drag_items=[]
        if moved:
            self.indexesMoved.emit([self.indexFromItem(item) for item,_ in items]);event.accept()
        else:super().mouseReleaseEvent(event)

def launch_app(command):
    if command[0] in ('dolphin', 'firefox', 'kitty', 'kitos-settings', 'gio'):
        command = ['kitos-launch', *command]
    subprocess.Popen(command, start_new_session=True)

def installed_apps():
    roots = [os.environ.get('XDG_DATA_HOME', str(pathlib.Path.home()/'.local/share'))]
    roots += os.environ.get('XDG_DATA_DIRS', '/usr/local/share:/usr/share').split(':')
    entries, seen = [], set()
    for root in roots:
        folder = pathlib.Path(root)/'applications'
        for path in sorted(folder.rglob('*.desktop')):
            ident = str(path.relative_to(folder)).replace(os.sep, '-')
            if ident in seen: continue
            seen.add(ident)
            parser = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                parser.read(path, encoding='utf-8')
                entry = parser['Desktop Entry']
                if entry.get('Type') != 'Application' or any(entry.get(k, '').lower() == 'true' for k in ('Hidden', 'NoDisplay')): continue
                name = entry.get('Name[pl]' if preferences().get('language','pl')=='pl' else 'Name', entry.get('Name', path.stem))
                terms = ' '.join(entry.get(k, '') for k in ('Name', 'GenericName', 'GenericName[pl]', 'Keywords', 'Keywords[pl]'))
                entries.append((name, entry.get('Icon', 'application-x-executable'), ['gio', 'launch', str(path)], terms))
            except (configparser.Error, OSError, KeyError, UnicodeError):
                continue
    return sorted(entries, key=lambda row: row[0].casefold())

class Desktop(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle(tr('Pulpit kitquenOS'))
        self.setWindowFlags(Qt.Window | Qt.FramelessWindowHint)
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.folder = pathlib.Path(QStandardPaths.writableLocation(QStandardPaths.DesktopLocation))
        self.folder.mkdir(parents=True, exist_ok=True)
        self.icons = QFileIconProvider()
        layout = QVBoxLayout(self)
        layout.setContentsMargins(12, 16, 12, 8)
        unified = preferences().get('unified_shell',False)
        if unified: layout.setContentsMargins(240, 22, 340, 8)
        self.grid = DesktopIconView()
        self.grid.setItemDelegate(DesktopIconDelegate(self.grid))
        self.grid.setViewMode(QListView.IconMode)
        self.grid.setResizeMode(QListView.Adjust)
        self.grid.setMovement(QListView.Free)
        self.grid.setDragDropMode(QAbstractItemView.NoDragDrop)
        self.grid.setHorizontalScrollBarPolicy(Qt.ScrollBarAlwaysOff)
        self.grid.setVerticalScrollBarPolicy(Qt.ScrollBarAlwaysOff)
        self.grid.setDefaultDropAction(Qt.MoveAction)
        self.grid.setSelectionMode(QAbstractItemView.ExtendedSelection)
        self.grid.setSelectionRectVisible(True)
        self.grid.indexesMoved.connect(self.save_icon_positions)
        self.positions_path = pathlib.Path.home()/'.config/kitos/desktop-icons.json'
        self.restoring_positions = False
        self.grid.setIconSize(QSize(48, 48))
        self.grid.setGridSize(QSize(120, 104))
        self.grid.setWordWrap(True)
        self.grid.setStyleSheet('''QListWidget { background: transparent; border: none; color: white; }
            QListWidget::item { padding: 6px; border-radius: 10px; }
            QListWidget::item:selected { background: rgba(150,150,190,90); }
            QListWidget::item:hover { background: rgba(150,150,190,50); }''')
        self.grid.itemActivated.connect(self.open_item)
        self.grid.setContextMenuPolicy(Qt.CustomContextMenu)
        self.grid.customContextMenuRequested.connect(self.menu)
        layout.addWidget(self.grid)
        dock_row = QHBoxLayout()
        dock_row.addStretch()
        dock = QFrame()
        dock.setObjectName('dock')
        dock.setVisible(not unified)
        dock.setStyleSheet('''QFrame#dock { background: rgba(26,30,44,242); border: 1px solid rgba(220,220,255,55); border-radius: 8px; }
            QToolButton { border: none; border-radius: 5px; padding: 8px; background: transparent; }
            QToolButton:hover { background: rgba(220,220,255,40); }''')
        buttons = QHBoxLayout(dock)
        buttons.setContentsMargins(10, 6, 10, 6)
        start = QToolButton()
        start.setIcon(QIcon('/usr/share/kitos/logo-dock.png'))
        start.setIconSize(QSize(30, 30))
        start.setToolTip(tr('Menu kitquenOS'))
        start.clicked.connect(lambda: self.start_menu(start))
        buttons.addWidget(start)
        for label, icon, command in [(tr('Pliki'), 'system-file-manager', ['dolphin']),
                                    (tr('Przeglądarka'), 'firefox', ['firefox']),
                                    ('Terminal', 'utilities-terminal', ['kitty']),
                                    (tr('Ustawienia'), 'preferences-system', ['kitos-settings'])]:
            button = QToolButton()
            button.setIcon(QIcon.fromTheme(icon))
            button.setIconSize(QSize(30, 30))
            button.setToolTip(label)
            button.clicked.connect(lambda checked=False, cmd=command: launch_app(cmd))
            buttons.addWidget(button)
        dock_row.addWidget(dock)
        dock_row.addStretch()
        layout.addLayout(dock_row)
        self.watcher = QFileSystemWatcher([str(self.folder)])
        self.watcher.directoryChanged.connect(self.refresh)
        self.refresh()

    def start_menu(self, button):
        self.start_panel = QFrame(self, Qt.Popup | Qt.FramelessWindowHint)
        panel = self.start_panel
        panel.setObjectName('startPanel')
        panel.setFixedSize(500, 540)
        panel.setStyleSheet('''QFrame#startPanel {background: #202536; border: 1px solid #525c78; border-radius: 12px;}
            QLabel {color: #edf2ff; font-size: 17px; border: none;}
            QLineEdit {background: #151a28; color: white; border: 1px solid #566482; border-bottom: 2px solid #89b4fa; border-radius: 6px; padding: 12px;}
            QListWidget {background: transparent; color: #edf2ff; border: none;}
            QListWidget::item {padding: 10px; border-radius: 6px;}
            QListWidget::item:hover, QListWidget::item:selected {background: #38415a;}''')
        box = QVBoxLayout(panel)
        box.setContentsMargins(24, 24, 24, 24)
        box.setSpacing(16)
        box.addWidget(QLabel('kitquenOS'))
        search = QLineEdit()
        search.setPlaceholderText(tr('Wyszukaj aplikację…'))
        box.addWidget(search)
        heading = QLabel(tr('Przypięte'))
        box.addWidget(heading)
        apps = QListWidget()
        apps.setViewMode(QListView.IconMode)
        apps.setIconSize(QSize(32, 32))
        apps.setGridSize(QSize(138, 90))
        apps.setMovement(QListView.Static)
        apps.setResizeMode(QListView.Adjust)
        apps.setWordWrap(True)
        pinned = [
            (tr('Pliki'), 'system-file-manager', ['dolphin']),
            ('Internet', 'firefox', ['firefox']),
            ('Terminal', 'utilities-terminal', ['kitty']),
            (tr('Ustawienia'), 'preferences-system', ['kitos-settings']),
            (tr('Schowane okna'), 'view-restore', ['kitos-window-action', 'restore']),
            (tr('Aplikacje'), 'view-app-grid', ['kitos-spotlight']),
            (tr('Kosz'), 'user-trash', ['dolphin', 'trash:/'])]
        catalog = installed_apps()
        def populate(text=''):
            apps.clear()
            heading.setText(tr('Wyniki wyszukiwania') if text.strip() else tr('Przypięte'))
            rows = [row[:3] for row in catalog if all(word in (row[0]+' '+row[3]).casefold() for word in text.casefold().split())] if text.strip() else pinned
            for name, icon, cmd in rows:
                item = QListWidgetItem(QIcon(icon) if icon.startswith('/') else QIcon.fromTheme(icon), name)
                item.setData(Qt.UserRole, cmd)
                apps.addItem(item)
            if not rows: heading.setText(tr('Brak pasujących aplikacji'))
            if apps.count(): apps.setCurrentRow(0)
        def launch(item):
            panel.close()
            launch_app(item.data(Qt.UserRole))
        apps.itemClicked.connect(launch)
        apps.itemActivated.connect(launch)
        search.returnPressed.connect(lambda: launch(apps.currentItem()) if apps.currentItem() else None)
        search.textChanged.connect(populate)
        populate()
        box.addWidget(apps)
        power = QToolButton()
        power.setText(tr('⏻  Zasilanie i sesja'))
        power.setStyleSheet('color: #edf2ff; background: #31394f; padding: 10px; border-radius: 6px;')
        power.clicked.connect(lambda: self.power_menu(power))
        box.addWidget(power)
        panel.move(self.mapToGlobal(QPoint((self.width()-panel.width())//2, self.height()-panel.height()-78)))
        panel.show()
        search.setFocus()

    def resizeEvent(self,event):
        super().resizeEvent(event)
        if hasattr(self,'positions_path'):QTimer.singleShot(0,self.restore_icon_positions)

    def power_menu(self, button):
        menu = QMenu(self)
        for title, command in [(tr('Zablokuj ekran'), ['loginctl', 'lock-session']),
                               (tr('Uśpij'), ['systemctl', 'suspend']),
                               (tr('Wyloguj'), ['hyprctl', 'dispatch', 'hl.dsp.exit()']),
                               (tr('Uruchom ponownie'), ['systemctl', 'reboot']),
                               (tr('Wyłącz komputer'), ['systemctl', 'poweroff'])]:
            menu.addAction(title, lambda checked=False, t=title, c=command: self.power_action(t, c))
        menu.exec(button.mapToGlobal(QPoint(0, 0))-QPoint(0, menu.sizeHint().height()))

    def power_action(self, title, command):
        if command[0] != 'loginctl' and QMessageBox.question(self, title, title+'?', QMessageBox.Yes | QMessageBox.No, QMessageBox.No) != QMessageBox.Yes:
            return
        subprocess.Popen(command, start_new_session=True)

    def refresh(self, *_):
        self.grid.clear()
        for label, icon, command in [(tr('Pliki'), 'system-file-manager', ['dolphin']),
                                    (tr('Kosz'), 'user-trash', ['dolphin', 'trash:/']),
                                    ('Terminal', 'utilities-terminal', ['kitty']),
                                    (tr('Ustawienia'), 'preferences-system', ['kitos-settings'])]:
            item = QListWidgetItem(QIcon.fromTheme(icon), label)
            item.setData(Qt.UserRole, command)
            self.grid.addItem(item)

        for path in sorted(self.folder.iterdir(), key=lambda p: (not p.is_dir(), p.name.lower())):
            if path.name.startswith('.'): continue
            item = QListWidgetItem(self.icons.icon(QFileInfo(str(path))), path.name)
            item.setData(Qt.UserRole, str(path))
            item.setToolTip(str(path))
            self.grid.addItem(item)
        QTimer.singleShot(0, self.restore_icon_positions)

    def icon_key(self, item):
        target = item.data(Qt.UserRole)
        return json.dumps(target, ensure_ascii=False) if isinstance(target, list) else str(target)

    def save_icon_positions(self, *_):
        if self.restoring_positions: return
        positions = {}
        for row in range(self.grid.count()):
            item = self.grid.item(row)
            rect = self.grid.visualItemRect(item)
            positions[self.icon_key(item)] = [rect.x()+self.grid.horizontalScrollBar().value(), rect.y()+self.grid.verticalScrollBar().value()]
        self.positions_path.parent.mkdir(parents=True, exist_ok=True)
        temporary = self.positions_path.with_suffix('.tmp')
        temporary.write_text(json.dumps(positions, ensure_ascii=False), encoding='utf-8')
        temporary.replace(self.positions_path)

    def restore_icon_positions(self):
        try:
            positions = json.loads(self.positions_path.read_text(encoding='utf-8'))
        except (OSError, ValueError): return
        if not isinstance(positions, dict): return
        self.restoring_positions = True
        try:
            occupied=[]
            for row in range(self.grid.count()):
                item = self.grid.item(row)
                point = positions.get(self.icon_key(item))
                if not isinstance(point, list) or len(point) != 2 or not all(type(v) is int for v in point): continue
                x = max(0, min(point[0], max(0, self.grid.viewport().width()-120)))
                y = max(0, min(point[1], max(0, self.grid.viewport().height()-104)))
                rect=QRect(x,y,120,104)
                if any(rect.intersects(other) for other in occupied):
                    cols=max(1,self.grid.viewport().width()//120)
                    for slot in range(max(self.grid.count()*2,cols)):
                        candidate=QRect((slot%cols)*120,(slot//cols)*104,120,104)
                        if candidate.bottom()<self.grid.viewport().height() and not any(candidate.intersects(other) for other in occupied):
                            rect=candidate;x,y=rect.x(),rect.y();break
                occupied.append(rect)
                self.grid.setPositionForIndex(QPoint(x,y), self.grid.indexFromItem(item))
        finally:
            self.restoring_positions = False
    def open_item(self, item):
        target = item.data(Qt.UserRole)
        if isinstance(target, list):
            launch_app(target)
        else:
            QDesktopServices.openUrl(QUrl.fromLocalFile(target))

    def menu(self, point):
        menu = QMenu(self)
        item = self.grid.itemAt(point)
        target = item.data(Qt.UserRole) if item else None
        if isinstance(target, str):
            menu.addAction(tr('Przenieś do Kosza'), lambda: self.trash_file(target))
        menu.addAction(tr('Otwórz folder pulpitu'), lambda: QDesktopServices.openUrl(QUrl.fromLocalFile(str(self.folder))))
        menu.addAction(tr('Nowy folder'), self.new_folder)
        menu.addAction(tr('Odśwież'), self.refresh)
        menu.exec(self.grid.mapToGlobal(point))

    def trash_file(self, target):
        result = QFile.moveToTrash(target)
        success = result[0] if isinstance(result, tuple) else result
        if not success:
            QMessageBox.warning(self, tr('Kosz'), tr('Nie udało się przenieść pliku do Kosza.'))
        self.refresh()

    def new_folder(self):
        name, accepted = QInputDialog.getText(self, tr('Nowy folder'), tr('Nazwa:'))
        if not accepted or not name: return
        if name in ('.', '..') or '/' in name or '\\' in name:
            QMessageBox.warning(self, tr('Nazwa folderu'), tr('Wpisz nazwę bez ukośników.'))
            return
        try:
            (self.folder/name).mkdir()
        except OSError as error:
            QMessageBox.warning(self, tr('Nie można utworzyć folderu'), str(error))


if __name__ == '__main__':
    app = QApplication(sys.argv)
    QIcon.setThemeName('Papirus-Dark')
    QIcon.setFallbackThemeName('breeze')
    app.setDesktopFileName('org.kitos.desktop')
    app.setApplicationName('kitos-desktop')
    desktop = Desktop()
    desktop.resize(1200, 760)
    desktop.show()
    sys.exit(app.exec())
