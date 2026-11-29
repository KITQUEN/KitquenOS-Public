#!/usr/bin/env python3
import hashlib, json, os, pathlib, re, shutil, subprocess, sys
from PySide6.QtCore import Qt, QSize, QIODevice, QSaveFile, QUrl, QMimeData, QProcess, QTimer
from PySide6.QtGui import QPixmap, QIcon, QImageReader, QDrag, QColor, QPainter, QPainterPath, QPen
from PySide6.QtWidgets import (QApplication, QWidget, QHBoxLayout, QVBoxLayout, QListWidget,
    QStackedWidget, QLabel, QPushButton, QFileDialog, QMessageBox, QComboBox, QLineEdit, QCheckBox, QDoubleSpinBox,
    QListView, QListWidgetItem, QSpinBox, QScrollArea, QDialog, QKeySequenceEdit, QStyledItemDelegate, QStyle)

STYLE = '''
QWidget { color:#f3f0e9; font:11pt "Noto Sans"; }
QWidget#settings, QScrollArea, QWidget#settingsPage, QDialog { background:#202020; border:0; }
QComboBox QAbstractItemView { background:#2b2b2b; selection-background-color:#47443d; }
QWidget#sidebar { background:#272727; border-radius:12px; }
QListWidget { background:#272727; border:0; outline:0; }
QListWidget::item { padding:8px 10px; border-radius:6px; }
QListWidget::item:hover { background:#333331; }
QListWidget::item:selected { background:#42413d; color:#fffaf0; }
QListWidget#wallpapers { background:#282828; padding:4px; border-radius:8px; }
QListWidget#wallpapers::item { padding:4px; }
QPushButton,QComboBox,QLineEdit,QSpinBox,QDoubleSpinBox { background:#303030; border:1px solid #494844; border-radius:7px; padding:8px 11px; }
QPushButton { text-align:left; }
QPushButton:hover { background:#3b3a36; }
QPushButton:focus,QComboBox:focus,QLineEdit:focus { border-color:#c5bead; }
QLabel#title { font-size:22pt; font-weight:600; }
QLabel#description { color:#c7c2b7; }
QLabel#brand { font-size:15pt; font-weight:600; }
'''

from kitos_i18n import tr, preferences, save_preferences

IDLE_CONFIG = pathlib.Path.home()/'.config/hypr/hypridle.conf'
IDLE_LOGOUT = re.compile(r'listener\s*\{[^{}]*\bon-timeout\s*=\s*(?:loginctl lock-session|kitos-lock)\s*[^{}]*\}')

SHORTCUT_FILE = pathlib.Path.home()/'.config/hypr/kitlean-shortcuts.lua'
SHORTCUT_ACTIONS = {
    'workspace1': ('Przejdź na pulpit 1', 'Go to desktop 1', 'kitos-workspace select 1'),
    'workspace2': ('Przejdź na pulpit 2', 'Go to desktop 2', 'kitos-workspace select 2'),
    'files': ('Otwórz Pliki', 'Open Files', 'kitos-shell-action files'),
    'browser': ('Otwórz przeglądarkę', 'Open browser', 'kitos-shell-action browser'),
    'terminal': ('Otwórz terminal', 'Open terminal', 'kitos-shell-action terminal'),
    'spotlight': ('Otwórz Spotlight', 'Open Spotlight', 'kitos-spotlight'),
    'settings': ('Otwórz Ustawienia', 'Open Settings', 'kitos-shell-action settings'),
    'tasks': ('Otwórz Menedżera zadań', 'Open Task Manager', 'kitos-shell-action task-manager'),
}
SHORTCUT_MODS = {'Ctrl': (4, 'CTRL'), 'Alt': (8, 'ALT'), 'Shift': (1, 'SHIFT'), 'Meta': (64, 'SUPER')}
SHORTCUT_DESCRIPTION = '[Kitlean Shortcuts] '
SHORTCUT_PREFIX_DESCRIPTION = '[Kitlean Prefix] '


def shortcut_binding(sequence, allow_plain=False):
    parts = sequence.split('+')
    key = parts.pop().upper()
    if (not parts and not allow_plain) or any(part not in SHORTCUT_MODS for part in parts) or len(parts) != len(set(parts)):
        raise ValueError('Użyj kombinacji z Ctrl, Alt, Shift lub Super. / Use a modifier key.')
    if not re.fullmatch(r'[A-Z0-9]|F(?:[1-9]|1[0-2])|SPACE|ESC|RETURN|ENTER|TAB', key):
        raise ValueError('Wybierz literę, cyfrę lub obsługiwany klawisz. / Choose a supported key.')
    key = {'ESC': 'Escape', 'RETURN': 'Return', 'ENTER': 'Return'}.get(key, key)
    return sum(SHORTCUT_MODS[part][0] for part in parts), key, ' + '.join(
        [name for part, (_, name) in SHORTCUT_MODS.items() if part in parts] + [key])


