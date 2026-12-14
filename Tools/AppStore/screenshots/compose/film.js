const { chromium } = require('playwright'); const fs = require('fs');
(async () => {
  const lang = process.argv[2] || 'en', fps = +(process.argv[3] || 30), only = process.argv[6], HH = +(process.argv[4] || 823), dsf = +(process.argv[5] || 1);
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1920, height: HH }, deviceScaleFactor: dsf });
  await p.goto('file:///tmp/storeart/vid/' + lang + '-' + HH + '.html'); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(800);
  const dir = '/tmp/storeart/vid/f_' + lang + '_' + HH; fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir);
  const times = only ? only.split(',').map(Number) : Array.from({ length: 16 * fps }, (_, i) => i / fps);
  let n = 0;
  for (const t of times) { await p.evaluate(t => setT(t), t); await p.screenshot({ path: `${dir}/${String(n++).padStart(4, '0')}.jpg`, type: 'jpeg', quality: 93 }); }
  await b.close();
})();
