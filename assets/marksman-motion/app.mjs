import { createState, step, getPose } from "./motion.mjs";
import { MarksmanRenderer, drawMeasurementFloor, drawTestForeground } from "./renderer.mjs";

const stage = document.getElementById("stage");
const context = stage.getContext("2d");
const appearance = { hair: 2, hat: 0, outfit: 1 };
const choices = { weapon: "Rifle", theme: "Night", sequence: "showcase", camp: false, contacts: true, foreground: false };
const pressed = new Set();
const signals = { fire: false, reload: false, dash: false, hurt: false, defeat: false, revive: false };
let actor = createState({ x: 106, y: 166 });
let playing = !matchMedia("(prefers-reduced-motion: reduce)").matches;
let clock = 0, lastFrame = 0, manualAim = { x: 1, y: 0.2 }, report = null;
let renderer;
const camera = { x: 0, y: 0 };

function paintButtons(id, value) {
  document.querySelectorAll("#" + id + " button").forEach(button =>
    button.setAttribute("aria-pressed", String(button.dataset.value) === String(value)));
}
function enterManual() {
  choices.weapon = actor.switching?.to || actor.weapon;
  manualAim = { x: actor.aimX, y: actor.aimY };
  choices.sequence = "manual";
  document.getElementById("sequence").value = "manual";
}
function restart() {
  actor = createState({ x: 106, y: 166, weapon: choices.weapon });
  clock = 0;
  signals.fire = signals.reload = signals.dash = signals.hurt = signals.defeat = signals.revive = pointerFiring = false;
  pressed.clear();
  document.getElementById("fire").setAttribute("aria-pressed", "false");
  camera.x = camera.y = 0;
  renderer.resetMetrics();
  render();
}
for (const id of ["hair", "hat", "outfit", "weapon", "theme"]) {
  document.getElementById(id).addEventListener("click", event => {
    const button = event.target.closest("button[data-value]");
    if (!button) return;
    if (id === "weapon") enterManual();
    if (id in appearance) appearance[id] = Number(button.dataset.value);
    else choices[id] = button.dataset.value;
    if (id === "weapon") step(actor, { weapon: choices.weapon, camp: choices.camp }, 0);
    paintButtons(id, button.dataset.value);
    render();
  });
}
document.getElementById("sequence").addEventListener("change", event => {
  choices.sequence = event.target.value;
  restart();
});
for (const id of ["camp", "contacts", "foreground"]) {
  document.getElementById(id).addEventListener("change", event => {
    choices[id] = event.target.checked;
    if (id === "camp") step(actor, { camp: choices.camp }, 0);
    render();
  });
}
document.getElementById("play").onclick = () => {
  playing = !playing;
  document.getElementById("play").textContent = playing ? "Pause" : "Play";
};
document.getElementById("reset").onclick = restart;
document.getElementById("fire").onclick = () => {
  signals.fire = !signals.fire;
  document.getElementById("fire").setAttribute("aria-pressed", String(signals.fire));
};
document.getElementById("reload").onclick = () => { signals.reload = true; };
document.getElementById("dash").onclick = () => { signals.dash = true; };
for (const id of ["hurt","defeat","revive"]) {
  document.getElementById(id).onclick = () => { enterManual(); signals[id] = true; };
}
for (const [id, y] of [["front", 1], ["back", -1]]) {
  document.getElementById(id).onclick = () => {
    enterManual();
    manualAim = { x: 0.7, y };
    step(actor, { aimX: manualAim.x, aimY: manualAim.y, camp: choices.camp, weapon: choices.weapon }, 0);
    render();
  };
}
function setZoom(scale) {
  stage.style.width = 384 * scale + "px";
  stage.style.height = 224 * scale + "px";
  document.getElementById("native").setAttribute("aria-pressed", String(scale === 1));
  document.getElementById("zoom").setAttribute("aria-pressed", String(scale === 2));
}
document.getElementById("native").onclick = () => setZoom(1);
document.getElementById("zoom").onclick = () => setZoom(2);
if (innerWidth < 780) setZoom(1);