def shortcut_config(records, bindings):
    occupied = {(entry.get('modmask'), str(entry.get('key', '')).upper()) for entry in bindings
                if not str(entry.get('description', '')).startswith((SHORTCUT_DESCRIPTION, SHORTCUT_PREFIX_DESCRIPTION))}
    lines = ['-- ' + json.dumps(records, ensure_ascii=True)]
    sequences = {}
    singles = set()
    for record in records:
        strokes = record['sequence'].split(', ')
        if len(strokes) not in (1, 2):
            raise ValueError('Skrót może mieć najwyżej dwa kroki. / A shortcut can have up to two steps.')
        mask, key, chord = shortcut_binding(strokes[0], allow_plain=len(strokes) == 2)
        identity = (mask, key.upper())
        if identity in occupied or identity in singles:
            raise ValueError(f'{chord} — skrót jest już zajęty / shortcut already in use')
        command = ' && '.join(SHORTCUT_ACTIONS[action][2] for action in record['actions'])
        if len(strokes) == 1:
            if identity in sequences:
                raise ValueError(f'{chord} — to początek innego skrótu / this starts another shortcut')
            singles.add(identity)
            lines.append(f"hl.bind('{chord}', hl.dsp.exec_cmd('{command}'), "
                         f"{{description='{SHORTCUT_DESCRIPTION}{chord}'}})")
            continue
        second_mask, _, second = shortcut_binding(strokes[1], allow_plain=True)
        _, options = sequences.setdefault(identity, (chord, {}))
        if second in options:
            raise ValueError(f'{chord}, {second} — skrót jest już zajęty / shortcut already in use')
        options[second] = (second_mask, command)

    if sequences:
        lines.append('local kitlean_generation = 0')
    for number, ((mask, _), (first, options)) in enumerate(sequences.items()):
        name = f'kitlean_sequence_{number}'
        pass_first = 'false' if mask else 'true'
        lines.extend([
            f"hl.bind('{first}', function()",
            '    kitlean_generation = kitlean_generation + 1',
            '    local generation = kitlean_generation',
            f"    hl.dispatch(hl.dsp.submap('{name}'))",
            '    hl.timer(function()',
            "        if generation == kitlean_generation then hl.dispatch(hl.dsp.submap('reset')) end",
            '    end, {timeout=800, type="oneshot"})',
            f"end, {{release=true, non_consuming={pass_first}, description='{SHORTCUT_PREFIX_DESCRIPTION}{first}'}})",
            f"hl.define_submap('{name}', function()",
        ])
        for second, (second_mask, command) in options.items():
            pass_second = 'false' if second_mask else 'true'
            lines.extend([
                f"    hl.bind('{second}', function()",
                '        kitlean_generation = kitlean_generation + 1',
                "        hl.dispatch(hl.dsp.submap('reset'))",
                f"        hl.exec_cmd('{command}')",
                f"    end, {{non_consuming={pass_second}, description='{SHORTCUT_DESCRIPTION}{first}, {second}'}})",
            ])
        lines.extend([
            "    hl.bind('catchall', function()",
            '        kitlean_generation = kitlean_generation + 1',
            "        hl.dispatch(hl.dsp.submap('reset'))",
            '    end, {non_consuming=true, ignore_mods=true})',
            'end)',
        ])
    return '\n'.join(lines) + '\n'


def write_shortcuts(records):
    bindings = json.loads(subprocess.check_output(['hyprctl', '-j', 'binds'], text=True, timeout=5))
    payload = shortcut_config(records, bindings).encode()
    SHORTCUT_FILE.parent.mkdir(parents=True, exist_ok=True)
    previous = SHORTCUT_FILE.read_bytes() if SHORTCUT_FILE.exists() else None

    def commit(payload):
        target = QSaveFile(str(SHORTCUT_FILE))
        if not target.open(QIODevice.OpenModeFlag.WriteOnly) or target.write(payload) != len(payload) or not target.commit():
            raise OSError(target.errorString())

    commit(payload)
    try:
        subprocess.run(['hyprctl', 'reload'], check=True, timeout=5, capture_output=True)
        active = json.loads(subprocess.check_output(['hyprctl', '-j', 'binds'], text=True, timeout=5))
        if sum(str(entry.get('description', '')).startswith(SHORTCUT_DESCRIPTION) for entry in active) != len(records):
            raise ValueError('Hyprland nie wczytał skrótów. / Hyprland did not load the shortcuts.')
    except (ValueError, OSError, subprocess.SubprocessError):
        if previous is None:
            SHORTCUT_FILE.unlink(missing_ok=True)
        else:
            commit(previous)
        subprocess.run(['hyprctl', 'reload'], timeout=5, capture_output=True)
        raise


BLOCK_MIME = 'application/x-kitlean-action'


def block_color(action):
    if action.startswith('workspace'):
        return '#315b52'
    if action in ('spotlight', 'settings', 'tasks'):
        return '#38536c'
    return '#79512d'


class BlockLibrary(QListWidget):
    def startDrag(self, supported_actions):
        item = self.currentItem()
        action = item.data(Qt.ItemDataRole.UserRole) if item else None
        if action in SHORTCUT_ACTIONS:
            mime = QMimeData()
            mime.setData(BLOCK_MIME, action.encode('ascii'))
            drag = QDrag(self)
            drag.setMimeData(mime)
            drag.exec(Qt.DropAction.CopyAction)


class BlockShape(QStyledItemDelegate):
    def paint(self, painter, option, index):
        action = index.data(Qt.ItemDataRole.UserRole)
        if action not in SHORTCUT_ACTIONS:
            super().paint(painter, option, index)
            return
        rect = option.rect.adjusted(9, 2, -14, -7)
        if rect.width() < 80:
            super().paint(painter, option, index)
            return
        x, y, right, bottom = rect.left(), rect.top(), rect.right(), rect.bottom()
        shape = QPainterPath()
        shape.moveTo(x, y)
        for px, py in ((x+22,y), (x+28,y+5), (x+45,y+5), (x+51,y),
                       (right,y), (right,bottom), (x+51,bottom),
                       (x+45,bottom+5), (x+28,bottom+5), (x+22,bottom), (x,bottom)):
            shape.lineTo(px, py)
        shape.closeSubpath()
        painter.save()
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        painter.fillPath(shape, QColor(block_color(action)))
        if option.state & QStyle.StateFlag.State_Selected:
            painter.setPen(QPen(QColor('#f5dcc3'), 1.5))
            painter.drawPath(shape)
        painter.setPen(QColor('#fff5e9'))
        label = rect.adjusted(13, 4, -10, 0)
        text = option.fontMetrics.elidedText(index.data(), Qt.TextElideMode.ElideRight, label.width())
        painter.drawText(label, Qt.AlignmentFlag.AlignVCenter, text)
        painter.restore()


class BlockWorkspace(QListWidget):
    def __init__(self, add_block):
        super().__init__()
        self.add_block = add_block
        self.setDragDropMode(QListWidget.DragDropMode.DragDrop)
        self.setDefaultDropAction(Qt.DropAction.MoveAction)
        self.setDropIndicatorShown(True)
        self.setSpacing(0)
        self.setItemDelegate(BlockShape(self))

    def dragEnterEvent(self, event):
        if isinstance(event.source(), BlockLibrary) and event.mimeData().hasFormat(BLOCK_MIME):
            event.acceptProposedAction()
        else:
            super().dragEnterEvent(event)

    def dragMoveEvent(self, event):
        if isinstance(event.source(), BlockLibrary) and event.mimeData().hasFormat(BLOCK_MIME):
            event.acceptProposedAction()
        else:
            super().dragMoveEvent(event)

    def dropEvent(self, event):
        if isinstance(event.source(), BlockLibrary) and event.mimeData().hasFormat(BLOCK_MIME):
            action = bytes(event.mimeData().data(BLOCK_MIME)).decode('ascii')
            if action in SHORTCUT_ACTIONS:
                point = event.position().toPoint()
                index = self.indexAt(point)
                row = index.row() + int(point.y() > self.visualRect(index).center().y()) if index.isValid() else self.count()
                self.add_block(action, row)
                event.acceptProposedAction()
            return
        super().dropEvent(event)


