import test from 'node:test';
import assert from 'node:assert/strict';
import {createState,step,getPose} from './motion.mjs';
for (const weapon of ['Rifle','Shotgun']) {
  test(weapon + ' defeat and revive suppress movement and shots', () => {
    const s=createState({weapon});
    step(s,{fire:true,moveX:1},0.2);
    const shots=s.totalShots;
    step(s,{defeat:true,fire:true,moveX:1},0.01);
    const x=s.x;
    assert.equal(getPose(s).lifePhase,'falling');
    step(s,{fire:true,moveX:1,reload:true,dash:true},0.5);
    assert.equal(getPose(s).lifePhase,'dead');
    assert.equal(s.x,x);
    assert.equal(s.totalShots,shots);
    assert.equal(s.reload,null);
    step(s,{revive:true,fire:true},0.2);
    assert.equal(getPose(s).lifePhase,'rising');
    assert.equal(s.totalShots,shots);
    step(s,{fire:true},0.4);
    assert.equal(getPose(s).lifePhase,'alive');
    assert.equal(s.totalShots,shots);
    step(s,{hurt:true},0.05);
    assert.equal(getPose(s).lifePhase,'hurt');
    step(s,{},0.3);
    assert.equal(getPose(s).lifePhase,'alive');
  });
}
