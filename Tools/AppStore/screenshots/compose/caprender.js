const { chromium } = require('playwright'); const C = require('/tmp/storeart/vid/caps.json');
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 886, height: 1920 } });
  for (const l of Object.keys(C)) for (let i = 0; i < C[l].length; i++) { await p.goto(`file:///tmp/storeart/vid/cap_${l}_${i}.html`); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(150);
    await p.screenshot({ path: `/tmp/storeart/vid/cap_${l}_${i}.png`, omitBackground: true }); }
  await b.close(); })();