def read_shortcuts():
    if not SHORTCUT_FILE.exists():
        return []
    return json.loads(SHORTCUT_FILE.read_text(encoding='utf-8').splitlines()[0][3:])


class ShortcutEditor(QDialog):
    def __init__(self, parent, english, records=None, index=-1):
        super().__init__(parent)
        self.setWindowTitle('Kitlean Shortcuts for Linux')
        self.resize(860, 540)
        self.label = lambda pl, en: en if english else pl
        self.records = read_shortcuts() if records is None else records
        self.index = index
        layout = QVBoxLayout(self)
        editor = QHBoxLayout()
        layout.addLayout(editor, 1)
        library = QVBoxLayout()
        editor.addLayout(library, 1)
        library.addWidget(QLabel(self.label('Biblioteka bloczków', 'Block library')))
        self.search = QLineEdit()
        self.search.setPlaceholderText(self.label('Szukaj akcji…', 'Search actions…'))
        library.addWidget(self.search)
        self.palette = BlockLibrary()
        self.palette.setDragEnabled(True)
        self.palette.setDragDropMode(QListWidget.DragDropMode.DragOnly)
        library.addWidget(self.palette, 1)
        self.collapsed_categories = set()
        for heading, translated, actions in (
            ('Aplikacje', 'Applications', ('files', 'browser', 'terminal')),
            ('Pulpity', 'Desktops', ('workspace1', 'workspace2')),
            ('System', 'System', ('spotlight', 'settings', 'tasks')),
        ):
            item = QListWidgetItem(self.label(heading, translated))
            item.setFlags(Qt.ItemFlag.ItemIsEnabled)
            font = item.font()
            font.setBold(True)
            item.setFont(font)
            item.setForeground(QColor('#fff4e8'))
            item.setBackground(QColor(block_color(actions[0])))
            item.setSizeHint(QSize(0, 35))
            item.setData(Qt.ItemDataRole.UserRole + 1, heading)
            self.palette.addItem(item)
            for action in actions:
                block = self.block(action)
                block.setData(Qt.ItemDataRole.UserRole + 1, heading)
                self.palette.addItem(block)
        self.palette.itemActivated.connect(self.add_from_library)
        self.palette.itemClicked.connect(self.toggle_category)
        self.search.textChanged.connect(self.filter_library)
        self.add_button(library, 'Dodaj zaznaczony bloczek', 'Add selected block',
                        lambda: self.add_from_library(self.palette.currentItem()))

        workspace = QVBoxLayout()
        editor.addLayout(workspace, 2)
        trigger = QWidget()
        trigger.setStyleSheet('background:#46553a; border-radius:8px;')
        trigger_layout = QHBoxLayout(trigger)
        trigger_layout.addWidget(QLabel(self.label('Gdy nacisnę', 'When I press')))
        self.sequence = QKeySequenceEdit()
        self.sequence.setMaximumSequenceLength(1)
        trigger_layout.addWidget(self.sequence, 1)
        self.second_stroke = QKeySequenceEdit()
        self.second_stroke.setMaximumSequenceLength(1)
        self.second_stroke.hide()
        trigger_layout.addWidget(self.second_stroke, 1)
        self.step_toggle = QPushButton()
        self.step_toggle.setCheckable(True)
        self.step_toggle.toggled.connect(self.show_second_stroke)
        trigger_layout.addWidget(self.step_toggle)
        workspace.addWidget(trigger)
        self.step_hint = QLabel(self.label('Drugi krok naciśnij w ciągu 0,8 s. Pojedyncze litery nadal trafiają do aktywnej aplikacji.',
                                           'Press the second step within 0.8 s. Plain letters still go to the active app.'))
        self.step_hint.setWordWrap(True)
        workspace.addWidget(self.step_hint)
        self.show_second_stroke(False)
        workspace.addWidget(QLabel(self.label('Przeciągnij tu bloczki. Wykonają się od góry.',
                                               'Drop blocks here. They run from top to bottom.')))
        self.actions = BlockWorkspace(self.add_action)
        self.actions.setMinimumHeight(290)
        workspace.addWidget(self.actions, 1)
        self.add_button(workspace, 'Usuń zaznaczony bloczek', 'Remove selected block', self.remove_action)
        controls = QHBoxLayout()
        layout.addLayout(controls)
        controls.addStretch()
        self.add_button(controls, 'Anuluj', 'Cancel', self.reject)
        self.add_button(controls, 'Zapisz skrót', 'Save shortcut', self.save)
        self.load(index)

    def show_second_stroke(self, enabled):
        self.second_stroke.setVisible(enabled)
        self.step_hint.setVisible(enabled)
        self.step_toggle.setText(self.label('Usuń drugi krok', 'Remove second step') if enabled else
                                 self.label('+ Dodaj drugi krok', '+ Add second step'))

    def block(self, action):
        pl, en, _ = SHORTCUT_ACTIONS[action]
        item = QListWidgetItem(self.label(pl, en))
        item.setData(Qt.ItemDataRole.UserRole, action)
        item.setBackground(QColor(block_color(action)))
        item.setSizeHint(QSize(0, 37))
        item.setFlags(item.flags() & ~Qt.ItemFlag.ItemIsDropEnabled)
        return item

    def toggle_category(self, item):
        if item.data(Qt.ItemDataRole.UserRole):
            return
        category = item.data(Qt.ItemDataRole.UserRole + 1)
        if category in self.collapsed_categories:
            self.collapsed_categories.remove(category)
        else:
            self.collapsed_categories.add(category)
        self.filter_library(self.search.text())

    def filter_library(self, query):
        query = query.strip().casefold()
        for index in range(self.palette.count()):
            item = self.palette.item(index)
            action = item.data(Qt.ItemDataRole.UserRole)
            category = item.data(Qt.ItemDataRole.UserRole + 1)
            hidden = (not action or query not in item.text().casefold()) if query else (
                bool(action) and category in self.collapsed_categories)
            item.setHidden(hidden)

    def add_from_library(self, item):
        action = item.data(Qt.ItemDataRole.UserRole) if item else None
        if action:
            self.add_action(action)

    def add_button(self, layout, pl, en, handler):
        button = QPushButton(self.label(pl, en))
        button.clicked.connect(handler)
        layout.addWidget(button)

    def add_action(self, action, row=None):
        item = self.block(action)
        self.actions.insertItem(self.actions.count() if row is None else row, item)
        self.actions.setCurrentItem(item)

    def remove_action(self):
        if self.actions.currentRow() >= 0:
            self.actions.takeItem(self.actions.currentRow())

    def load(self, index):
        self.actions.clear()
        self.sequence.clear()
        self.second_stroke.clear()
        self.step_toggle.setChecked(False)
        if index >= 0:
            from PySide6.QtGui import QKeySequence
            record = self.records[index]
            strokes = record['sequence'].split(', ', 1)
            self.sequence.setKeySequence(QKeySequence.fromString(strokes[0]))
            if len(strokes) == 2:
                self.step_toggle.setChecked(True)
                self.second_stroke.setKeySequence(QKeySequence.fromString(strokes[1]))
            for action in record['actions']:
                self.add_action(action)

    def save(self):
        from PySide6.QtGui import QKeySequence
        if not self.actions.count():
            QMessageBox.warning(self, self.windowTitle(), self.label('Dodaj co najmniej jeden bloczek.', 'Add at least one block.'))
            return
        portable = QKeySequence.SequenceFormat.PortableText
        sequence = self.sequence.keySequence().toString(portable)
        if self.step_toggle.isChecked():
            sequence += ', ' + self.second_stroke.keySequence().toString(portable)
        record = {'sequence': sequence,
                  'actions': [self.actions.item(i).data(Qt.ItemDataRole.UserRole) for i in range(self.actions.count())]}
        records = self.records.copy()
        index = self.index
        if index < 0:
            index = len(records)
            records.append(record)
        else:
            records[index] = record
        try:
            write_shortcuts(records)
        except (ValueError, OSError, subprocess.SubprocessError) as error:
            QMessageBox.warning(self, self.windowTitle(), str(error))
            return
        self.records = records
        self.accept()


