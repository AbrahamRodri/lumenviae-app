const { chromium } = require('playwright');
const path = require('path');
const dir = __dirname;
const jobs = require(path.join(dir, 'jobs.json'));
const only = process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const [name, w, h] of jobs) {
    if (only && !name.startsWith(only)) continue;
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
    await p.goto('file://' + path.join(dir, name + '.html'));
    await p.evaluate(() => document.fonts.ready);
    await p.waitForTimeout(150);
    await p.screenshot({ path: path.join(dir, 'out', name + '.png') });
    await p.close();
  }
  await b.close();
})();
