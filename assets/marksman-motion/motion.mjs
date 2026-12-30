// Offline pose study only. Floor units are native preview pixels, not Roblox studs.
// Cadence, magazine size and reload time match src/shared/Config/Weapons.luau.
export const WEAPONS = Object.freeze({
  Rifle: Object.freeze({ id: 'VoxelRifle', label: 'Voxel Rifle', fireRate: 8,
    fireInterval: 1 / 8, magazineSize: 30, reloadTime: 1.35, recoilTime: 0.14, flashTime: 0.045 }),
  Shotgun: Object.freeze({ id: 'PixelShotgun', label: 'Pixel Shotgun', fireRate: 1.6,
    fireInterval: 1 / 1.6, magazineSize: 6, reloadTime: 1.8, recoilTime: 0.26, flashTime: 0.065 }),
});

const FIXED_STEP = 1 / 120;
const STEP_DISTANCE = 12;
const WALK_SPEED = 26;
const RUN_SPEED = 50;
const SWITCH_TIME = 0.28;
const SETTLE_TIME = 0.14;
const EPSILON = 1e-9;
const clamp = (n, low = 0, high = 1) => Math.max(low, Math.min(high, n));
const smooth = n => n * n * (3 - 2 * n);
const other = name => name === 'left' ? 'right' : 'left';
const number = (value, fallback = 0) => Number.isFinite(value) ? value : fallback;
const approach = (value, target, amount) => value + clamp(target - value, -amount, amount);
const validWeapon = name => Object.hasOwn(WEAPONS, name);

function foot(x, y, offset) {
  return { worldX: x + offset.x, worldY: y + offset.y, offset: { ...offset },
    fromX: x + offset.x, fromY: y + offset.y, lift: 0, stance: true, contactId: 0 };
}

export function createState(options = {}) {
  const x = number(options.x), y = number(options.y);
  const weapon = options.weapon ?? 'Rifle';
  if (!validWeapon(weapon)) throw new RangeError(`Unknown weapon: ${weapon}`);
  const left = options.footOffsets?.left ?? { x: -7, y: 0 };
  const right = options.footOffsets?.right ?? { x: 7, y: 0 };
  const magazines = { Rifle: WEAPONS.Rifle.magazineSize, Shotgun: WEAPONS.Shotgun.magazineSize };
  magazines[weapon] = Math.floor(clamp(number(options.ammo, magazines[weapon]), 0, magazines[weapon]));
  return {
    time: 0, x, y, vx: 0, vy: 0, weapon, magazines,
    life: { phase: 'alive', elapsed: 0 },
    facing: options.facing === 'back' ? 'back' : 'front', flipX: options.flipX === true,
    aimAngle: 0, aimX: 1, aimY: 0, camp: false, lowerProgress: 0,
    totalShots: 0, shotsThisStep: 0, events: [],
    lastShotTime: -Infinity, lastShotWeapon: null,
    nextShotTime: { Rifle: 0, Shotgun: 0 }, reload: null, switching: null,
    dashUntil: -Infinity, dashReadyAt: 0, dashDirection: { x: 1, y: 0 },
    feet: { left: foot(x, y, left), right: foot(x, y, right) },
    motion: { walking: false, halfStep: 0, stepDistance: 0, totalDistance: 0,
      support: 'left', swingStart: 0, direction: { x: 1, y: 0 }, settle: null, queue: [] },
    hair: { x: 0, y: 0, vx: 0, vy: 0, aimAngle: 0,
      facing: options.facing === 'back' ? 'back' : 'front', flipX: options.flipX === true },
    _previousReload: false, _previousDash: false, _knownX: x, _knownY: y,
  };
}

function land(f, x, y) {
  f.worldX = x; f.worldY = y; f.lift = 0; f.stance = true; f.contactId += 1;
}

function lift(f) {
  f.fromX = f.worldX; f.fromY = f.worldY; f.stance = false;
}