class ShortcutList(QWidget):
    def __init__(self, parent, english):
        super().__init__(parent)
        self.english = english
        self.label = lambda pl, en: en if english else pl
        self.records = read_shortcuts()
        layout = QVBoxLayout(self)
        layout.setContentsMargins(0, 0, 0, 0)
        controls = QHBoxLayout()
        layout.addLayout(controls)
        controls.addStretch()
        create_button = QPushButton(self.label('Utwórz', 'Create'))
        self.edit_button = QPushButton(self.label('Edytuj', 'Edit'))
        self.delete_button = QPushButton(self.label('Usuń', 'Delete'))
        create_button.clicked.connect(lambda: self.open_editor(-1))
        self.edit_button.clicked.connect(lambda: self.open_editor(self.items.currentRow()))
        self.delete_button.clicked.connect(self.delete)
        for button in (create_button, self.edit_button, self.delete_button):
            controls.addWidget(button)
        self.empty = QLabel(self.label('Nie masz jeszcze własnych skrótów.', 'You have no custom shortcuts yet.'))
        layout.addWidget(self.empty)
        self.items = QListWidget()
        self.items.setMinimumHeight(240)
        layout.addWidget(self.items)
        self.items.currentRowChanged.connect(self.update_selection)
        self.items.itemDoubleClicked.connect(lambda item: self.open_editor(self.items.row(item)))
        self.refresh()

    def update_selection(self, row):
        self.edit_button.setEnabled(row >= 0)
        self.delete_button.setEnabled(row >= 0)

    def refresh(self):
        self.items.clear()
        for record in self.records:
            sequence = record['sequence'].replace('Meta', 'Super').replace(', ', ' → ')
            actions = ' → '.join(self.label(*SHORTCUT_ACTIONS[action][:2]) for action in record['actions'])
            item = QListWidgetItem(f'{sequence}    {actions}')
            item.setToolTip(actions)
            self.items.addItem(item)
        self.empty.setVisible(not self.records)
        self.update_selection(-1)

    def open_editor(self, index):
        editor = ShortcutEditor(self, self.english, self.records, index)
        if editor.exec() == QDialog.DialogCode.Accepted:
            self.records = editor.records
            self.refresh()
            self.items.setCurrentRow(index if index >= 0 else len(self.records) - 1)
        editor.deleteLater()

    def delete(self):
        index = self.items.currentRow()
        if index < 0:
            return
        records = self.records[:index] + self.records[index+1:]
        try:
            write_shortcuts(records)
        except (ValueError, OSError, subprocess.SubprocessError) as error:
            QMessageBox.warning(self, 'Kitlean Shortcuts for Linux', str(error))
            return
        self.records = records
        self.refresh()


def configure_idle_logout(minutes):
    if not 0 <= minutes <= 1440:
        raise ValueError('Invalid idle timeout')
    source = IDLE_CONFIG if IDLE_CONFIG.exists() else pathlib.Path('/usr/share/kitos/hypridle.conf')
    config = IDLE_LOGOUT.sub('', source.read_text())
    # The former idle suspend timer would prevent longer logout delays.
    config = re.sub(r'listener\s*\{[^{}]*\bon-timeout\s*=\s*(?:systemctl|loginctl)\s+suspend\b[^{}]*\}', '', config)
    config = re.sub(r'^\s*before_sleep_cmd\s*=\s*loginctl lock-session[^\n]*\n', '\n', config, flags=re.M)
    if minutes:
        config = config.rstrip() + f'\n\nlistener {{\n    timeout = {minutes * 60}\n    on-timeout = kitos-lock\n}}\n'
    IDLE_CONFIG.parent.mkdir(parents=True, exist_ok=True)
    IDLE_CONFIG.write_text(config)
    if os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'):
        subprocess.run(['pkill', '-u', str(os.getuid()), '-x', 'hypridle'], check=False)
        subprocess.run(['hyprctl', 'dispatch', 'hl.dsp.exec_cmd("hypridle")'], check=True)

