// makes UncappedAddon/Why.lua from the website's why.js:  node tools/why2lua.js <path to why.js>
require(require('path').resolve(process.argv[2])); const q = s => '"' + s.replace(/\\/g, '\\\\').replace(/"/g, '\\"') + '"';
let o = '-- Why the BiS list looks the way it does, one short text per spec. The same as on uncapped.win (My Spec). Made by tools/why2lua.js\nlocal _, T = ...\nT.WHY = {\n';
for (const [k, w] of Object.entries(WHY)) { const [c, s] = k.split(' | '); o += `  [${q(s + ' ' + c)}] = {order = ${q(w.order)}, why = ${q(w.why)}${w.from ? `, from = ${q(w.from)}` : ''}${w.sim ? `, sim = ${q(w.sim)}` : ''}${w.two ? `, two = {${w.two.map(q).join(', ')}}` : ''}},\n`; }
require('fs').writeFileSync(__dirname + '/../UncappedAddon/Why.lua', o + '}\n');