function beginWalk(state) {
  const m = state.motion;
  // On a restart during the settling step, retain whichever foot is still planted.
  if (!state.feet[m.support].stance && state.feet[other(m.support)].stance) {
    m.support = other(m.support); m.halfStep += 1; m.stepDistance = 0;
  }
  m.walking = true; m.settle = null; m.queue = [];
  m.swingStart = m.stepDistance / STEP_DISTANCE;
  lift(state.feet[other(m.support)]);
}

function walkFeet(state, distance) {
  const m = state.motion;
  if (!m.walking) beginWalk(state);
  m.totalDistance += distance;
  m.stepDistance += distance;
  while (m.stepDistance >= STEP_DISTANCE) {
    m.stepDistance -= STEP_DISTANCE;
    m.halfStep += 1;
    m.support = other(m.support);
    const f = state.feet[m.support];
    land(f, state.x + f.offset.x + m.direction.x * STEP_DISTANCE / 2,
      state.y + f.offset.y + m.direction.y * STEP_DISTANCE / 2);
    m.swingStart = 0;
    lift(state.feet[other(m.support)]);
  }
  const swing = state.feet[other(m.support)];
  const progress = clamp((m.stepDistance / STEP_DISTANCE - m.swingStart) / (1 - m.swingStart));
  const alpha = smooth(progress);
  const targetX = state.x + swing.offset.x + m.direction.x * STEP_DISTANCE / 2;
  const targetY = state.y + swing.offset.y + m.direction.y * STEP_DISTANCE / 2;
  swing.worldX = swing.fromX + (targetX - swing.fromX) * alpha;
  swing.worldY = swing.fromY + (targetY - swing.fromY) * alpha;
  swing.lift = Math.sin(Math.PI * progress) * (3.5 + clamp((Math.hypot(state.vx, state.vy) - WALK_SPEED) / 24) * 1.5);
  // The supporting foot's world coordinates are intentionally never re-derived from the root.
}

function settleFeet(state, dt) {
  const m = state.motion;
  if (m.walking) {
    m.walking = false;
    m.queue = [other(m.support), m.support];
    m.settle = null;
  }
  while (!m.settle && m.queue.length) {
    const name = m.queue.shift(), f = state.feet[name];
    const x = state.x + f.offset.x, y = state.y + f.offset.y;
    if (Math.hypot(f.worldX - x, f.worldY - y) < EPSILON && f.lift < EPSILON) {
      if (!f.stance) land(f, x, y);
      continue;
    }
    m.settle = { name, elapsed: 0, fromX: f.worldX, fromY: f.worldY, fromLift: f.lift, x, y };
    f.stance = false;
  }
  const current = m.settle;
  if (!current) return;
  current.elapsed += dt;
  const p = clamp(current.elapsed / SETTLE_TIME), a = smooth(p);
  const f = state.feet[current.name];
  f.worldX = current.fromX + (current.x - current.fromX) * a;
  f.worldY = current.fromY + (current.y - current.fromY) * a;
  f.lift = current.fromLift * (1 - a) + Math.sin(Math.PI * p) * 1.5;
  if (p >= 1) { land(f, current.x, current.y); m.settle = null; }
}

function finishActions(state) {
  const change = state.switching;
  if (change) {
    if (state.time + EPSILON >= change.startedAt + SWITCH_TIME / 2) state.weapon = change.to;
    if (state.time + EPSILON >= change.startedAt + SWITCH_TIME) {
      state.events.push({ type: 'switch-end', time: change.startedAt + SWITCH_TIME, weapon: change.to });
      state.switching = null;
    }
  }
  const reload = state.reload;
  if (reload && state.time + EPSILON >= reload.startedAt + WEAPONS[reload.weapon].reloadTime) {
    state.magazines[reload.weapon] = WEAPONS[reload.weapon].magazineSize;
    state.events.push({ type: 'reload-end', time: reload.startedAt + WEAPONS[reload.weapon].reloadTime, weapon: reload.weapon });
    state.reload = null;
  }
}

