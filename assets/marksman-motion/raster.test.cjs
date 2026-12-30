'use strict';

// Native Canvas checks and silent exports. This does not launch a browser or Studio.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { createRequire } = require('node:module');
const { pathToFileURL } = require('node:url');
const nativeRequire = createRequire(__filename);
const { createCanvas, loadImage, ImageData } = nativeRequire('@napi-rs/canvas');
const repo = path.resolve(__dirname, '../..');
const output = path.join(repo, 'build/marksman-motion');
const results = {
  environment: { engine: '@napi-rs/canvas', version: nativeRequire('@napi-rs/canvas/package.json').version,
    node: process.version, scope: 'Native Canvas raster checks; no browser, Chromium or Roblox Studio validation.' },
  tests: [], exports: {},
};
global.document = { createElement(name) { assert.equal(name, 'canvas'); return createCanvas(80, 80); } };
global.ImageData = ImageData;

const pixels = canvas => canvas.getContext('2d').getImageData(0, 0, canvas.width, canvas.height).data;
const rgba = (data, width, x, y) => data.subarray((y * width + x) * 4, (y * width + x) * 4 + 4);
const different = (a, b) => a.some((value, i) => Math.abs(value - b[i]) > 1);
const png = (canvas, filename) => fs.writeFileSync(path.join(output, filename), canvas.toBuffer('image/png'));
const check = (name, fn) => {
  try { const details = fn(); results.tests.push({ name, status: 'PASS', ...details }); console.log('PASS', name); }
  catch (error) { results.tests.push({ name, status: 'FAIL', error: error.message }); console.error('FAIL', name, error.message); }
};

function sourceComposite(image, irisImage, appearance, back) {
  const canvas = createCanvas(80, 80), ctx = canvas.getContext('2d');
  const draw = (source, column) => ctx.drawImage(source, column * 80, back ? 80 : 0, 80, 80, 0, 0, 80, 80);
  draw(image, 0); draw(image, 1 + appearance.outfit);
  if (appearance.hair === 2) draw(irisImage, 4 + appearance.hat * 2);
  else draw(image, 3 + appearance.hair + appearance.hat * 2);
  if (appearance.hat) draw(image, 7);
  return canvas;
}

function opaqueCount(data, width, x0, y0, x1, y1) {
  let count = 0;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (rgba(data, width, x, y)[3] > 127) count++;
  }
  return count;
}

function nearestScale(canvas, scale = 2) {
  const enlarged = createCanvas(canvas.width * scale, canvas.height * scale);
  const ctx = enlarged.getContext('2d');
  ctx.imageSmoothingEnabled = false;
  ctx.drawImage(canvas, 0, 0, enlarged.width, enlarged.height);
  return enlarged;
}

function label(ctx, first, second, width = 128) {
  ctx.fillStyle = '#111a27'; ctx.fillRect(0, 0, width, 27);
  ctx.fillStyle = '#ecede8'; ctx.font = '10px sans-serif'; ctx.fillText(first, 6, 11);
  ctx.fillStyle = '#a9bbc5'; ctx.font = '9px sans-serif'; ctx.fillText(second, 6, 23);
}

