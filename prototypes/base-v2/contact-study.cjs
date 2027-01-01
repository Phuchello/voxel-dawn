// Horizontal guide only. Input is cumulative ground travel in logical pixels.
// The renderer must supply its calibrated pixels per stud for a real trace.
const assert = require('node:assert/strict')
const {schedule, samplePose, verify} = require('./motion-study.cjs')
const frames = schedule(16)
const stride = 32

function step(distance, facing = 1) {
  if (!Number.isFinite(distance) || distance < 0 || ![1, -1].includes(facing))
    throw RangeError('Expected nonnegative travel and a facing sign')
  const phase = (distance % stride) / stride
  const frame = Math.round(phase * frames.length) % frames.length
  const side = samplePose(phase).support
  if (!side) return {frame, side, offset: 0}
  // Reference the contact key, independent of sampling rate and costume.
  const first = side === 'far' ? 0 : 8
  const travel = phase * stride - first * 2
  const startX = frames[first][side].footPivot[0]
  const pivotX = frames[frame][side].footPivot[0]
  const drift = facing * (travel + pivotX - startX)
  // Test an integer visual offset only. Never move the physics root.
  const offset = -facing * Math.round(facing * drift)
  return {frame, side, drift, offset, residual: drift + offset}
}

if (require.main === module) {
  verify()
  const peak = {far: 0, near: 0}
  for (const sign of [1, -1]) {
    for (let i = 0; i <= 64000; i++) {
      const s = step(i / 1000, sign)
      if (!s.side) continue
      assert(s.offset === -step(i / 1000, -sign).offset)
      peak[s.side] = Math.max(peak[s.side], Math.abs(s.residual))
      assert(Math.abs(s.drift) <= 1 && Math.abs(s.offset) <= 1)
      assert(Math.abs(s.residual) <= 0.5)
    }
  }
  assert.deepEqual(step(32), step(0))
  assert.equal(step(31.99).frame, 0)
  assert.equal(step(12).side, null)
  assert.equal(step(28).side, null)
  assert.throws(() => step(NaN), RangeError)
  console.log('Peak absolute simulated X error (logical px)', peak)
}
module.exports = {step}