function commands(state, input) {
  const ax = number(input.aimX, state.aimX), ay = number(input.aimY, state.aimY);
  const aimLength = Math.hypot(ax, ay);
  if (aimLength > EPSILON) {
    state.aimX = ax / aimLength; state.aimY = ay / aimLength;
    state.aimAngle = Math.atan2(state.aimY, state.aimX);
    if (state.aimY > 0.08) state.facing = 'front';
    else if (state.aimY < -0.08) state.facing = 'back';
    if (state.aimX > 0.08) state.flipX = false;
    else if (state.aimX < -0.08) state.flipX = true;
  }
  state.camp = input.camp === true;
  const wanted = input.weapon ?? state.switching?.to ?? state.weapon;
  if (validWeapon(wanted) && wanted !== (state.switching?.to ?? state.weapon)) {
    state.reload = null;
    state.switching = { from: state.weapon, to: wanted, startedAt: state.time };
    state.events.push({ type: 'switch-start', time: state.time, weapon: wanted });
  }
  if (input.reload && !state._previousReload && !state.reload && !state.switching &&
      state.magazines[state.weapon] < WEAPONS[state.weapon].magazineSize) {
    state.reload = { weapon: state.weapon, startedAt: state.time };
    state.events.push({ type: 'reload-start', time: state.time, weapon: state.weapon });
  }
  if (input.dash && !state._previousDash && state.time + EPSILON >= state.dashReadyAt) {
    let x = number(input.moveX), y = number(input.moveY), length = Math.hypot(x, y);
    if (length < EPSILON) { x = state.aimX; y = state.aimY; length = 1; }
    state.dashDirection = { x: x / length, y: y / length };
    state.dashUntil = state.time + 0.16;
    state.dashReadyAt = state.time + 1.4;
  }
  state._previousReload = input.reload === true;
  state._previousDash = input.dash === true;
}

function fire(state, input) {
  if (!input.fire || state.camp || state.reload || state.switching || state.magazines[state.weapon] <= 0) return;
  const weapon = state.weapon, definition = WEAPONS[weapon];
  const readyAt = state.nextShotTime[weapon];
  if (state.time + EPSILON < readyAt) return;
  // Discard missed firing opportunities after a pause/reload; never emit a catch-up burst.
  const shotAt = state.time - readyAt < FIXED_STEP + EPSILON ? readyAt : state.time;
  state.nextShotTime[weapon] = shotAt + definition.fireInterval;
  state.lastShotTime = shotAt; state.lastShotWeapon = weapon;
  state.magazines[weapon] -= 1; state.totalShots += 1; state.shotsThisStep += 1;
  state.events.push({ type: 'shot', time: shotAt, weapon, ammo: state.magazines[weapon] });
}

function move(state, input, dt) {
  let ix = number(input.moveX), iy = number(input.moveY);
  const inputLength = Math.hypot(ix, iy);
  if (inputLength > 1) { ix /= inputLength; iy /= inputLength; }
  const speed = input.run ? RUN_SPEED : WALK_SPEED;
  const targetX = ix * speed, targetY = iy * speed;
  const previousX = state.vx, previousY = state.vy;
  if (state.time < state.dashUntil - EPSILON) {
    state.vx = state.dashDirection.x * 100; state.vy = state.dashDirection.y * 100;
  } else {
    const dx = targetX - state.vx, dy = targetY - state.vy, difference = Math.hypot(dx, dy);
    const braking = inputLength < EPSILON || targetX * state.vx + targetY * state.vy < 0;
    const amount = Math.min(1, (braking ? 190 : 140) * dt / Math.max(difference, EPSILON));
    state.vx += dx * amount; state.vy += dy * amount;
  }
  const dx = (previousX + state.vx) * 0.5 * dt, dy = (previousY + state.vy) * 0.5 * dt;
  const distance = Math.hypot(dx, dy);
  state.x += dx; state.y += dy;
  state._knownX = state.x; state._knownY = state.y;
  if (distance > EPSILON) {
    state.motion.direction = { x: dx / distance, y: dy / distance };
    walkFeet(state, distance);
  } else settleFeet(state, dt);
  state.lowerProgress = approach(state.lowerProgress, state.camp ? 1 : 0, dt * 6);
}

