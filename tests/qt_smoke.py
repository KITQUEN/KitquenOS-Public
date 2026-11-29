"""Construct the real Settings app under Qt's offscreen backend and visit each page."""
import importlib.util, pathlib
from PySide6.QtWidgets import QApplication

root=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('settings',root/'apps/kitos-settings/main.py')
module=importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
app=QApplication([]); app.setStyleSheet(module.STYLE); window=module.Settings(); window.show()
for i in range(window.stack.count()):
    window.stack.setCurrentIndex(i); app.processEvents()
    assert window.stack.currentWidget().isVisible()
window.stack.setCurrentIndex(0); app.processEvents()
window.grab().save('/tmp/kitos-settings-smoke.png')
print('QT_SETTINGS_SMOKE_OK: '+str(window.stack.count())+' pages')