async function main() {
  fs.mkdirSync(path.join(output, 'frames'), { recursive: true });
  const html = fs.readFileSync(path.join(output, 'MarksmanMotion.html'), 'utf8');
  const literal = html.match(/window\.MOTION_ASSETS\s*=\s*(\{[^\n]*\})\s*;\s*<\/script>/);
  assert(literal, 'Built HTML must contain a JSON MOTION_ASSETS assignment');
  const assets = JSON.parse(literal[1]);
  results.provenance = assets.provenance;
  results.moduleHashes = Object.fromEntries(['motion.mjs', 'renderer.mjs'].map(file => [file,
    createHash('sha256').update(fs.readFileSync(path.join(__dirname, file))).digest('hex').slice(0, 12)]));
  for (const [file, hash] of Object.entries(results.moduleHashes)) {
    assert.equal(assets.provenance.sourceHashes[`assets/marksman-motion/${file}`], hash,
      `Rebuild HTML before testing changed ${file}`);
  }
  const { createState, step, getPose } = await import(pathToFileURL(path.join(__dirname, 'motion.mjs')));
  const { MarksmanRenderer, drawMeasurementFloor } = await import(pathToFileURL(path.join(__dirname, 'renderer.mjs')));
  const renderer = await new MarksmanRenderer(assets).load(loadImage);
  const image = await loadImage(assets.atlas);
  assert(assets.irisAtlas, 'Rebuild HTML with the separately imported approved Iris source first');
  const irisImage = await loadImage(assets.irisAtlas);
  const hairNames = ['Silver bob', 'Copper braids', 'Iris ponytail'];
  const combinations = [];
  for (const back of [false, true]) for (const hat of [0, 1]) for (const hair of [0, 1, 2]) for (const outfit of [0, 1]) {
    combinations.push({ back, hair, hat, outfit });
  }

  check('24 static combinations retain normalized soles, boots and head/face samples', () => {
    const samples = [];
    for (const appearance of combinations) {
      const canvas = createCanvas(128, 128), ctx = canvas.getContext('2d');
      const pose = getPose(createState({ x: 64, y: 100, facing: appearance.back ? 'back' : 'front' }));
      const report = renderer.drawActor(ctx, pose, appearance, { measure: false });
      const actual = pixels(canvas), expected = pixels(sourceComposite(image, irisImage, appearance, appearance.back));
      let sole = -1, headSamples = 0, mismatches = 0;
      for (let y = 0; y < 128; y++) if (opaqueCount(actual, 128, 0, y, 127, y)) sole = y;
      assert.equal(sole, 100, JSON.stringify(appearance) + ': normalized sole row');
      const boots = {};
      for (const side of ['left', 'right']) {
        assert(report.feet[side], `${side} foot is absent`);
        assert.equal(report.feet[side].y, 100);
        const center = side === 'left' ? 57 : 71;
        boots[side] = opaqueCount(actual, 128, center - 5, 93, center + 5, 100);
        assert(boots[side] >= 12, `${side} boot is missing visible pixels`);
      }
      for (let y = 27; y <= 41; y++) for (let x = 30; x <= 50; x++) {
        const original = rgba(expected, 80, x, y);
        if (original[3] < 254) continue;
        headSamples++;
        if (different(original, rgba(actual, 128, 24 + x, 24 + y))) mismatches++;
      }
      assert(headSamples >= 30, 'Head/face source sample unexpectedly empty');
      assert.equal(mismatches, 0, 'Opaque head/face pixels differ from approved static layers');
      samples.push({ ...appearance, sole, boots, headSamples });
    }
    return { combinations: samples.length, samples };
  });

  check('Iris hat changes preserve the same distal tail pixels and side without cap-brim overlap', () => {
    const original = createCanvas(640, 160), originalContext = original.getContext('2d');
    originalContext.drawImage(irisImage, 0, 0);
    const samples = [];
    let maskPixelsChecked = 0, capConfigurations = 0, capPixelsChecked = 0;
    // Approved #40's distal lock only: excludes the scalp and cap-adjusted tie.
    // Five back-loose fringe pixels touch this rectangle but belong to the scalp.
    const scalpBoundary = [[17, 32], [18, 32], [17, 33], [18, 33], [18, 34]];
    const inTail = (row, hat, x, y) => {
      const localY = y - hat * 8;
      return (row ? x <= 18 : x >= 61) && localY >= 28 && localY <= 38 &&
        !(row && scalpBoundary.some(([sx, sy]) => x === sx && localY === sy));
    };
    const center = canvas => {
      const data = pixels(canvas); let x = 0, y = 0, count = 0;
      for (let py = 0; py < canvas.height; py++) for (let px = 0; px < canvas.width; px++) {
        if (rgba(data, canvas.width, px, py)[3] > 127) { x += px; y += py; count++; }
      }
      assert(count > 20, 'Iris distal tail is empty');
      return { x: x / count, y: y / count, pixels: count };
    };
    for (let row = 0; row < 2; row++) {
      const sources = [4, 6].map(column => originalContext.getImageData(column * 80, row * 80, 80, 80).data);
      for (let hat = 0; hat < 2; hat++) {
        const extracted = pixels(renderer.irisParts[row][hat].irisTail);
        for (let y = 0; y < 80; y++) for (let x = 0; x < 80; x++) {
          if (inTail(row, hat, x, y)) {
            assert(!different(rgba(extracted, 80, x, y), rgba(sources[hat], 80, x, y)), 'Iris extraction altered source pixels');
            if (rgba(extracted, 80, x, y)[3] > 127) maskPixelsChecked++;
          } else assert.equal(rgba(extracted, 80, x, y)[3], 0, 'Moving mask includes scalp or tie');
        }
      }
      if (row === 1) {
        const head = pixels(renderer.irisParts[row][0].head);
        for (const [x, y] of scalpBoundary) {
          assert(!different(rgba(head, 80, x, y), rgba(sources[0], 80, x, y)),
            'Back scalp fringe was lost instead of remaining head-attached');
        }
      }
      for (let y = 28; y <= 38; y++) for (let x = 0; x < 80; x++) if (inTail(row, 0, x, y)) {
        assert(!different(rgba(sources[0], 80, x, y), rgba(sources[1], 80, x, y + 8)), 'Hat changes the distal lock instead of lowering its tie');
      }
      for (const flipX of [false, true]) {
        const base = { ...getPose(createState({ x: 64, y: 100, facing: row ? 'back' : 'front' })),
          flipX, hairLag: { x: 0, y: 0 } };
        const centers = [];
        for (let hat = 0; hat < 2; hat++) {
          const tail = createCanvas(128, 128), actor = createCanvas(128, 128);
          renderer.drawIrisTail(tail.getContext('2d'), base, hat);
          renderer.drawActor(actor.getContext('2d'), base, { hair: 2, hat, outfit: 1 }, { measure: false });
          const actual = pixels(actor), headTop = Math.round(base.root.y - 76 - base.headBounce);
          for (let y = 28 + hat * 8; y <= 38 + hat * 8; y++) for (let x = 0; x < 80; x++) {
            if (!inTail(row, hat, x, y) || rgba(sources[hat], 80, x, y)[3] < 254) continue;
            const worldX = flipX ? base.root.x + 39 - x : base.root.x - 40 + x;
            assert(!different(rgba(actual, 128, worldX, headTop + y), rgba(sources[hat], 80, x, y)), 'Static Iris tail changed in the full rendered actor');
          }
          centers.push(center(tail));
        }
        assert.equal(centers[0].x, centers[1].x, 'Hat toggle changed the tail side');
        assert(Math.abs(centers[1].y - centers[0].y - 8) < 1e-9, 'Unexpected extra hat registration offset');
        assert.equal(Math.sign(centers[0].x - base.root.x), (row ? -1 : 1) * (flipX ? -1 : 1));
        samples.push({ facing: base.facing, flipX, loose: centers[0], capped: centers[1] });

        const cap = createCanvas(80, 80), capContext = cap.getContext('2d');
        capContext.drawImage(image, 7 * 80, row * 80, 80, 80, 0, 0, 80, 80);
        const capMask = createCanvas(128, 128), cm = capMask.getContext('2d');
        cm.translate(base.root.x, Math.round(base.root.y - 76 - base.headBounce));
        cm.scale(flipX ? -1 : 1, 1); cm.drawImage(cap, -40, 0);
        const capData = pixels(capMask);
        for (const [x, y] of [[0, 0], [-2.25, -1.25], [-2.25, 1.25], [2.25, -1.25], [2.25, 1.25]]) {
          const pose = { ...base, hairLag: { x, y } }, tail = createCanvas(128, 128), actor = createCanvas(128, 128);
          renderer.drawIrisTail(tail.getContext('2d'), pose, 1);
          renderer.drawActor(actor.getContext('2d'), pose, { hair: 2, hat: 1, outfit: 1 }, { measure: false });
          const tailData = pixels(tail), actorData = pixels(actor);
          for (let p = 0; p < capData.length; p += 4) if (capData[p + 3] > 127) {
            assert.equal(tailData[p + 3], 0, 'Moving Iris tail intersects the cap-brim mask');
            assert(!different(actorData.subarray(p, p + 4), capData.subarray(p, p + 4)), 'Moving tail overwrote visible cap pixels');
            capPixelsChecked++;
          }
          capConfigurations++;
        }
      }
    }
    return { samples, maskPixelsChecked, capConfigurations, capPixelsChecked, capOverlapPixels: 0,
      sourceMask: 'Front x>=61, back x<=18; y28..38 loose / y36..46 capped; excludes scalp, tie and five back-fringe boundary pixels',
      backScalpBoundary: scalpBoundary, retainedScalpPixels: scalpBoundary.length };
  });

  check('Iris turn lag visibly deforms the tail, keeps its root fixed and settles after rest', () => {
    const state = createState({ x: 64, y: 100 });
    for (let frame = 0; frame < 60; frame++) step(state, { aimX: 1, aimY: 0 }, 1 / 120);
    let changedFrames = 0, peakChangedPixels = 0, finalChangedPixels = 0, maxX = 0, maxY = 0;
    for (let frame = 0; frame < 300; frame++) {
      step(state, { aimX: -1, aimY: 0.2 }, 1 / 120);
      const pose = getPose(state), actual = createCanvas(128, 128), rest = createCanvas(128, 128);
      renderer.drawIrisTail(actual.getContext('2d'), pose, 1);
      renderer.drawIrisTail(rest.getContext('2d'), { ...pose, hairLag: { x: 0, y: 0 } }, 1);
      const a = pixels(actual), b = pixels(rest); let changed = 0;
      for (let p = 0; p < a.length; p += 4) if (different(a.subarray(p, p + 4), b.subarray(p, p + 4))) changed++;
      if (changed) changedFrames++;
      peakChangedPixels = Math.max(peakChangedPixels, changed); finalChangedPixels = changed;
      maxX = Math.max(maxX, Math.abs(pose.hairLag.x)); maxY = Math.max(maxY, Math.abs(pose.hairLag.y));
      assert.equal(pose.root.x, 64); assert.equal(pose.root.y, 100);
      const anchorRow = Math.round(pose.root.y - 76 - pose.headBounce) + 36;
      for (let x = 0; x < 128; x++) assert(!different(rgba(a, 128, x, anchorRow), rgba(b, 128, x, anchorRow)), 'Tail root row moved with the tip');
    }
    assert(changedFrames >= 3 && peakChangedPixels > 0, 'Model hair lag did not produce visible tail motion');
    assert(maxX <= 2.25 && maxY <= 1.25, 'Turn lag exceeded safe native-pixel bounds');
    assert.equal(finalChangedPixels, 0, 'Iris remained raster-displaced after rest');
    assert(Math.hypot(getPose(state).hairLag.x, getPose(state).hairLag.y) < 0.05, 'Hair spring did not settle');
    return { frames: 300, frameRate: 120, changedFrames, peakChangedPixels, finalChangedPixels,
      maxLagX: maxX, maxLagY: maxY, tailRootRowDrift: 0, actorRootDrift: 0 };
  });

  check('2 s run and 8 Hz fire retain raster foot contacts through a mid-burst turn', () => {
    renderer.resetMetrics();
    const canvas = createCanvas(384, 224), ctx = canvas.getContext('2d');
    drawMeasurementFloor(ctx, 384, 224, 'Night');
    const floor = new Uint8ClampedArray(pixels(canvas));
    const state = createState({ x: 106, y: 166 });
    const appearances = { hair: 1, hat: 0, outfit: 0 };
    const first = new Map();
    let independentSamples = 0, skippedOverlap = 0, independentDrift = 0, reportError = 0;
    let maxReportedDrift = 0, rasterDeltaFrames = 0, lastFeet = null;
    for (let frame = 0; frame < 240; frame++) {
      const turned = frame >= 120;
      step(state, { moveX: 1, run: true, fire: true, aimX: turned ? -1 : 1, aimY: turned ? -0.25 : 0.25 }, 1 / 120);
      const pose = getPose(state);
      drawMeasurementFloor(ctx, 384, 224, 'Night');
      const report = renderer.drawActor(ctx, pose, appearances);
      maxReportedDrift = Math.max(maxReportedDrift, report.maxRasterDrift);
      const actual = pixels(canvas);
      const positions = JSON.stringify(Object.values(report.feet).map(f => [f.x, f.y]));
      if (lastFeet !== null && positions !== lastFeet) rasterDeltaFrames++;
      lastFeet = positions;
      for (const side of ['left', 'right']) {
        const foot = pose.feet[side];
        if (!foot.stance) continue;
        const other = pose.feet[side === 'left' ? 'right' : 'left'];
        const row = Math.round(foot.worldY);
        if (Math.round(other.worldY - other.lift) >= row && Math.abs(other.worldX - foot.worldX) < 22) {
          skippedOverlap++; continue; // An overlapping shoe cannot be segmented independently from this raster.
        }
        const xs = [];
        for (let x = Math.floor(foot.worldX - 10); x <= Math.ceil(foot.worldX + 10); x++) {
          if (different(rgba(actual, 384, x, row), rgba(floor, 384, x, row))) xs.push(x);
        }
        assert(xs.length > 0, `${side} planted foot has no sampled sole pixels`);
        const measured = { x: xs.reduce((a, b) => a + b, 0) / xs.length, y: row };
        const key = `${side}:${foot.contactId}`, initial = first.get(key);
        if (initial) independentDrift = Math.max(independentDrift, Math.hypot(measured.x - initial.x, measured.y - initial.y));
        else first.set(key, measured);
        reportError = Math.max(reportError, Math.hypot(measured.x - report.feet[side].x, measured.y - report.feet[side].y));
        independentSamples++;
      }
    }
    assert.equal(state.totalShots, 16, 'Two seconds must contain 16 Rifle shots');
    assert(first.size >= 5 && independentSamples >= 120, 'Insufficient independent support-interval coverage');
    assert(rasterDeltaFrames >= 100, 'Continuous firing replaced or froze the visible leg cycle');
    assert(maxReportedDrift <= 1, `Renderer-reported toe drift ${maxReportedDrift}px`);
    assert(independentDrift <= 1, `Independent raster toe drift ${independentDrift}px`);
    assert(reportError <= 1, `Reported toe differs from sampled output by ${reportError}px`);
    return { frames: 240, frameRate: 120, shots: state.totalShots, supportIntervals: first.size,
      independentSamples, skippedOverlap, rasterDeltaFrames, maxReportedDrift,
      independentDrift, reportError, fixedCamera: true, fixedFloorReference: { x: 120, y: 180 } };
  });

  check('Weapon-specific muzzle projection and flash pixels share a transform; Camp suppresses flash', () => {
    const samples = [];
    for (const turned of [false, true]) for (const weapon of ['Rifle', 'Shotgun']) {
      const state = createState({ x: 120, y: 166, weapon });
      step(state, { fire: true, aimX: turned ? -1 : 1, aimY: turned ? -0.3 : 0.3 }, 1 / 120);
      const pose = getPose(state), on = createCanvas(256, 224), off = createCanvas(256, 224);
      const report = renderer.drawActor(on.getContext('2d'), pose, { hair: 0, hat: 0, outfit: 1 }, { measure: false });
      renderer.drawActor(off.getContext('2d'), { ...pose, flash: 0 }, { hair: 0, hat: 0, outfit: 1 }, { measure: false });
      const lit = pixels(on), dark = pixels(off), changed = [];
      for (let y = 0; y < 224; y++) for (let x = 0; x < 256; x++) {
        if (different(rgba(lit, 256, x, y), rgba(dark, 256, x, y))) changed.push({ x, y });
      }
      assert(changed.length >= 9, 'Flash has no visible raster footprint');
      const center = {
        x: (Math.min(...changed.map(p => p.x)) + Math.max(...changed.map(p => p.x))) / 2,
        y: (Math.min(...changed.map(p => p.y)) + Math.max(...changed.map(p => p.y))) / 2,
      };
      const flashError = Math.hypot(center.x - report.muzzle.x, center.y - report.muzzle.y);
      assert(flashError <= 1, `Flash center is ${flashError}px from the transformed muzzle`);
      samples.push({ weapon, facing: pose.facing, muzzle: report.muzzle, flashCenter: center, flashError });
    }
    for (const facing of ['front', 'back']) {
      const pair = samples.filter(sample => sample.facing === facing);
      assert(Math.hypot(pair[0].muzzle.x - pair[1].muzzle.x, pair[0].muzzle.y - pair[1].muzzle.y) > 2,
        `${facing}: Rifle and Shotgun reuse one muzzle coordinate`);
    }
    const camp = createState({ x: 120, y: 166 });
    step(camp, { camp: true, fire: true }, 0.25);
    const pose = getPose(camp), clear = createCanvas(256, 224), forced = createCanvas(256, 224);
    assert.equal(camp.totalShots, 0); assert.equal(pose.flash, 0);
    renderer.drawActor(clear.getContext('2d'), pose, { hair: 0, hat: 0, outfit: 1 }, { measure: false });
    renderer.drawActor(forced.getContext('2d'), { ...pose, flash: 1 }, { hair: 0, hat: 0, outfit: 1 }, { measure: false });
    assert.deepEqual(pixels(clear), pixels(forced), 'Lowered Camp pose emitted flash pixels');
    return { samples, campShots: camp.totalShots, campFlashPixels: 0 };
  });

  const sheet = createCanvas(768, 544), sheetContext = sheet.getContext('2d');
  sheetContext.fillStyle = '#111a27'; sheetContext.fillRect(0, 0, 768, 544);
  sheetContext.fillStyle = '#ecede8'; sheetContext.font = '12px sans-serif';
  sheetContext.fillText('24 SOURCE COMBINATIONS / BOB + BRAIDS + IRIS / NEUTRAL MEASURED FLOOR / OFFLINE STUDY', 8, 15);
  for (let i = 0; i < combinations.length; i++) {
    const appearance = combinations[i], panel = createCanvas(128, 128), ctx = panel.getContext('2d');
    drawMeasurementFloor(ctx, 128, 128, 'Night');
    const pose = getPose(createState({ x: 64, y: 110, facing: appearance.back ? 'back' : 'front' }));
    renderer.drawActor(ctx, pose, appearance, { measure: false });
    label(ctx, `${appearance.back ? 'Back' : 'Front'} / ${hairNames[appearance.hair]}`,
      `${appearance.outfit ? 'Tide mantle' : 'Trail coat'} / ${appearance.hat ? 'Cap on' : 'Cap off'}`);
    sheetContext.drawImage(panel, (i % 6) * 128, 32 + Math.floor(i / 6) * 128);
  }
  png(nearestScale(sheet), 'contact-sheet.png');

  const looks = [
    { hair: 2, outfit: 1, first: 'Iris ponytail', second: 'Tide mantle' },
    { hair: 0, outfit: 1, first: 'Silver bob', second: 'Tide mantle' },
    { hair: 1, outfit: 0, first: 'Copper braids', second: 'Trail coat' },
    { hair: 1, outfit: 1, first: 'Copper braids', second: 'Tide mantle' },
  ];
  const timeline = time => ({
    moveX: time >= 0.5 && time < 3 ? 1 : 0,
    run: time >= 1 && time < 3,
    aimX: time >= 2 && time < 4 ? -1 : 1,
    aimY: time >= 2 && time < 4 ? -0.25 : 0.25,
    fire: time >= 1 && time < 3 || time >= 4.1 && time < 4.35,
    camp: time < 0.5 || time >= 3.2 && time < 4,
    weapon: time >= 3.65 ? 'Shotgun' : 'Rifle',
    reload: time >= 4.4 && time < 4.42,
  });
  const state = createState({ x: 106, y: 166 });
  for (let frame = 0; frame < 60; frame++) {
    const time = frame / 12;
    while (state.time < time - 1e-9) step(state, timeline(state.time), Math.min(1 / 120, time - state.time));
    if (!frame) step(state, timeline(0), 0);
    const pose = getPose(state), montage = createCanvas(512, 152), ctx = montage.getContext('2d');
    ctx.fillStyle = '#111a27'; ctx.fillRect(0, 0, 512, 24);
    ctx.fillStyle = '#ecede8'; ctx.font = '10px sans-serif'; ctx.fillText('MARKSMAN / NATIVE CANVAS / SILENT STUDY', 6, 11);
    ctx.fillStyle = '#a9bbc5'; ctx.font = '9px sans-serif'; ctx.fillText('Measured floor / not V8 / no Studio capture', 6, 22);
    const camera = { x: Math.round(pose.root.x - 64), y: pose.root.y - 110 };
    for (let i = 0; i < looks.length; i++) {
      const look = looks[i], panel = createCanvas(128, 128), pc = panel.getContext('2d');
      drawMeasurementFloor(pc, 128, 128, time >= 2.5 ? 'Blood Moon' : 'Night', camera);
      renderer.drawActor(pc, pose, { ...look, hat: time >= 3.45 ? 1 : 0 },
        { offset: { x: -camera.x, y: -camera.y }, measure: false });
      label(pc, look.first, look.second);
      pc.fillStyle = '#111a27'; pc.fillRect(0, 116, 128, 12);
      pc.fillStyle = '#d5e1e2'; pc.font = '9px sans-serif';
      const action = pose.reloading ? 'Reload' : pose.switching ? 'Switch' : pose.lowered ? 'Camp rest' : pose.moving ? pose.speed > 38 ? 'Run + fire' : 'Walk' : 'Idle';
      pc.fillText(`${action} / ${pose.facing}`, 4, 125);
      ctx.drawImage(panel, i * 128, 24);
    }
    png(nearestScale(montage), `frames/frame-${String(frame).padStart(3, '0')}.png`);
  }
  results.exports = { contactSheet: 'contact-sheet.png', contactDimensions: [1536, 1088],
    frames: 60, fps: 12, durationSeconds: 5, frameDimensions: [1024, 304],
    framePattern: 'frames/frame-%03d.png', scale: '2x nearest-neighbor',
    timeline: 'Idle, walk, run/fire, mid-burst turn, stop, Camp lower, hat change, Shotgun switch, reload',
    background: 'Neutral measured floor; no V7/V8 assets or claimed integration', audio: false };
  const failed = results.tests.filter(test => test.status === 'FAIL').length;
  results.status = failed ? 'FAIL' : 'PASS';
  fs.writeFileSync(path.join(output, 'raster-results.json'), JSON.stringify(results, null, 2) + '\n');
  console.log(`Exported contact sheet and 60 silent native-raster frames. ${failed} test group(s) failed.`);
  if (failed) process.exitCode = 1;
}

main().catch(error => {
  results.status = 'ERROR'; results.error = error.stack;
  fs.mkdirSync(output, { recursive: true });
  fs.writeFileSync(path.join(output, 'raster-results.json'), JSON.stringify(results, null, 2) + '\n');
  console.error(error); process.exitCode = 1;
});