function translateExplicitReset(state) {
  const dx = state.x - state._knownX, dy = state.y - state._knownY;
  if (!dx && !dy) return;
  for (const f of Object.values(state.feet)) {
    f.worldX += dx; f.worldY += dy; f.fromX += dx; f.fromY += dy;
  }
  const s = state.motion.settle;
  if (s) { s.fromX += dx; s.fromY += dy; s.x += dx; s.y += dy; }
  state._knownX = state.x; state._knownY = state.y;
}

function moveHair(state, dt) {
  const hair = state.hair;
  let turn = Math.atan2(Math.sin(state.aimAngle - hair.aimAngle),
    Math.cos(state.aimAngle - hair.aimAngle));
  // A discrete front/back or left/right view change also gives a small tug.
  // Read it only inside a simulation substep: paused view controls cannot move hair.
  if ((state.facing !== hair.facing || state.flipX !== hair.flipX) && Math.abs(turn) < Math.PI / 3) {
    turn = (Math.sign(turn) || (state.facing === 'back' ? -1 : 1)) * Math.PI / 3;
  }
  const mirror = state.flipX ? -1 : 1;
  hair.vx = clamp(hair.vx - turn * mirror * 14, -32, 32);
  hair.vy = clamp(hair.vy - Math.abs(turn) * 5, -16, 16);
  hair.aimAngle = state.aimAngle;
  hair.facing = state.facing;
  hair.flipX = state.flipX;

  const motion = state.motion;
  const phase = ((motion.halfStep % 2) + motion.stepDistance / STEP_DISTANCE) / 2;
  const movement = clamp(Math.hypot(state.vx, state.vy) / WALK_SPEED);
  // Spring attenuation at running cadence still leaves a visible one-pixel tip sway.
  const targetX = Math.sin((phase - 0.12) * Math.PI * 2) * movement;
  const targetY = (1 - Math.cos(phase * Math.PI * 4)) * movement * 0.15;
  // Damped spring at the same <= 1/120 s substeps as locomotion. Native source pixels;
  // it has no effect on body, contacts, action timing or the selected hairstyle.
  hair.vx += ((targetX - hair.x) * 144 - hair.vx * 20) * dt;
  hair.vy += ((targetY - hair.y) * 144 - hair.vy * 20) * dt;
  hair.x = clamp(hair.x + hair.vx * dt, -2.25, 2.25);
  hair.y = clamp(hair.y + hair.vy * dt, -1.25, 1.25);
  if (Math.abs(hair.x) === 2.25 && hair.x * hair.vx > 0) hair.vx = 0;
  if (Math.abs(hair.y) === 1.25 && hair.y * hair.vy > 0) hair.vy = 0;
}

