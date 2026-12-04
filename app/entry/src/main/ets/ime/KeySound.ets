import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

// No key identities, text, timestamps or typing counters are retained/logged.
export class KeySound {
  private static rawContext: common.Context | undefined = undefined;
  private static releasing: Promise<void> = Promise.resolve();
  private static pool: media.SoundPool | undefined = undefined;
  private static store: preferences.Preferences | undefined = undefined;
  private static volume: audio.AudioVolumeGroupManager | undefined = undefined;
  private static sound: number = -1;
  private static epoch: number = 0;
  private static muted: boolean = false;
  private static pending: boolean = false;
  private static last: number = 0;
  static async initialize(context: common.Context, allowed: boolean = true): Promise<void> {
    const epoch=++KeySound.epoch;
    await KeySound.releasing;
    if(epoch!==KeySound.epoch) { return; }
    try {
      KeySound.store=preferences.getPreferencesSync(context,{name:'keyboard-feedback'});
      KeySound.muted=KeySound.store.getSync('muted',false)===true;
      AppStorage.setOrCreate('keySoundMuted',KeySound.muted);
      AppStorage.setOrCreate('keySoundAvailable',false);
      if(!allowed) { return; }
      KeySound.volume=audio.getAudioManager().getVolumeManager().getVolumeGroupManagerSync(audio.DEFAULT_VOLUME_GROUP_ID);
      const pool=await media.createSoundPool(2,{usage:audio.StreamUsage.STREAM_USAGE_MUSIC,rendererFlags:0});
      if(epoch!==KeySound.epoch) { await pool.release();return; }
      KeySound.pool=pool;
      pool.on('error',()=>{ if(epoch===KeySound.epoch) { KeySound.dispose(); } });
      const fd=context.resourceManager.getRawFdSync('key-click.mp3');
      KeySound.rawContext=context;
      // Keep the raw descriptor alive until decoding signals completion.
      pool.on('loadComplete',(id:number)=>{
        if(epoch===KeySound.epoch) { KeySound.closeRaw();KeySound.sound=id;AppStorage.setOrCreate('keySoundAvailable',true);hilog.info(0x0000,'BarleyAudio','Local click preloaded'); }
      });
      await pool.load(fd.fd,fd.offset,fd.length);
    } catch { if(epoch===KeySound.epoch) { KeySound.dispose(); } }
  }
  private static closeRaw(): void {
    const context=KeySound.rawContext;KeySound.rawContext=undefined;
    try { context?.resourceManager.closeRawFdSync('key-click.mp3'); } catch {}
  }
  static toggle(): void {
    KeySound.muted=!KeySound.muted;AppStorage.setOrCreate('keySoundMuted',KeySound.muted);
    hilog.info(0x0000,'BarleyAudio','Mute preference changed: %{public}s',KeySound.muted ? 'muted' : 'unmuted');
    try { KeySound.store?.putSync('muted',KeySound.muted);KeySound.store?.flush().catch(()=>{}); } catch {}
  }
  static click(): void {
    if(KeySound.muted || KeySound.sound<0 || !KeySound.pool || !KeySound.volume || KeySound.pending) { return; }
    // Read current policy; never raise volume, unmute, or take recording permissions.
    try {
      if(KeySound.volume.getRingerModeSync()!==audio.AudioRingMode.RINGER_MODE_NORMAL ||
        KeySound.volume.isMuteSync(audio.AudioVolumeType.MEDIA) || KeySound.volume.getVolumeSync(audio.AudioVolumeType.MEDIA)<=0) { return; }
    } catch { return; }
    const now=Date.now();if(now-KeySound.last<35) { return; }KeySound.last=now;KeySound.pending=true;
    KeySound.pool.play(KeySound.sound,{loop:0,leftVolume:0.22,rightVolume:0.22,priority:0})
      .catch(()=>{}).finally(()=>{KeySound.pending=false;});
  }
  static dispose(): void {
    ++KeySound.epoch;KeySound.sound=-1;KeySound.pending=false;AppStorage.setOrCreate('keySoundAvailable',false);
    const pool=KeySound.pool;KeySound.pool=undefined;KeySound.volume=undefined;
    const context=KeySound.rawContext;KeySound.rawContext=undefined;
    KeySound.releasing=KeySound.releasing.then(async()=>{
      if(pool) { await pool.release().catch(()=>{}); }
      try { context?.resourceManager.closeRawFdSync('key-click.mp3'); } catch {}
    });
  }
}
