'use strict';

const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { PNG } = require('pngjs');

const repo = path.resolve(__dirname, '../..');
const baselineSha = 'dfe84aab4ce18b3730208302e9d4ac1d37797144';
const atlasPath = 'assets/marksman-wardrobe/layers.png';
const irisSha = '14040743e06a83b247cdd4fb2ff6dfb3e1e69988';
const irisPath = 'assets/marksman-motion/sources/iris-layers.png';
const sourceHashes = {};

function readSource(relativePath) {
  const bytes = fs.readFileSync(path.join(repo, relativePath));
  sourceHashes[relativePath] = createHash('sha256').update(bytes).digest('hex').slice(0, 12);
  return bytes;
}

function vector(value, label, length = 3) {
  assert(Array.isArray(value) && value.length === length && value.every(Number.isFinite), label);
  return [...value];
}

function readWeapon(sourcePath) {
  const model = JSON.parse(readSource(sourcePath).toString('utf8'));
  const embedded = model.textures?.[0]?.source;
  assert(typeof embedded === 'string' && /^data:image\/png;base64,[A-Za-z0-9+/]+={0,2}$/.test(embedded), `${sourcePath}: embedded PNG required`);
  const texture = PNG.sync.read(Buffer.from(embedded.split(',')[1], 'base64'));
  assert(texture.width === 32 && texture.height === 32, `${sourcePath}: expected 32x32 texture`);
  assert(Array.isArray(model.elements) && model.elements.length > 2, `${sourcePath}: missing boxes`);
  const socket = (name) => {
    const matches = model.elements.filter((element) => element.name === name);
    assert(matches.length === 1, `${sourcePath}: expected exactly one ${name}`);
    return vector(matches[0].origin, `${sourcePath}: invalid ${name} origin`);
  };
  const muzzle = socket('Muzzle');
  const grip = socket('Grip');
  assert.notDeepEqual(muzzle, grip, `${sourcePath}: Muzzle and Grip overlap`);
  const boxes = model.elements.filter((element) => element.name !== 'Muzzle').map((element) => {
    const label = `${sourcePath}/${element.name}`;
    assert(element.type === 'cube' && typeof element.name === 'string', `${label}: unsupported geometry`);
    assert(!element.rotation || vector(element.rotation, `${label}: rotation`).every((n) => n === 0), `${label}: rotated cube needs explicit projection support`);
    const from = vector(element.from, `${label}: invalid from`);
    const to = vector(element.to, `${label}: invalid to`);
    assert(from.every((n, i) => n < to[i]), `${label}: non-positive bounds`);
    const face = element.faces?.north;
    assert(face?.texture === 0, `${label}: north face must use texture 0`);
    const uv = vector(face.uv, `${label}: invalid north UV`, 4);
    assert(uv.every((n) => n >= 0 && n <= 32), `${label}: UV outside texture`);
    const x = Math.floor((uv[0] + uv[2]) / 2);
    const y = Math.floor((uv[1] + uv[3]) / 2);
    assert(x < 32 && y < 32, `${label}: UV center outside texture`);
    const offset = (y * 32 + x) * 4;
    assert(texture.data[offset + 3] > 127, `${label}: transparent color sample`);
    const color = '#' + texture.data.subarray(offset, offset + 3).toString('hex');
    return { name: element.name, from, to, color };
  });
  return { sourcePath, boxes, muzzle, grip };
}