export function step(state, input = {}, dt = 0) {
  if (!Number.isFinite(dt) || dt < 0) throw new RangeError('dt must be a finite nonnegative number');
  translateExplicitReset(state);
  state.shotsThisStep = 0; state.events = [];
  const life = state.life;
  if (input.revive && life.phase === 'dead') {
    life.phase = 'rising'; life.elapsed = 0;
  } else if (input.defeat && (life.phase === 'alive' || life.phase === 'hurt')) {
    life.phase = 'falling'; life.elapsed = 0;
    state.reload = state.switching = null;
    state.dashUntil = -Infinity;
    state.vx = state.vy = 0;
    state.lastShotTime = -Infinity;
    state.motion.walking = false; state.motion.settle = null; state.motion.queue = [];
    for (const f of Object.values(state.feet)) land(f, state.x + f.offset.x, state.y + f.offset.y);
  } else if (input.hurt && life.phase === 'alive') {
    life.phase = 'hurt'; life.elapsed = 0;
  }
  if (life.phase === 'falling' || life.phase === 'dead' || life.phase === 'rising') {
    life.elapsed += dt;
    state.time += dt;
    if (life.phase === 'falling' && life.elapsed >= 0.42) { life.phase = 'dead'; life.elapsed = 0; }
    if (life.phase === 'rising' && life.elapsed >= 0.55) { life.phase = 'alive'; life.elapsed = 0; }
    return state;
  }
  if (life.phase === 'hurt') {
    life.elapsed += dt;
    if (life.elapsed >= 0.22) { life.phase = 'alive'; life.elapsed = 0; }
  }
  commands(state, input);
  let remaining = dt;
  while (remaining > EPSILON) {
    const h = Math.min(FIXED_STEP, remaining);
    finishActions(state);
    fire(state, input);
    move(state, input, h);
    moveHair(state, h);
    state.time += h;
    finishActions(state);
    remaining -= h;
  }
  return state;
}

export function getPose(state) {
  const m = state.motion, speed = Math.hypot(state.vx, state.vy);
  const gaitPhase = ((m.halfStep % 2) + m.stepDistance / STEP_DISTANCE) / 2;
  const movement = clamp(speed / WALK_SPEED);
  // Reach one native pixel after raster rounding so the idle breath is visible.
  const breathing = (Math.sin(state.time * Math.PI / 1.8) + 1) * 0.35;
  const bounce = (1 - Math.cos(gaitPhase * Math.PI * 4)) * 0.8 * movement;
  const definition = WEAPONS[state.weapon];
  const sinceShot = state.time - state.lastShotTime;
  const activeShot = !state.camp && state.lastShotWeapon === state.weapon;
  const feet = {};
  for (const [name, f] of Object.entries(state.feet)) {
    feet[name] = { worldX: f.worldX, worldY: f.worldY,
      localX: f.worldX - state.x, localY: f.worldY - state.y,
      lift: f.lift, stance: f.stance, contactId: f.contactId };
  }
  const arm = Math.sin(gaitPhase * Math.PI * 2) * movement * 2;
  return {
    lifePhase: state.life.phase, lifeElapsed: state.life.elapsed,
    time: state.time, root: { x: state.x, y: state.y }, velocity: { x: state.vx, y: state.vy },
    speed, gaitPhase, moving: speed > 0.01, settling: m.settle !== null || m.queue.length > 0,
    distance: m.totalDistance, feet, bodyBounce: bounce + breathing * (1 - movement),
    headBounce: bounce * 0.85 + breathing * (1 - movement), armSwing: { left: -arm, right: arm },
    scarfLag: Math.sin((gaitPhase - 0.12) * Math.PI * 2) * movement * 1.7 + breathing * (1 - movement),
    hairLag: { x: state.hair.x, y: state.hair.y },
    facing: state.facing, flipX: state.flipX, aimAngle: state.aimAngle, weapon: state.weapon,
    recoil: activeShot ? clamp(1 - sinceShot / definition.recoilTime) : 0,
    flash: activeShot ? clamp(1 - sinceShot / definition.flashTime) : 0,
    reloading: state.reload !== null,
    reloadProgress: state.reload ? clamp((state.time - state.reload.startedAt) / WEAPONS[state.reload.weapon].reloadTime) : 0,
    switching: state.switching !== null,
    switchProgress: state.switching ? clamp((state.time - state.switching.startedAt) / SWITCH_TIME) : 0,
    ammo: state.magazines[state.weapon], maxAmmo: definition.magazineSize,
    totalShots: state.totalShots, shotsThisStep: state.shotsThisStep,
    lowered: state.camp, lowerProgress: state.lowerProgress,
    dashing: state.time < state.dashUntil - EPSILON,
  };
}
