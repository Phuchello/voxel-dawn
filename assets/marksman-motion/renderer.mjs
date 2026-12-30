// Offline raster study. Source artwork and gameplay modules remain unchanged.
const PART_NAMES = ["head", "torso", "leftArm", "rightArm", "scarf", "tail", "irisTail", "leftLeg", "rightLeg"];

// Inspected #40 source: only the distal ponytail moves. The capped source puts
// these same pixels eight rows lower; scalp, tie and cap remain on the head.
export const IRIS_TAIL = Object.freeze({
  frontMinX: 61, backMaxX: 18, startY: 28, endY: 38, hatYOffset: 8,
});

function makeCanvas(width = 80, height = 80) {
  const canvas = document.createElement("canvas");
  canvas.width = width;
  canvas.height = height;
  return canvas;
}

function rgbaColor(color, gain = 1) {
  const value = parseInt(color.slice(1), 16);
  return "rgb(" + [value >> 16, value >> 8 & 255, value & 255]
    .map(channel => Math.min(255, Math.round(channel * gain))).join(",") + ")";
}

// Fill polygon on the native pixel grid, without vector-edge antialiasing.
function pixelPolygon(ctx, points, color) {
  const minX = Math.floor(Math.min(...points.map(p => p.x)));
  const maxX = Math.ceil(Math.max(...points.map(p => p.x)));
  const minY = Math.floor(Math.min(...points.map(p => p.y)));
  const maxY = Math.ceil(Math.max(...points.map(p => p.y)));
  ctx.fillStyle = color;
  for (let y = minY; y <= maxY; y++) {
    for (let x = minX; x <= maxX; x++) {
      let inside = false;
      for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
        const a = points[i], b = points[j], px = x + 0.5, py = y + 0.5;
        if ((a.y > py) !== (b.y > py) &&
            px < (b.x - a.x) * (py - a.y) / (b.y - a.y) + a.x) inside = !inside;
      }
      if (inside) ctx.fillRect(x, y, 1, 1);
    }
  }
}

function projectModel([x, y, z]) {
  return { x: -z * 2.1 + x * 0.35, y: -y * 2.1 + x * 0.8 };
}

function buildWeaponGeometry(model) {
  const grip = projectModel(model.grip);
  const project = point => {
    const p = projectModel(point);
    return { x: p.x - grip.x, y: p.y - grip.y };
  };
  const faces = [];
  for (const box of [...model.boxes].sort((a, b) => b.from[0] - a.from[0])) {
    const [x0, y0, z0] = box.from, [x1, y1, z1] = box.to;
    faces.push(
      { points: [[x0,y0,z0],[x0,y1,z0],[x0,y1,z1],[x0,y0,z1]].map(project), color: rgbaColor(box.color) },
      { points: [[x0,y1,z0],[x1,y1,z0],[x1,y1,z1],[x0,y1,z1]].map(project), color: rgbaColor(box.color, 1.12) },
      { points: [[x0,y0,z0],[x1,y0,z0],[x1,y1,z0],[x0,y1,z0]].map(project), color: rgbaColor(box.color, 0.82) },
    );
  }
  return { faces, muzzle: project(model.muzzle), sourceMuzzle: model.muzzle };
}

function classifyPart(column, x, y) {
  if (column === 7) return "head";
  if (column >= 3) return y >= 43 && (x < 29 || x >= 51) ? "tail" : "head";
  if (y >= 66 && (y >= 70 || x >= 30 && x <= 50)) return x < 41 ? "leftLeg" : "rightLeg";
  if (y >= 43 && y <= 51 && x < 23) return "scarf";
  if (y >= 48 && y <= 61 && (x < 29 || x >= 51)) return x < 40 ? "leftArm" : "rightArm";
  return y <= 42 ? "head" : "torso";
}

function splitAtlas(image, columns, classify) {
  const source = makeCanvas(image.width, image.height);
  source.getContext("2d").drawImage(image, 0, 0);
  const sourceContext = source.getContext("2d");
  return [0, 1].map(row => columns.map(col => {
    const raw = sourceContext.getImageData(col * 80, row * 80, 80, 80);
    const buffers = Object.fromEntries(PART_NAMES.map(name => [name, new Uint8ClampedArray(raw.data.length)]));
    for (let y = 0; y < 80; y++) for (let x = 0; x < 80; x++) {
      const index = (y * 80 + x) * 4;
      if (!raw.data[index + 3]) continue;
      buffers[classify(col, x, y, row)].set(raw.data.subarray(index, index + 4), index);
    }
    return Object.fromEntries(PART_NAMES.map(name => {
      const canvas = makeCanvas();
      canvas.getContext("2d").putImageData(new ImageData(buffers[name], 80, 80), 0, 0);
      return [name, canvas];
    }));
  }));
}