function readAssets() {
  const bytes = readSource(atlasPath);
  const atlas = PNG.sync.read(bytes);
  const irisBytes = readSource(irisPath);
  assert.equal(createHash('sha256').update(irisBytes).digest('hex'),
    'adbd8a7a6b7d6666353ce87b5b12b3497a15551ffa30ecee463388ac8e9dec47',
    'Iris input must remain the unchanged approved #40 atlas');
  const iris = PNG.sync.read(irisBytes);
  for (const [label, image] of [['Wardrobe', atlas], ['Iris', iris]]) {
    assert(image.width === 640 && image.height === 160, `${label}: expected approved 640x160 atlas`);
    for (let view = 0; view < 2; view++) {
      let sole = -1;
      for (let y = 0; y < 80; y++) {
        for (let x = 0; x < image.width; x++) {
          if (image.data[((view * 80 + y) * image.width + x) * 4 + 3] > 127) sole = y;
        }
      }
      assert.equal(sole, 76, `${label} view ${view}: expected global sole y=76`);
    }
  }
  const weapons = {
    Rifle: readWeapon('assets/models/wpn_voxel_rifle.bbmodel'),
    Shotgun: readWeapon('assets/models/wpn_pixel_shotgun.bbmodel'),
  };
  assert.equal(new Set(Object.values(weapons).map((weapon) => JSON.stringify(weapon.muzzle))).size, 2, 'Expected two distinct weapon muzzle origins');
  return {
    atlas: 'data:image/png;base64,' + bytes.toString('base64'),
    irisAtlas: 'data:image/png;base64,' + irisBytes.toString('base64'),
    weapons,
    provenance: { baselineSha, atlasPath, irisSha, irisPath, sourceHashes, sourceCell: 80, soleY: 76 },
  };
}

function bundleModule(filename) {
  const source = readSource('assets/marksman-motion/' + filename).toString('utf8');
  const stripped = source.replace(/^[ \t]*import\s+\{[^\r\n]*\}\s+from\s+(['"])\.\/(?:motion|renderer|app)\.mjs\1\s*;?[ \t]*$/gm, '');
  assert(!/^\s*import\b/m.test(stripped), `${filename}: unsupported import remains`);
  assert(!/\bimport\s*\(/.test(stripped), `${filename}: dynamic imports are not self-contained`);
  return `// ${filename}\n${stripped}`;
}

function main() {
  assert(Number(process.versions.node.split('.')[0]) >= 22, 'Node 22 or newer is required');
  let output = path.join(repo, 'build/marksman-motion/MarksmanMotion.html');
  let checkOnly = false;
  const args = process.argv.slice(2);
  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--check-only') checkOnly = true;
    else if (args[i] === '--out') {
      assert(args[i + 1] && !args[i + 1].startsWith('--'), '--out requires a file path');
      output = path.resolve(args[++i]);
    } else throw new Error(`Unknown argument: ${args[i]}`);
  }
  const assets = readAssets();
  const counts = Object.entries(assets.weapons).map(([name, weapon]) => `${name} ${weapon.boxes.length} boxes, muzzle ${weapon.muzzle.join('/')}`).join('; ');
  console.log(`PASS source checks: two approved 640x160 atlases; both soles y=76; distinct muzzle origins; ${counts}`);
  if (checkOnly) return;
  const template = readSource('assets/marksman-motion/template.html').toString('utf8');
  for (const marker of ['@DATA@', '@MODULE@']) {
    assert.equal(template.split(marker).length, 2, `Template must contain exactly one ${marker}`);
  }
  const moduleSource = ['motion.mjs', 'renderer.mjs', 'app.mjs'].map(bundleModule).join('\n\n');
  const safeData = JSON.stringify(assets).replace(/</g, '\\u003c').replace(/\u2028/g, '\\u2028').replace(/\u2029/g, '\\u2029');
  const safeModule = moduleSource.replace(/<\/script/gi, '<\\/script');
  const html = template.replace('@DATA@', () => safeData).replace('@MODULE@', () => safeModule);
  assert(!/@[A-Z][A-Z0-9_]*@/.test(html), 'Unresolved template marker');
  fs.mkdirSync(path.dirname(output), { recursive: true });
  fs.writeFileSync(output, html);
  console.log(`Built ${output} (${Buffer.byteLength(html)} bytes, self-contained; UI tests not run)`);
}

try {
  main();
} catch (error) {
  console.error(`Build failed: ${error.message}`);
  process.exitCode = 1;
}
