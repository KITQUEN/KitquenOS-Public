#!/usr/bin/env python3
"""Render original SVG design with an unmodified, proportionally scaled user logo."""
import base64, pathlib, sys
from PySide6.QtCore import QByteArray
from PySide6.QtGui import QGuiApplication, QImage, QPainter
from PySide6.QtSvg import QSvgRenderer
root=pathlib.Path(__file__).resolve().parents[1]
logo=base64.b64encode((root/'assets/logos/KitOS_logo_oryginal.png').read_bytes()).decode()
svg=f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="2560" height="1440" viewBox="0 0 2560 1440">
<defs><radialGradient id="g"><stop stop-color="#20182d"/><stop offset="1" stop-color="#08080c"/></radialGradient></defs>
<rect width="2560" height="1440" fill="#08080c"/><ellipse cx="1280" cy="690" rx="960" ry="730" fill="url(#g)"/>
<path d="M 0 1160 L 700 460 L 1030 790 M 1530 790 L 1860 460 L 2560 1160" fill="none" stroke="#756088" stroke-opacity=".14" stroke-width="1"/>
<image x="1121.5" y="465" width="317" height="294" preserveAspectRatio="xMidYMid meet" xlink:href="data:image/png;base64,{logo}"/>
<text x="1280" y="847" text-anchor="middle" font-family="DejaVu Sans" font-size="48" letter-spacing="12" fill="#f3f1f7">kitquenOS</text>
<text x="1280" y="896" text-anchor="middle" font-family="DejaVu Sans" font-size="17" letter-spacing="3" fill="#a394b4">Minimal. Sharp. Fast.</text>
<text x="2440" y="1360" text-anchor="end" font-family="DejaVu Sans" font-size="13" letter-spacing="3" fill="#665b74">KIT DARK / 1.0</text></svg>'''
out=root/'assets/wallpapers'; out.mkdir(parents=True,exist_ok=True); (out/'kit-dark.svg').write_text(svg)
app=QGuiApplication(sys.argv); image=QImage(2560,1440,QImage.Format_ARGB32); image.fill(0)
p=QPainter(image); QSvgRenderer(QByteArray(svg.encode())).render(p); p.end(); image.save(str(out/'kit-dark.png'))