function classifyIris(column, x, y, row) {
  const offsetY = column === 6 ? IRIS_TAIL.hatYOffset : 0;
  const belowTie = y >= IRIS_TAIL.startY + offsetY && y <= IRIS_TAIL.endY + offsetY;
  const onTailSide = row === 0 ? x >= IRIS_TAIL.frontMinX : x <= IRIS_TAIL.backMaxX;
  // Five loose/back fringe pixels join the scalp at x19+, not the tapering tail.
  const scalpFringe = row === 1 && column === 4 &&
    ((y === 32 || y === 33) && (x === 17 || x === 18) || y === 34 && x === 18);
  return belowTie && onTailSide && !scalpFringe ? "irisTail" : "head";
}

function bottomToe(canvas) {
  const { width, height } = canvas;
  const pixels = canvas.getContext("2d").getImageData(0, 0, width, height).data;
  for (let y = height - 1; y >= 0; y--) {
    const xs = [];
    for (let x = 0; x < width; x++) if (pixels[(y * width + x) * 4 + 3] > 127) xs.push(x);
    if (xs.length) return { x: xs.reduce((a, b) => a + b, 0) / xs.length, y };
  }
  return null;
}

export class MarksmanRenderer {
  constructor(assets) {
    this.assets = assets;
    this.parts = [];
    this.irisParts = [];
    this.weapons = Object.fromEntries(Object.entries(assets.weapons)
      .map(([name, model]) => [name, buildWeaponGeometry(model)]));
    this.contacts = new Map();
    this.maxRasterDrift = 0;
  }

  async load(imageLoader) {
    const load = async source => {
      if (imageLoader) return imageLoader(source);
      const image = new Image();
      image.src = source;
      await image.decode();
      return image;
    };
    this.parts = splitAtlas(await load(this.assets.atlas), [0, 1, 2, 3, 4, 5, 6, 7], classifyPart);
    if (this.assets.irisAtlas) {
      this.irisParts = splitAtlas(await load(this.assets.irisAtlas), [4, 6], classifyIris);
    }
    return this;
  }

  resetMetrics() {
    this.contacts.clear();
    this.maxRasterDrift = 0;
  }

  selected(appearance, row) {
    const hat = appearance.hat ? 1 : 0;
    const hair = appearance.hair === 2 ? this.irisParts[row]?.[hat]
      : this.parts[row][3 + appearance.hair + hat * 2];
    if (!hair) throw new Error("Iris hair requires the separately supplied Iris atlas");
    const groups = [this.parts[row][0], this.parts[row][1 + appearance.outfit], hair];
    if (hat) groups.push(this.parts[row][7]);
    return groups;
  }

