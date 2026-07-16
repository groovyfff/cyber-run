# Visual QA Report

Browser evidence is stored under `qa/screenshots/final_release/`. The strongest
normal-build evidence includes:

- Browser chrome/menu: `chrome-main-menu-localhost.png`
- Browser chrome/mission list: `chrome-mission-list-localhost-fullscreen.png`
- Scrolled mission list: `missions-scrolled-browser.png`
- Six character previews: `six-distinct-character-models-browser.png`
- Tutorial/campaign results: `acceptance-tutorial-result-browser.png`,
  `acceptance-m02-success-browser.png`, `acceptance-m06-wallrun-result-browser.png`
- Districts: `meridian-art-pass-browser.png`, `district-foundry-m06-browser.png`,
  `district-null-verge-m09-browser.png`
- Boss results: `acceptance-b01-final-result-browser.png`,
  `acceptance-b02-final-result-browser.png`, `acceptance-b03-final-result-browser.png`
- Touch/portrait: the paths listed in `TOUCH_ACTION_TEST_REPORT.md`

## Art implementation

All six heroes use original, code-generated faceted `ArrayMesh` bodies on one
21-bone humanoid skeleton. They are not GLB assets. Silhouette variants include:

- Kestrel-9: asymmetric shoulder, narrow visor, split scarf.
- Ember Relay: broad vented forearms and heavy lower body.
- Halcyon: light frame and stabilizer panels.
- Pulse Warden: heavy shoulders, reinforced gauntlets and shield emitter.
- Drift Echo: slim frame with asymmetric phase modules.
- Vector Crown: taller frame and crown sensor fins.

Eight enemies have separate skeletal silhouettes: lane blocker, aerial drone,
shield unit, charging unit, turret, pursuer, heavy elite, and fracture construct.
Three boss rigs are separate: Coil Warden (heavy coil chassis), Glass Mantis
(thin blade-limbed hunter), and Null Architect (floating core/halo/fragments).

District route decoration, edge treatments, pipes/vents, energy seams, anchors and
district atmosphere were improved, but the immediate route still contains simple
box-based forms. Enemy and boss builders also retain faceted box/cylinder/prism
components. There are no Blender sources, imported production GLBs, texture atlas,
or authored texture set. Consequently the requested production-art gate is not met.