window.addEventListener("keydown", event => {
  if (/INPUT|SELECT|BUTTON/.test(event.target.tagName)) return;
  if (["Space", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight"].includes(event.code)) event.preventDefault();
  pressed.add(event.code);
  if (event.code === "KeyR" && !event.repeat) signals.reload = true;
  if (event.code === "Space" && !event.repeat) signals.dash = true;
  if (event.code === "Digit1" || event.code === "Digit2") {
    enterManual();
    choices.weapon = event.code === "Digit1" ? "Rifle" : "Shotgun";
    step(actor, { weapon: choices.weapon, camp: choices.camp }, 0);
    render();
  }
});
window.addEventListener("keyup", event => pressed.delete(event.code));
window.addEventListener("blur", () => { pressed.clear(); pointerFiring = false; });
let pointerFiring = false;
function aimFromPointer(event) {
  const rect = stage.getBoundingClientRect();
  manualAim = { x: (event.clientX - rect.left) * 384 / rect.width + camera.x - actor.x,
    y: (event.clientY - rect.top) * 224 / rect.height + camera.y - actor.y + 20 };
}
stage.addEventListener("pointermove", aimFromPointer);
stage.addEventListener("pointerdown", event => {
  stage.focus();
  stage.setPointerCapture(event.pointerId);
  aimFromPointer(event);
  pointerFiring = true;
});
stage.addEventListener("pointerup", () => { pointerFiring = false; });
stage.addEventListener("pointercancel", () => { pointerFiring = false; });

function inputAt(time) {
  const input = { moveX: 0, moveY: 0, aimX: 1, aimY: 0.2, run: false,
    fire: signals.fire || pointerFiring, reload: signals.reload, dash: signals.dash,
    weapon: choices.weapon, camp: choices.camp, hurt: signals.hurt, defeat: signals.defeat, revive: signals.revive };
  if (choices.sequence === "manual") {
    input.moveX = Number(pressed.has("KeyD") || pressed.has("ArrowRight")) - Number(pressed.has("KeyA") || pressed.has("ArrowLeft"));
    input.moveY = Number(pressed.has("KeyS") || pressed.has("ArrowDown")) - Number(pressed.has("KeyW") || pressed.has("ArrowUp"));
    input.aimX = manualAim.x; input.aimY = manualAim.y;
    input.run = pressed.has("ShiftLeft") || pressed.has("ShiftRight");
  } else if (choices.sequence === "strafe") {
    input.moveX = time >= 0.6 && time < 2.6 ? 1 : 0;
    input.run = true;
    input.fire ||= time >= 0.6 && time < 2.6;
    input.aimX = time < 1.6 ? 1 : -1;
    input.aimY = time < 1.6 ? 0.25 : -0.25;
  } else if (choices.sequence === "reload") {
    input.moveX = time >= 0.5 && time < 5.5 ? 1 : 0;
    input.run = true;
    input.fire ||= time >= 0.6 && time < 1.6;
    // A sustained request is edge-triggered by the engine and cannot fall
    // between display frames as a short event window could.
    input.reload ||= time >= 1.7 && time < 3.4;
    input.weapon = time >= 3.4 ? "Shotgun" : "Rifle";
    input.fire ||= time >= 4 && time < 5.5;
  } else {
    input.moveX = time >= 0.8 && time < 4.5 ? 1 : 0;
    input.run = time >= 2.4 && time < 4.5;
    input.aimX = time < 5.1 ? 1 : -0.8;
    input.aimY = time < 5.1 ? 0.2 : -0.7;
    input.fire ||= time >= 2.4 && time < 4.4;
  }
  return input;
}

function render() {
  if (!renderer) return;
  const pose = getPose(actor);
  camera.x = Math.round(pose.root.x < 80 ? pose.root.x - 80 : Math.max(0, pose.root.x - 290));
  camera.y = Math.round(pose.root.y < 90 ? pose.root.y - 90 : Math.max(0, pose.root.y - 185));
  drawMeasurementFloor(context, 384, 224, choices.theme, camera);
  context.fillStyle = "#0d161d";
  context.beginPath();
  context.ellipse(pose.root.x - camera.x, pose.root.y - camera.y + 2, 17, 4, 0, 0, Math.PI * 2);
  context.fill();
  if (choices.foreground && pose.root.y >= 188) drawTestForeground(context, camera);
  report = renderer.drawActor(context, pose, appearance, { offset: { x: -camera.x, y: -camera.y }, debug: choices.contacts });
  if (choices.foreground && pose.root.y < 188) drawTestForeground(context, camera);
  document.getElementById("clock").textContent = clock.toFixed(2) + " s";
  document.getElementById("movement").textContent = pose.lifePhase !== "alive" ? pose.lifePhase.toUpperCase() : pose.dashing ? "DASH" : pose.moving ? pose.speed > 38 ? "RUN" : "WALK" : "IDLE";
  document.getElementById("ammo").textContent = pose.ammo + " / " + pose.maxAmmo;
  document.getElementById("shots").textContent = String(pose.totalShots);
  document.getElementById("drift").textContent = report.maxRasterDrift.toFixed(1) + " px";
  document.getElementById("action-note").textContent = pose.reloading ? "Reloading - the leg cycle continues." :
    pose.switching ? "Switching weapon - each model keeps its own muzzle." :
    pose.lowered ? "Camp rest - the gun is lowered and shooting is disabled." :
    "Shooting and reload never replace the leg cycle.";
  document.getElementById("sequence-label").textContent = choices.sequence === "manual" ? "MANUAL / WASD + POINTER" :
    choices.sequence === "strafe" ? "2 SECOND STRAFE / SUSTAINED FIRE" :
    choices.sequence === "reload" ? "RUN / RELOAD / SWITCH" : "WALK / RUN / STOP / TURN";
  paintButtons("weapon", actor.switching?.to || pose.weapon);
}

document.getElementById("save").onclick = event => {
  const output = document.createElement("canvas");
  output.width = 128; output.height = 112;
  const pose = getPose(actor);
  renderer.drawActor(output.getContext("2d"), pose, appearance,
    { offset: { x: 64 - pose.root.x, y: 96 - pose.root.y }, measure: false });
  event.currentTarget.href = output.toDataURL("image/png");
};

try {
  renderer = await new MarksmanRenderer(window.MOTION_ASSETS).load();
  document.getElementById("play").textContent = playing ? "Pause" : "Play";
  render();
  // Explicit test API for deterministic browser checks and exported frames.
  window.motionStudy = {
    get state() { return actor; }, get pose() { return getPose(actor); },
    get report() { return report; }, appearance, choices, renderer,
    setPlaying(value) { playing = value; document.getElementById("play").textContent = value ? "Pause" : "Play"; },
    reset: restart, render,
    advance(dt, input) {
      step(actor, input || inputAt(clock), dt); clock += dt; render(); return report;
    },
    setAppearance(values) { Object.assign(appearance, values); for (const key of ["hair","hat","outfit"]) paintButtons(key, appearance[key]); render(); },
    sample(time, sequence = choices.sequence) {
      choices.sequence = sequence; restart();
      for (let t = 0; t < time - 1e-8; t += 1/120) step(actor, inputAt(t), Math.min(1/120,time-t));
      clock = time; render(); return report;
    },
  };
  function animate(timestamp) {
    const dt = Math.min(1/30, (timestamp - (lastFrame || timestamp)) / 1000);
    lastFrame = timestamp;
    if (playing && dt > 0) {
      if (choices.sequence !== "manual" && clock > 7) restart();
      step(actor, inputAt(clock), dt); clock += dt;
      signals.reload = signals.dash = signals.hurt = signals.defeat = signals.revive = false;
      render();
    }
    requestAnimationFrame(animate);
  }
  requestAnimationFrame(animate);
} catch (error) {
  document.getElementById("error").textContent = "Preview could not load: " + error.message;
  throw error;
}