class WallpaperImportButton(QPushButton):
    def __init__(self, import_image):
        super().__init__('＋')
        self.import_image = import_image
        self.setAcceptDrops(True)
        self.setToolTip('Drop an image here' if preferences().get('language') == 'en' else 'Upuść tutaj zdjęcie')

    def dragEnterEvent(self, event):
        if any(url.isLocalFile() for url in event.mimeData().urls()):
            event.acceptProposedAction()

    def dropEvent(self, event):
        for url in event.mimeData().urls():
            if url.isLocalFile():
                self.import_image(url.toLocalFile())
        event.acceptProposedAction()

class Settings(QWidget):
    def __init__(self):
        super().__init__(); self.setWindowTitle(tr('Ustawienia kitquenOS')); self.resize(940,680)
        self.setObjectName('settings')
        root=QHBoxLayout(self)
        root.setContentsMargins(12,12,12,12)
        sidebar=QWidget(); sidebar.setObjectName('sidebar'); sidebar.setFixedWidth(220)
        sidebar_layout=QVBoxLayout(sidebar); sidebar_layout.setContentsMargins(12,16,12,12)
        brand=QLabel(tr('Ustawienia')); brand.setObjectName('brand'); sidebar_layout.addWidget(brand)
        search=QLineEdit()
        search.setPlaceholderText('Search categories' if preferences().get('language') == 'en' else 'Szukaj kategorii')
        sidebar_layout.addWidget(search)
        nav=QListWidget(); sidebar_layout.addWidget(nav)
        def filter_categories(value):
            query = value.strip().casefold()
            for index in range(nav.count()):
                item = nav.item(index)
                item.setHidden(query not in item.text().casefold())
        search.textChanged.connect(filter_categories)
        stack=QStackedWidget(); root.addWidget(sidebar); root.addWidget(stack,1)
        self.stack=stack
        def page(name, description):
            nav.addItem(name); w=QWidget(); w.setObjectName('settingsPage')
            box=QVBoxLayout(w); box.setContentsMargins(24,18,24,24); box.setSpacing(9)
            title=QLabel(name); title.setObjectName('title'); box.addWidget(title)
            text=QLabel(description); text.setObjectName('description'); text.setWordWrap(True); box.addWidget(text)
            box.addSpacing(8); box.addStretch()
            scroll=QScrollArea(); scroll.setWidgetResizable(True); scroll.setWidget(w)
            stack.addWidget(scroll); return box
        def button(box,label,fn):
            b=QPushButton(label); b.clicked.connect(fn); box.insertWidget(box.count()-1,b)
        appearance=page(tr('Wygląd'),tr('Motyw HyDE i własne ustawienia pulpitu kitquenOS.'))
        button(appearance,tr('Wybierz tapetę…'),self.wallpaper)
        button(appearance,tr('Przywróć tapetę kitquenOS'),lambda:self.set_wallpaper('/usr/share/backgrounds/kitos/kitos-coast.png'))
        gallery=QHBoxLayout()
        self.wallpaper_library = pathlib.Path.home()/'.local/share/kitos/wallpapers'
        self.gallery = QListWidget()
        self.gallery.setObjectName('wallpapers')
        self.gallery.setViewMode(QListView.ViewMode.IconMode)
        self.gallery.setResizeMode(QListView.ResizeMode.Adjust)
        self.gallery.setIconSize(QSize(120, 68))
        self.gallery.setGridSize(QSize(155, 106))
        self.gallery.setMaximumHeight(230)
        self.gallery.itemClicked.connect(lambda item:self.set_wallpaper(item.data(Qt.ItemDataRole.UserRole)))
        gallery.addWidget(self.gallery, 1)
        add_wallpaper = WallpaperImportButton(self.import_wallpaper)
        add_wallpaper.clicked.connect(self.choose_wallpaper_import)
        gallery.addWidget(add_wallpaper)
        self.refresh_wallpapers()
        appearance.insertLayout(appearance.count()-1,gallery)
        prefs=preferences()
        english = prefs.get('language') == 'en'
        for key, label in (
            ('dock_joined', 'Połącz sekcje docka w jeden pasek' if not english else 'Join dock sections into one bar'),
            ('glass_style', 'Szklany wygląd paneli kitquenOS' if not english else 'Glass appearance for kitquenOS panels'),
        ):
            toggle = QCheckBox(label)
            toggle.setChecked(prefs.get(key, False))
            toggle.toggled.connect(lambda checked, key=key: save_preferences({key: checked}))
            appearance.insertWidget(appearance.count()-1, toggle)
        appearance.insertWidget(appearance.count()-1, QLabel('Mysz i kursor' if not english else 'Mouse and cursor'))
        self.cursor_theme = QComboBox()
        self.cursor_theme.addItem('Breeze', 'breeze_cursors')
        icon_dirs = [pathlib.Path('/usr/share/icons'), pathlib.Path.home()/'.local/share/icons',
                     pathlib.Path.home()/'.icons']
        themes = {cursor_dir.parent.name for directory in icon_dirs for cursor_dir in directory.glob('*/cursors')
                  if cursor_dir.is_dir() and re.fullmatch(r'[a-zA-Z0-9][a-zA-Z0-9_.-]*', cursor_dir.parent.name)}
        for theme in sorted(themes - {'breeze_cursors'}):
            self.cursor_theme.addItem(theme, theme)
        current_theme = self.cursor_theme.findData(prefs.get('cursor_theme', 'breeze_cursors'))
        self.cursor_theme.setCurrentIndex(max(0, current_theme))
        appearance.insertWidget(appearance.count()-1, QLabel('Cursor theme' if prefs.get('language') == 'en' else 'Motyw kursora'))
        appearance.insertWidget(appearance.count()-1, self.cursor_theme)
        self.animations=QCheckBox(tr('Animacje okien')); self.animations.setChecked(prefs.get('animations',True)); appearance.insertWidget(appearance.count()-1,self.animations)
        self.cursor=QComboBox(); self.cursor.addItems(['20','24','32','40','48']); self.cursor.setCurrentText(str(prefs.get('cursor_size',24))); appearance.insertWidget(appearance.count()-1,QLabel(tr('Rozmiar kursora'))); appearance.insertWidget(appearance.count()-1,self.cursor)
        button(appearance,tr('Zastosuj wygląd'),self.apply_desktop)
        screens=page(tr('Ekrany'),tr('Zmień układ ekranów, rozdzielczość i skalowanie w narzędziu właściwym dla bieżącej sesji.'))
        button(screens,tr('Konfiguruj ekrany'),self.screens)
        network=page(tr('Sieć'),tr('Połączenia przewodowe, Wi-Fi i zapisane profile NetworkManager.'))
        button(network,tr('Edytuj połączenia'),lambda:self.launch(['nm-connection-editor']))
        audio=page(tr('Dźwięk'),tr('Głośność, urządzenia wejścia i wyjścia oraz dźwięk poszczególnych aplikacji.'))
        button(audio,tr('Otwórz mikser dźwięku'),lambda:self.launch(['pavucontrol']))
        inputs=page(tr('Klawiatura i mysz'),tr('Domyślny układ to polski programisty. W Hyprland ustawienie zapisuje się w konfiguracji użytkownika.'))
        layouts=QComboBox(); layouts.addItems(['pl','us','de','gb']); inputs.insertWidget(inputs.count()-1,layouts)
        button(inputs,tr('Zastosuj układ klawiatury'),lambda:self.keyboard(layouts.currentText()))
        button(inputs,tr('Ustawienia myszy w Plasma'),lambda:self.launch(['systemsettings','kcm_mouse']))
        self.sensitivity=QDoubleSpinBox(); self.sensitivity.setRange(-1,1); self.sensitivity.setSingleStep(0.1); self.sensitivity.setValue(prefs.get('sensitivity',0)); inputs.insertWidget(inputs.count()-1,QLabel(tr('Czułość myszy'))); inputs.insertWidget(inputs.count()-1,self.sensitivity)
        self.natural=QCheckBox(tr('Naturalne przewijanie')); self.natural.setChecked(prefs.get('natural_scroll',False)); inputs.insertWidget(inputs.count()-1,self.natural)
        self.left=QCheckBox(tr('Mysz dla leworęcznych')); self.left.setChecked(prefs.get('left_handed',False)); inputs.insertWidget(inputs.count()-1,self.left)
        button(inputs,tr('Zastosuj ustawienia myszy'),self.apply_desktop)
        bluetooth=page('Bluetooth',tr('Parowanie słuchawek, myszy i innych urządzeń.'))
        button(bluetooth,tr('Zarządzaj Bluetooth'),lambda:self.launch(['blueman-manager']))
        storage=page(tr('Dyski i pliki'),tr('Sprawdź wolne miejsce i otwórz pliki lub Kosz.'))
        button(storage,tr('Wolne miejsce na dyskach'),lambda:self.launch(['kitty','--hold','df','-h']))
        button(storage,tr('Otwórz katalog domowy'),lambda:self.launch(['dolphin',str(pathlib.Path.home())]))
        button(storage,tr('Otwórz Kosz'),lambda:self.launch(['dolphin','trash:/']))
        account=page(tr('Konto'),tr('Zmień hasło bieżącego konta w terminalu. Wpisywane hasło nie będzie widoczne.'))
        button(account,tr('Zmień hasło'),lambda:self.launch(['kitty','--hold','passwd']))
        language=page(tr('Język'),tr('Język ustawień, pulpitu i menu Start kitquenOS. Zmiany pojawią się po ponownym otwarciu okien kitquenOS lub zalogowaniu. Język innych aplikacji pozostaje bez zmian.'))
        langs=QComboBox(); langs.addItem('Polski','pl'); langs.addItem('English','en'); langs.setCurrentIndex(1 if prefs.get('language')=='en' else 0); language.insertWidget(language.count()-1,langs)
        button(language,tr('Zapisz język'),lambda:self.language(langs.currentData()))
        shortcuts=page('Kitlean Shortcuts for Linux', tr('Skróty klawiaturowe'))
        nav.item(nav.count()-1).setText(tr('Skróty klawiaturowe'))
        if os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'):
            try:
                editor = ShortcutList(self, prefs.get('language') == 'en')
                shortcuts.insertWidget(shortcuts.count()-1, editor, 1)
            except (OSError, ValueError, KeyError, IndexError, TypeError) as error:
                shortcuts.insertWidget(shortcuts.count()-1, QLabel(str(error)))
        else:
            shortcuts.insertWidget(shortcuts.count()-1, QLabel(
                'Edytor wymaga sesji Hyprland. / The editor requires a Hyprland session.'))
        time=page(tr('Data i godzina'),tr('System korzysta ze strefy Europe/Warsaw i synchronizacji sieciowej. Zmiana wymaga uwierzytelnienia administratora.'))
        english = prefs.get('language') == 'en'
        idle = QSpinBox()
        idle.setRange(0, 1440)
        idle.setSpecialValueText('Never' if english else 'Nigdy')
        idle.setSuffix(' min')
        if IDLE_CONFIG.exists():
            listener = IDLE_LOGOUT.search(IDLE_CONFIG.read_text())
            seconds = re.search(r'timeout\s*=\s*(\d+)', listener.group()) if listener else None
            idle.setValue(int(seconds.group(1)) // 60 if seconds else 0)
        else:
            idle.setValue(10)
        time.insertWidget(time.count()-1, QLabel('Sign out after inactivity' if english else 'Wyloguj po bezczynności'))
        time.insertWidget(time.count()-1, idle)
        def save_idle_timeout():
            try:
                configure_idle_logout(idle.value())
            except (OSError, subprocess.SubprocessError) as error:
                QMessageBox.warning(self, tr('Błąd'), str(error))
        button(time, 'Save sign-out delay' if english else 'Zapisz czas wylogowania', save_idle_timeout)
        zone=QLineEdit('Europe/Warsaw'); time.insertWidget(time.count()-1,zone)
        button(time,tr('Zastosuj strefę czasową'),lambda:self.launch(['pkexec','timedatectl','set-timezone',zone.text().strip()]))
        button(time,tr('Włącz synchronizację czasu'),lambda:self.launch(['pkexec','timedatectl','set-ntp','true']))
        updates=page(tr('Aktualizacje'),tr('Aktualizuj cały system przez pacman. Przeczytaj komunikaty i zatwierdź operację w terminalu.'))
        update_labels = lambda pl, en: en if english else pl
        self.update_status = QLabel(update_labels('Sprawdź, czy są dostępne nowe wersje pakietów.',
                                                 'Check for newer package versions.'))
        self.update_status.setWordWrap(True)
        updates.insertWidget(updates.count()-1, self.update_status)
        self.update_packages = QListWidget()
        self.update_packages.setMinimumHeight(160)
        self.update_packages.hide()
        updates.insertWidget(updates.count()-1, self.update_packages)
        self.update_check = QPushButton(update_labels('Sprawdź aktualizacje', 'Check for updates'))
        updates.insertWidget(updates.count()-1, self.update_check)
        self.update_install = QPushButton(update_labels('Zainstaluj aktualizacje', 'Install updates'))
        self.update_install.setEnabled(False)
        self.update_install.clicked.connect(lambda: self.launch(['kitty', '--hold', 'sudo', 'pacman', '-Syu']))
        updates.insertWidget(updates.count()-1, self.update_install)
        checker = QProcess(self)
        timeout = QTimer(self)
        timeout.setSingleShot(True)
        timeout.timeout.connect(checker.kill)

        def finish_update_check(code, status):
            timeout.stop()
            self.update_check.setEnabled(True)
            if status != QProcess.ExitStatus.NormalExit or code not in (0, 2):
                self.update_status.setText(update_labels('Sprawdzenie aktualizacji nie powiodło się.',
                                                         'Could not check for updates.'))
                return
            packages = bytes(checker.readAllStandardOutput()).decode('utf-8', 'replace').splitlines()
            if code == 0 and packages:
                self.update_packages.addItems(packages)
                self.update_packages.show()
                self.update_install.setEnabled(True)
                self.update_status.setText(update_labels(f'Dostępne aktualizacje: {len(packages)}',
                                                         f'Available updates: {len(packages)}'))
            else:
                self.update_status.setText(update_labels('Wszystkie pakiety są aktualne.', 'All packages are up to date.'))

        def check_updates():
            self.update_packages.clear()
            self.update_packages.hide()
            self.update_install.setEnabled(False)
            self.update_check.setEnabled(False)
            self.update_status.setText(update_labels('Sprawdzanie aktualizacji…', 'Checking for updates…'))
            timeout.start(90000)
            checker.start('checkupdates', ['--nocolor'])

        checker.finished.connect(finish_update_check)
        checker.errorOccurred.connect(lambda error: finish_update_check(1, QProcess.ExitStatus.CrashExit)
                                      if error == QProcess.ProcessError.FailedToStart else None)
        self.update_check.clicked.connect(check_updates)
        button(updates,'Kitquen Store For Linux',lambda:self.launch(['kitos-store']))
        about=page(tr('O systemie'),tr('kitquenOS 1.7 Alpha\nCustom Arch-based operating system\nMinimal. Sharp. Fast.\n\nBaza: Arch Linux\nPulpit: HyDE / kitquenOS\nSesja: ')+os.environ.get('XDG_CURRENT_DESKTOP',tr('nieznana')))
        logo=QLabel(); logo.setPixmap(QPixmap('/usr/share/kitos/logo.png').scaled(150,150,Qt.KeepAspectRatio,Qt.SmoothTransformation)); about.insertWidget(1,logo)
        button(about,tr('Informacje sprzętowe'),lambda:self.launch(['kitty','--hold','kitfetch']))
        button(about,'Task Manager' if prefs.get('language')=='en' else 'Menedżer zadań',lambda:self.launch(['kitos-task-manager']))
        nav.currentRowChanged.connect(stack.setCurrentIndex)
        initial=0
        if '--page' in sys.argv:
            try: initial={'appearance':0,'displays':1,'network':2,'audio':3,'input':4,'language':8,'shortcuts':9}.get(sys.argv[sys.argv.index('--page')+1],0)
            except IndexError:pass
        nav.setCurrentRow(initial)
    def language(self,code):
        save_preferences({'language':code})
        QMessageBox.information(self,tr('Język'),tr('Język zapisany. Otwórz ponownie ustawienia; pulpit i menu Start zmienią język po ponownym zalogowaniu.'))
    def apply_desktop(self):
        if not os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'):
            QMessageBox.information(self,tr('Ustawienia kitquenOS'),tr('Te ustawienia są dostępne w sesji Hyprland.')); return
        values={'animations':self.animations.isChecked(),'cursor_size':int(self.cursor.currentText()),'cursor_theme':self.cursor_theme.currentData(),'sensitivity':self.sensitivity.value(),'natural_scroll':self.natural.isChecked(),'left_handed':self.left.isChecked()}
        boolean=lambda v:'true' if v else 'false'
        code='hl.config({animations={enabled='+boolean(values['animations'])+'},input={sensitivity='+str(values['sensitivity'])+',natural_scroll='+boolean(values['natural_scroll'])+',left_handed='+boolean(values['left_handed'])+'}})'
        result=subprocess.run(['hyprctl','eval',code],capture_output=True,text=True)
        if result.returncode or 'error' in result.stdout.lower():
            QMessageBox.warning(self,tr('Błąd'),result.stderr or result.stdout); return
        theme, size = values['cursor_theme'], str(values['cursor_size'])
        result = subprocess.run(['hyprctl', 'setcursor', theme, size], capture_output=True, text=True)
        if result.returncode or result.stdout.strip() != 'ok':
            QMessageBox.warning(self, tr('Błąd'), result.stderr or result.stdout)
            return
        dest=pathlib.Path.home()/'.config/hypr/kitos-user.lua'; dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_text(code+f'\nhl.env("XCURSOR_SIZE", "{size}")\nhl.env("XCURSOR_THEME", "{theme}")\nhl.exec_cmd("hyprctl setcursor {theme} {size}")\n')
        save_preferences(values)
        QMessageBox.information(self,tr('Ustawienia kitquenOS'),tr('Ustawienia zapisane.'))
    def launch(self,args):
        if not shutil.which(args[0]): QMessageBox.warning(self,tr('Brak narzędzia'),f'Nie znaleziono programu: {args[0]}'); return
        try: subprocess.Popen(args)
        except OSError as e: QMessageBox.warning(self,tr('Nie udało się uruchomić'),str(e))
    def wallpaper(self):
        file,_=QFileDialog.getOpenFileName(self,tr('Tapeta'),str(pathlib.Path.home()),'Obrazy (*.png *.jpg *.jpeg)')
        if file: self.set_wallpaper(file)
    def refresh_wallpapers(self):
        self.gallery.clear()
        built_in = pathlib.Path('/usr/share/backgrounds/kitos')
        english = preferences().get('language') == 'en'
        names = {'kitos-coast.png': 'Coast' if english else 'Wybrzeże',
                 'kitos-blossom.png': 'Cherry blossoms' if english else 'Kwiaty wiśni'}
        paths = [built_in/name for name in names if (built_in/name).is_file()]
        paths += sorted(self.wallpaper_library.glob('*.png'))
        for path in paths:
            label = names.get(path.name, re.sub(r'--[0-9a-f]{16}$', '', path.stem))
            item = QListWidgetItem(QIcon(str(path)), label)
            item.setData(Qt.ItemDataRole.UserRole, str(path))
            self.gallery.addItem(item)

    def choose_wallpaper_import(self):
        file, _ = QFileDialog.getOpenFileName(self, tr('Tapeta'), str(pathlib.Path.home()),
                                              'Images (*.png *.jpg *.jpeg *.webp *.bmp)')
        if file:
            self.import_wallpaper(file)

    def import_wallpaper(self, file):
        path = pathlib.Path(file)
        reader = QImageReader(str(path))
        reader.setAutoTransform(True)
        image = reader.read() if path.is_file() else None
        if image is None or image.isNull():
            QMessageBox.warning(self, tr('Błąd'), tr('Nie można odczytać obrazu.'))
            return
        try:
            with path.open('rb') as stream:
                digest = hashlib.file_digest(stream, 'sha256').hexdigest()[:16]
            self.wallpaper_library.mkdir(parents=True, exist_ok=True)
            if not any(self.wallpaper_library.glob(f'*--{digest}.png')):
                target = self.wallpaper_library/f'{path.stem[:70]}--{digest}.png'
                output = QSaveFile(str(target))
                if not output.open(QIODevice.OpenModeFlag.WriteOnly) or not image.save(output, 'PNG') or not output.commit():
                    raise OSError(target)
        except OSError as error:
            QMessageBox.warning(self, tr('Błąd'), str(error))
            return
        self.refresh_wallpapers()
    def set_wallpaper(self,file):
        config=pathlib.Path.home()/'.config/hypr'; config.mkdir(parents=True,exist_ok=True)
        target=config/'wallpaper.png'; pix=QPixmap(file)
        if pix.isNull(): QMessageBox.warning(self,tr('Błąd'),tr('Nie można odczytać obrazu.')); return
        pix.save(str(target),'PNG')
        (config/'hyprpaper.conf').write_text(f'wallpaper {{\n    monitor =\n    path = {target}\n    fit_mode = cover\n}}\nsplash = false\n')
        if os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'):
            if preferences().get('unified_shell',False):
                save_preferences({'wallpaper':str(target)})
                self.launch(['kitos-session-wallpaper'])
            else:self.launch(['kitos-wallpaper','--replace'])
        else: self.launch(['plasma-apply-wallpaperimage',str(target)])
    def keyboard(self,layout):
        if os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'):
            code='hl.config({input={kb_layout='+json.dumps(layout)+'}})'
            result=subprocess.run(['hyprctl','eval',code],capture_output=True,text=True)
            if result.returncode: QMessageBox.warning(self,tr('Błąd'),result.stderr or result.stdout); return
            path=pathlib.Path.home()/'.config/hypr/input.lua'; path.write_text(code+'\n')
            QMessageBox.information(self,tr('Klawiatura'),tr('Układ zapisany: ')+layout)
        else: self.launch(['systemsettings','kcm_keyboard'])
    def screens(self):
        if not os.environ.get('HYPRLAND_INSTANCE_SIGNATURE'): self.launch(['systemsettings','kcm_kscreen']); return
        try:
            monitors=json.loads(subprocess.check_output(['hyprctl','monitors','-j']))
            from PySide6.QtWidgets import QDialog, QFormLayout, QDialogButtonBox
            d=QDialog(self); d.setWindowTitle(tr('Ekrany Hyprland')); form=QFormLayout(d); rows=[]
            for m in monitors:
                mode=QComboBox(); mode.addItems(['preferred']+m.get('availableModes',[])); scale=QComboBox(); scale.addItems(['1','1.25','1.5','2'])
                form.addRow(m['name'],mode); form.addRow(tr('Skala'),scale); rows.append((m['name'],mode,scale))
            buttons=QDialogButtonBox(QDialogButtonBox.Ok|QDialogButtonBox.Cancel); form.addRow(buttons); buttons.accepted.connect(d.accept); buttons.rejected.connect(d.reject)
            if d.exec():
                lines=[]
                for name,mode,scale in rows:
                    rule='hl.monitor({output='+json.dumps(name)+',mode='+json.dumps(mode.currentText())+',position="auto",scale='+scale.currentText()+'})'
                    subprocess.run(['hyprctl','eval',rule],check=True); lines.append(rule)
                (pathlib.Path.home()/'.config/hypr/monitors.lua').write_text('\n'.join(lines)+'\n')
        except Exception as e: QMessageBox.warning(self,tr('Ekrany'),str(e))

if __name__=='__main__':
    if len(sys.argv) == 3 and sys.argv[1] == '--set-idle-logout':
        configure_idle_logout(int(sys.argv[2]))
        sys.exit(0)
    app=QApplication(sys.argv)
    app.setStyleSheet(STYLE)
    window=Settings()
    args=sys.argv[1:]
    if args and args[0] in ('--apply-wallpaper', '--import-wallpaper'):
        if len(args) == 2:
            url = QUrl(args[1])
            if not url.isLocalFile():
                sys.exit(2)
            action = window.set_wallpaper if args[0] == '--apply-wallpaper' else window.import_wallpaper
            action(url.toLocalFile())
        elif args == ['--import-wallpaper']:
            window.choose_wallpaper_import()
        else:
            sys.exit(2)
        sys.exit(0)
    window.show()
    sys.exit(app.exec())