  drawActor(ctx, pose, appearance, options = {}) {
    const offset = options.offset || { x: 0, y: 0 };
    const root = { x: pose.root.x + offset.x, y: pose.root.y + offset.y };
    // Rotate around the feet in a separate draw pass; no physics or HP changes.
    if (!options.lifePass && pose.lifePhase && pose.lifePhase !== "alive") {
      const phase = pose.lifePhase;
      const hurt = phase === "hurt";
      const p = phase === "falling" ? Math.min(1, pose.lifeElapsed / 0.42) :
        phase === "rising" ? 1 - Math.min(1, pose.lifeElapsed / 0.55) : phase === "dead" ? 1 : 0;
      const angle = (pose.flipX ? -1 : 1) * (hurt ?
        Math.sin(Math.PI * Math.min(1, pose.lifeElapsed / 0.22)) * 0.10 :
        (p*p*(3-2*p)) * 1.45);
      ctx.save();
      try {
        ctx.translate(root.x, root.y);
        ctx.rotate(angle);
        ctx.translate(-root.x, -root.y);
        return this.drawActor(ctx, hurt ? pose : {...pose, flash: 0, recoil: 0, lowerProgress: 1, armSwing: {left:0,right:0}}, appearance,
          {...options, lifePass: true, measure: false, debug: false});
      } finally { ctx.restore(); }
    }
    const row = pose.facing === "back" ? 1 : 0;
    const groups = this.selected(appearance, row);
    const mirror = pose.flipX ? -1 : 1;
    const report = { feet: {}, muzzle: null, flash: pose.flash > 0, maxRasterDrift: this.maxRasterDrift };
    ctx.imageSmoothingEnabled = false;

    // Feet are rastered separately. Their lowest visible pixels, not the root,
    // provide the contact measurement. Foreground occlusion is tested separately.
    for (const side of ["left", "right"]) {
      const sourceSide = pose.flipX ? (side === "left" ? "right" : "left") : side;
      const part = sourceSide + "Leg";
      const footImage = makeCanvas();
      const footContext = footImage.getContext("2d");
      for (const group of groups) footContext.drawImage(group[part], 0, 0);
      const toe = bottomToe(footImage);
      if (!toe) continue;
      const foot = pose.feet[side];
      const targetX = foot.worldX + offset.x;
      const targetY = foot.worldY + offset.y - foot.lift;
      const rasterX = Math.round(targetX - (pose.flipX ? 79 - toe.x : toe.x));
      const rasterY = Math.round(targetY - toe.y);
      // A short source-texture connector stays behind the hip and shoe.
      const hipX = root.x + (side === "left" ? -7 : 7);
      const hipY = root.y - 12 - Math.round(pose.bodyBounce);
      ctx.fillStyle = "#251d2b";
      pixelPolygon(ctx, [
        {x:hipX-3,y:hipY},{x:hipX+3,y:hipY},
        {x:targetX+3,y:targetY-4},{x:targetX-3,y:targetY-4},
      ], "#251d2b");
      ctx.save();
      ctx.translate(rasterX + (pose.flipX ? 80 : 0), rasterY);
      ctx.scale(mirror, 1);
      ctx.drawImage(footImage, 0, 0);
      ctx.restore();
      const renderedToe = {
        x: rasterX + (pose.flipX ? 79 - toe.x : toe.x) - offset.x,
        y: rasterY + toe.y - offset.y,
        stance: foot.stance, contactId: foot.contactId,
      };
      report.feet[side] = renderedToe;
      if (options.measure !== false && foot.stance) {
        const key = side + ":" + foot.contactId;
        const previous = this.contacts.get(key);
        if (previous) {
          this.maxRasterDrift = Math.max(this.maxRasterDrift,
            Math.hypot(renderedToe.x - previous.x, renderedToe.y - previous.y));
        } else this.contacts.set(key, renderedToe);
      }
    }

    const gun = this.weaponTransform(pose, offset);
    if (row === 1) report.muzzle = this.drawWeapon(ctx, pose, gun);
    const drawParts = (name, lift, shiftX = 0, shiftY = 0) => {
      ctx.save();
      ctx.translate(Math.round(root.x + shiftX), Math.round(root.y - 76 - lift + shiftY));
      ctx.scale(mirror, 1);
      for (const group of groups) ctx.drawImage(group[name], -40, 0);
      ctx.restore();
    };
    const recoilX = -Math.cos(pose.aimAngle) * pose.recoil;
    drawParts("scarf", pose.bodyBounce, mirror * Math.round(pose.scarfLag), 1);
    drawParts("torso", pose.bodyBounce, Math.round(recoilX));
    drawParts("leftArm", pose.bodyBounce, Math.round(recoilX), Math.round(pose.armSwing.left));
    drawParts("rightArm", pose.bodyBounce, Math.round(recoilX * 2), Math.round(pose.armSwing.right));
    drawParts("head", pose.headBounce);
    drawParts("tail", pose.headBounce, mirror * Math.round(pose.scarfLag * 0.35));
    if (appearance.hair === 2) this.drawIrisTail(ctx, pose, appearance.hat, offset);
    if (row === 0) report.muzzle = this.drawWeapon(ctx, pose, gun);
    if (pose.flash > 0 && !pose.lowered) {
      const p = report.muzzle;
      ctx.fillStyle = "#ffce70";
      ctx.fillRect(Math.round(p.x)-3, Math.round(p.y), 7, 1);
      ctx.fillRect(Math.round(p.x), Math.round(p.y)-3, 1, 7);
      ctx.fillStyle = "#fff3bd";
      ctx.fillRect(Math.round(p.x)-1, Math.round(p.y)-1, 3, 3);
    }
    if (options.debug) {
      for (const toe of Object.values(report.feet)) {
        ctx.fillStyle = toe.stance ? "#86e9ca" : "#e8a96c";
        ctx.fillRect(Math.round(toe.x + offset.x)-2, Math.round(toe.y + offset.y)+2, 5, 1);
      }
      ctx.fillStyle = "#f792ad";
      ctx.fillRect(Math.round(report.muzzle.x), Math.round(report.muzzle.y), 1, 1);
    }
    report.maxRasterDrift = this.maxRasterDrift;
    return report;
  }

