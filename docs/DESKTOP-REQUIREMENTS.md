# Current desktop requirement — 2026-10-14

The user explicitly replaced the original Kit Dark palette requirement.

The installed desktop must be the complete HyDE environment (formerly
Hyprdots), using HyDE's own themes, colors, configuration and theme selection.
Do not substitute a separately designed Kit Dark desktop with a few borrowed
HyDE components. kitquenOS customization covers system identity, the user's logo,
terminal greeting/kitfetch and related user-facing branding. Preserve upstream
license notices and attribution.

Keep the current graphical kitquenOS installer appearance, which the user approved.
KDE Plasma may remain a recovery/testing fallback. HyDE is the intended primary
installed experience.

Candidates 1–3 predate this clarified desktop requirement. Their installer and
boot tests remain useful, but they are not the finished requested desktop.

Additional requested behavior: a normal-sized mouse pointer, closer visual
matching to the supplied HyDE reference, animations, and a separate numbered
workspace containing desktop icons. The current implementation reserves
workspace 6 for the icon desktop, reachable with Super+D, and keeps 1–5 visible
for normal windows. It uses the standard Breeze pointer at size 24 and HyDE Fast
animations. Desktop icons show files from the user's actual Desktop folder.
