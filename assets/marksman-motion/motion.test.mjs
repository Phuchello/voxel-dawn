// These are deterministic model-space checks, not raster or Roblox Studio measurements.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createState, step, getPose, WEAPONS } from './motion.mjs';

const near = (actual, expected, tolerance = 1e-8) =>
  assert.ok(Math.abs(actual - expected) <= tolerance, `${actual} != ${expected}`);

function simulate(state, seconds, input, sample = () => {}, hz = 120) {
  const frames = Math.round(seconds * hz);
  for (let frame = 0; frame < frames; frame++) {
    step(state, typeof input === 'function' ? input(frame / hz) : input, 1 / hz);
    sample(getPose(state), state.events);
  }
  return getPose(state);
}

function stanceAudit() {
  const contacts = new Map();
  let samples = 0, maxDrift = 0;
  return {
    sample(pose) {
      for (const [name, foot] of Object.entries(pose.feet)) {
        if (!foot.stance) continue;
        const key = `${name}:${foot.contactId}`;
        if (!contacts.has(key)) contacts.set(key, [foot.worldX, foot.worldY]);
        const [x, y] = contacts.get(key);
        maxDrift = Math.max(maxDrift, Math.hypot(foot.worldX - x, foot.worldY - y));
        near(foot.lift, 0); samples++;
      }
    },
    verify() {
      assert.ok(samples > 120, 'enough planted samples must be examined');
      assert.ok(contacts.size >= 5, 'both feet must establish multiple contacts');
      near(maxDrift, 0, 1e-10);
      return maxDrift;
    },
  };
}

test('weapon cadence and reload values retain the existing gameplay configuration', () => {
  assert.equal(WEAPONS.Rifle.fireRate, 8);
  assert.equal(WEAPONS.Rifle.magazineSize, 30);
  assert.equal(WEAPONS.Rifle.reloadTime, 1.35);
  assert.equal(WEAPONS.Shotgun.fireRate, 1.6);
  assert.equal(WEAPONS.Shotgun.magazineSize, 6);
  assert.equal(WEAPONS.Shotgun.reloadTime, 1.8);
  assert.ok(!('muzzle' in WEAPONS.Rifle), 'renderer owns projected muzzle geometry');
});

test('two seconds of strafe plus sustained rifle fire never freeze gait or either foot', () => {
  const state = createState(), audit = stanceAudit(), shots = [], movingSamples = [];
  const result = simulate(state, 2, { moveX: 1, fire: true, aimX: 1, aimY: 0.3 }, (pose, events) => {
    audit.sample(pose);
    shots.push(...events.filter(event => event.type === 'shot'));
    if (pose.time > 0.3) movingSamples.push(pose);
  });
  assert.equal(shots.length, 16);
  assert.equal(result.ammo, 14);
  assert.ok(result.root.x > 45);
  for (let i = 1; i < shots.length; i++) near(shots[i].time - shots[i - 1].time, 0.125);
  for (const name of ['left', 'right']) {
    assert.ok(movingSamples.some(pose => pose.feet[name].stance));
    assert.ok(movingSamples.some(pose => !pose.feet[name].stance && pose.feet[name].lift > 2));
    const positions = new Set(movingSamples.map(pose => pose.feet[name].localX.toFixed(3)));
    assert.ok(positions.size > 30, `${name} leg must continue moving during repeated recoil`);
  }
  audit.verify();
});

test('turning mid-burst and releasing fire keep model-space support contacts fixed', () => {
  const state = createState(), audit = stanceAudit();
  let previous = getPose(state), stoppedShots;
  simulate(state, 3, time => ({
    moveX: time < 1.2 ? 1 : -1, moveY: time < 0.7 ? 0 : 0.4,
    aimX: time < 1 ? 1 : -1, aimY: time < 1 ? 0.5 : -0.5,
    fire: time < 2, run: true,
  }), pose => {
    audit.sample(pose);
    assert.ok(Math.hypot(pose.root.x - previous.root.x, pose.root.y - previous.root.y) < 0.5);
    if (pose.time > 2 + 1e-7) {
      stoppedShots ??= pose.totalShots;
      assert.equal(pose.totalShots, stoppedShots);
    }
    previous = pose;
  });
  assert.equal(previous.facing, 'back');
  assert.equal(previous.flipX, true);
  assert.equal(previous.flash, 0);
  assert.ok(previous.speed > 49);
  audit.verify();
});