  drawIrisTail(ctx, pose, hat, offset = { x: 0, y: 0 }) {
    const row = pose.facing === "back" ? 1 : 0;
    const source = this.irisParts[row][hat ? 1 : 0].irisTail;
    const start = IRIS_TAIL.startY + (hat ? IRIS_TAIL.hatYOffset : 0);
    const end = IRIS_TAIL.endY + (hat ? IRIS_TAIL.hatYOffset : 0);
    const lagX = Math.max(-2.25, Math.min(2.25, pose.hairLag?.x || 0));
    const lagY = Math.max(-1.25, Math.min(1.25, pose.hairLag?.y || 0));
    const weight = y => {
      const p = Math.max(0, Math.min(1, (y - start) / (end - start)));
      return p * p * (3 - 2 * p);
    };
    ctx.save();
    ctx.imageSmoothingEnabled = false;
    ctx.translate(Math.round(pose.root.x + offset.x),
      Math.round(pose.root.y + offset.y - 76 - pose.headBounce));
    ctx.scale(pose.flipX ? -1 : 1, 1);
    for (let y = start; y <= end; y++) {
      const strength = weight(y);
      const top = Math.round(y + lagY * strength);
      const bottom = Math.round(y + 1 + lagY * weight(y + 1));
      // Integer row stretching preserves coverage when the tip moves vertically.
      if (bottom > top) ctx.drawImage(source, 0, y, 80, 1,
        -40 + Math.round(lagX * strength), top, 80, bottom - top);
    }
    ctx.restore();
  }

  weaponTransform(pose, offset = { x: 0, y: 0 }) {
    const side = pose.flipX ? -1 : 1;
    let angle = pose.aimAngle;
    if (pose.lowerProgress) {
      const target = side > 0 ? 1.0 : Math.PI - 1.0;
      const shortest = Math.atan2(Math.sin(target - angle), Math.cos(target - angle));
      angle += shortest * pose.lowerProgress;
    }
    angle += side * (Math.sin(pose.reloadProgress * Math.PI) * 0.6 +
      Math.sin(pose.switchProgress * Math.PI) * 0.45);
    const flip = Math.cos(angle) < 0 ? -1 : 1;
    const rotation = flip < 0 ? angle - Math.PI : angle;
    const mount = {
      x: pose.root.x + offset.x + side * 14 - Math.cos(pose.aimAngle) * pose.recoil * 2,
      y: pose.root.y + offset.y - 19 - pose.bodyBounce +
        Math.round(pose.armSwing.right),
    };
    const transform = point => ({
      x: mount.x + point.x * flip * Math.cos(rotation) - point.y * Math.sin(rotation),
      y: mount.y + point.x * flip * Math.sin(rotation) + point.y * Math.cos(rotation),
    });
    return { transform, mount };
  }

  drawWeapon(ctx, pose, transform) {
    const geometry = this.weapons[pose.weapon];
    for (const face of geometry.faces) pixelPolygon(ctx, face.points.map(transform.transform), face.color);
    return transform.transform(geometry.muzzle);
  }
}

export function drawMeasurementFloor(ctx, width, height, theme, camera = { x: 0, y: 0 }) {
  const palette = theme === "Blood Moon"
    ? ["#251724", "#3c2531", "#44303b", "#79525c", "#a77868"]
    : ["#131e2b", "#243445", "#2b3d4d", "#516674", "#8ea49c"];
  ctx.fillStyle = palette[0];
  ctx.fillRect(0, 0, width, height);
  const tile = 24;
  for (let y = Math.floor(camera.y / tile) - 1; y < (camera.y + height) / tile + 1; y++) {
    for (let x = Math.floor(camera.x / tile) - 1; x < (camera.x + width) / tile + 1; x++) {
      const sx = Math.round(x * tile - camera.x), sy = Math.round(y * tile - camera.y);
      ctx.fillStyle = (x + y) % 2 ? palette[1] : palette[2];
      ctx.fillRect(sx + 1, sy + 1, tile - 2, tile - 2);
      ctx.fillStyle = palette[3];
      ctx.fillRect(sx + 5, sy + 4, 7, 1);
    }
  }
  // Fixed reference stones stay in floor coordinates as the camera moves.
  for (const point of [{x:120,y:180},{x:240,y:180},{x:312,y:132}]) {
    ctx.fillStyle = palette[4];
    ctx.fillRect(Math.round(point.x-camera.x)-2,Math.round(point.y-camera.y)-1,5,3);
  }
}

export function drawTestForeground(ctx, camera = {x:0,y:0}) {
  ctx.fillStyle = "#111a23";
  ctx.fillRect(286-camera.x, 158-camera.y, 25, 30);
  ctx.fillStyle = "#3f5361";
  ctx.fillRect(284-camera.x, 154-camera.y, 29, 7);
  ctx.fillStyle = "#69828a";
  ctx.fillRect(286-camera.x, 154-camera.y, 25, 2);
}
