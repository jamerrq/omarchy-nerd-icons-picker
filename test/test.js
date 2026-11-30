const fs = require('fs');
const path = require('path');
const mod = require('../NerdIconSearch.js');
const raw = fs.readFileSync(path.join(__dirname, '..', 'nerd-icons.json'), 'utf8');
const data = mod.parseNerdIcons(raw);
console.assert(data.length > 10000, 'dataset parses');
console.assert(mod.filterNerdIcons(data, 'md vector square')[0].e === String.fromCodePoint(0xf0001), 'filter works');
console.log('OK:', data.length, 'icons');