test('reload and weapon switching do not alter locomotion or refill the other magazine', () => {
  const actions = createState({ ammo: 2 }), reference = createState();
  let reloadObserved = false, switchObserved = false, shotDuringBlockedAction = false;
  for (let frame = 0; frame < 420; frame++) {
    const time = frame / 120;
    const common = { moveX: 0.8, moveY: 0.6, run: true };
    const input = { ...common, fire: time < 0.2 || time > 2.8,
      reload: frame === 30, weapon: time >= 2.1 ? 'Shotgun' : 'Rifle' };
    step(actions, input, 1 / 120);
    step(reference, common, 1 / 120);
    const a = getPose(actions), b = getPose(reference);
    near(a.root.x, b.root.x); near(a.root.y, b.root.y); near(a.gaitPhase, b.gaitPhase);
    for (const name of ['left', 'right']) {
      near(a.feet[name].worldX, b.feet[name].worldX);
      near(a.feet[name].worldY, b.feet[name].worldY);
      assert.equal(a.feet[name].stance, b.feet[name].stance);
    }
    reloadObserved ||= a.reloading; switchObserved ||= a.switching;
    if ((a.reloading || a.switching) && a.shotsThisStep) shotDuringBlockedAction = true;
  }
  assert.ok(reloadObserved && switchObserved);
  assert.equal(shotDuringBlockedAction, false);
  assert.equal(actions.magazines.Rifle, 30);
  assert.equal(getPose(actions).weapon, 'Shotgun');
  assert.ok(getPose(actions).ammo < 6);
});

test('shotgun has its own cadence and reload completion, without catch-up bursts', () => {
  const state = createState({ weapon: 'Shotgun' }), shots = [];
  simulate(state, 2, { fire: true, moveX: 1 }, (_pose, events) => shots.push(...events.filter(e => e.type === 'shot')));
  assert.equal(shots.length, 4);
  for (let i = 1; i < shots.length; i++) near(shots[i].time - shots[i - 1].time, 0.625);
  step(state, { reload: true, moveX: 1 }, 0);
  simulate(state, 1.8, { reload: true, moveX: 1 });
  assert.equal(getPose(state).reloading, false);
  assert.equal(getPose(state).ammo, 6);
  step(state, { fire: true, moveX: 1 }, 1 / 60);
  assert.equal(getPose(state).shotsThisStep, 1);
  assert.equal(getPose(state).ammo, 5);
});

test('Camp suppresses held fire and lowers the weapon while gait remains available', () => {
  const state = createState();
  const pose = simulate(state, 2, { fire: true, camp: true, moveX: 1 });
  assert.equal(pose.totalShots, 0);
  assert.equal(pose.ammo, 30);
  assert.equal(pose.flash, 0);
  assert.equal(pose.lowered, true);
  near(pose.lowerProgress, 1);
  assert.ok(pose.root.x > 45);
  step(state, { fire: true }, 1 / 60);
  assert.equal(getPose(state).shotsThisStep, 1);
});

test('stationary facing hysteresis and appearance-adjacent changes cannot move the root', () => {
  const state = createState({ x: 15, y: 23 });
  for (const [aimY, facing] of [[-0.2, 'back'], [0.02, 'back'], [0.07, 'back'], [0.2, 'front'], [-0.07, 'front']]) {
    step(state, { aimX: 1, aimY }, 1 / 60);
    const pose = getPose(state);
    assert.equal(pose.facing, facing);
    near(pose.root.x, 15); near(pose.root.y, 23);
    near(pose.feet.left.worldX, 8); near(pose.feet.right.worldX, 22);
    near(pose.feet.left.worldY, 23); near(pose.feet.right.worldY, 23);
  }
});

