// Actual sound controller, synthetic timing/platform. No recording or real key data.
const fs=require('fs'),assert=require('node:assert/strict'),path=require('path');
const ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
let mode=2,muted=false,volume=7,plays=0,released=0,callbacks={},settings=new Map(),loaded;
const app=new Map();global.AppStorage={setOrCreate:(k,v)=>app.set(k,v)};
const pool={on:(n,f)=>callbacks[n]=f,load:async()=>{callbacks.loadComplete(1);return 1},play:async(id,p)=>{assert.equal(id,1);assert.equal(p.loop,0);assert.equal(p.leftVolume,.22);plays++;return plays},release:async()=>{released++}};
const kits={
 '@kit.MediaKit':{media:{createSoundPool:async(n)=>{assert.equal(n,2);return pool}}},
 '@kit.AudioKit':{audio:{getAudioManager:()=>({getVolumeManager:()=>({getVolumeGroupManagerSync:()=>({getRingerModeSync:()=>mode,isMuteSync:()=>muted,getVolumeSync:()=>volume})})}),DEFAULT_VOLUME_GROUP_ID:0,StreamUsage:{STREAM_USAGE_MUSIC:1},AudioRingMode:{RINGER_MODE_NORMAL:2},AudioVolumeType:{MEDIA:3}}},
 '@kit.ArkData':{preferences:{getPreferencesSync:()=>({getSync:(k,f)=>settings.has(k)?settings.get(k):f,putSync:(k,v)=>settings.set(k,v),flush:async()=>{}})}},
 '@kit.PerformanceAnalysisKit':{hilog:{info:()=>{}}}
};
const m={exports:{}};new Function('require','module','exports',ts.transpileModule(fs.readFileSync('app/entry/src/main/ets/ime/KeySound.ets','utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText)(n=>kits[n],m,m.exports);const {KeySound}=m.exports;
const ctx={resourceManager:{getRawFdSync:()=>({fd:1,offset:0,length:4539}),closeRawFdSync:()=>{}}};
const tick=()=>new Promise(r=>setTimeout(r,40));
(async()=>{const tests=[];
 KeySound.click();assert.equal(plays,0);tests.push('no unloaded playback');
 await KeySound.initialize(ctx);KeySound.click();KeySound.click();await tick();assert.equal(plays,1);tests.push('quiet one-shot and duplicate suppression');
 mode=0;KeySound.click();mode=1;KeySound.click();mode=2;muted=true;KeySound.click();muted=false;volume=0;KeySound.click();assert.equal(plays,1);tests.push('silent, vibrate, system mute and zero volume suppress audio');volume=7;
 KeySound.toggle();KeySound.click();assert.equal(plays,1);assert.equal(settings.get('muted'),true);tests.push('mute persisted and effective');
 KeySound.dispose();await KeySound.initialize(ctx);KeySound.click();assert.equal(plays,1);assert.equal(app.get('keySoundMuted'),true);tests.push('mute survives service recreation');
 KeySound.toggle();KeySound.click();await tick();assert.equal(plays,2);tests.push('unmute resumes local playback');
 KeySound.dispose();KeySound.click();await tick();assert.equal(plays,2);assert.equal(released,2);tests.push('release disables playback');
 await KeySound.initialize(ctx,false);KeySound.click();assert.equal(plays,2);assert.equal(app.get('keySoundAvailable'),false);tests.push('restricted mode never initializes audio');
 const report={scope:'Mac source tests with mock audio/preferences; NOT audible device proof',passed:tests.length,tests};fs.writeFileSync('evidence/sound-results.json',JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report));
})().catch(e=>{console.error(e);process.exitCode=1});