test('stopping settles both feet without moving the root after deceleration', () => {
  const state = createState();
  simulate(state, 1.1, { moveX: 1, moveY: 0.25, run: true });
  let restingRoot;
  simulate(state, 1, {}, pose => {
    if (pose.speed === 0) {
      restingRoot ??= { ...pose.root };
      near(pose.root.x, restingRoot.x); near(pose.root.y, restingRoot.y);
    }
  });
  const pose = getPose(state);
  assert.equal(pose.moving, false);
  assert.equal(pose.settling, false);
  assert.equal(pose.feet.left.stance, true);
  assert.equal(pose.feet.right.stance, true);
  near(pose.feet.left.localX, -7); near(pose.feet.right.localX, 7);
  near(pose.feet.left.localY, 0); near(pose.feet.right.localY, 0);
});

test('60 Hz and 120 Hz sampling produce the same deterministic constant-input trajectory', () => {
  const slow = createState(), fast = createState(), input = { moveX: 1, moveY: 0.2, run: true, fire: true };
  const a = simulate(slow, 2, input, () => {}, 60), b = simulate(fast, 2, input, () => {}, 120);
  near(a.root.x, b.root.x); near(a.root.y, b.root.y); near(a.gaitPhase, b.gaitPhase);
  assert.equal(a.totalShots, b.totalShots);
  for (const name of ['left', 'right']) {
    near(a.feet[name].worldX, b.feet[name].worldX);
    near(a.feet[name].worldY, b.feet[name].worldY);
    near(a.feet[name].lift, b.feet[name].lift);
  }
});

test('a stationary turn gives hair delayed damped motion without moving the root or feet', () => {
  const state = createState({ x: 15, y: 23 });
  simulate(state, 0.5, { aimX: 1, aimY: 0 });
  const start = getPose(state), magnitudes = [];
  assert.ok(start.hairLag && Number.isFinite(start.hairLag.x) && Number.isFinite(start.hairLag.y));
  near(start.hairLag.x, 0); near(start.hairLag.y, 0);
  simulate(state, 2.5, { aimX: -1, aimY: 0.2 }, pose => {
    assert.ok(Number.isFinite(pose.hairLag.x) && Number.isFinite(pose.hairLag.y));
    magnitudes.push(Math.hypot(pose.hairLag.x, pose.hairLag.y));
    near(pose.root.x, start.root.x); near(pose.root.y, start.root.y);
    for (const side of ['left', 'right']) {
      near(pose.feet[side].worldX, start.feet[side].worldX);
      near(pose.feet[side].worldY, start.feet[side].worldY);
      assert.equal(pose.feet[side].stance, true);
    }
  });
  const peak = Math.max(...magnitudes), peakFrame = magnitudes.indexOf(peak);
  assert.ok(peak > 0.5, `Turn lag must become visible on the native grid, peak=${peak}`);
  assert.ok(peakFrame > 0 && peakFrame < 60, 'Hair should follow the turn with a short delay');
  assert.ok(peak < 8, 'Hair lag must remain bounded within the source cell margin');
  assert.ok(magnitudes.at(-1) < 0.05, 'Hair must settle after the turn instead of drifting continuously');
});

test('turn lag settles consistently at 60 Hz and 120 Hz', () => {
  const profile = time => ({ aimX: time < 0.5 ? 1 : -1, aimY: time < 0.5 ? 0 : -0.2 });
  const slow = simulate(createState(), 1.25, profile, () => {}, 60);
  const fast = simulate(createState(), 1.25, profile, () => {}, 120);
  near(slow.hairLag.x, fast.hairLag.x, 1e-7);
  near(slow.hairLag.y, fast.hairLag.y, 1e-7);
  near(slow.root.x, 0); near(fast.root.x, 0);
});
