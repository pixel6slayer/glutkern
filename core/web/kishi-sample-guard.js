/* Only filters sampled values; Godot's device discovery and callbacks are untouched. */
(function(root){
  'use strict';
  class SampleGuard {
    constructor(){this.pads=new Map();this.hidden=false;}
    disconnect(i){
      const p=this.pads.get(i);
      if(!p)return;
      p.present=false;p.eventMissing=true;p.pendingZero=true;
      this.arm(p);
    }
    connect(i){
      const p=this.pads.get(i);
      if(!p)return; // A first connection must pass straight through.
      p.eventMissing=false;
      if(!p.present)this.arm(p);
    }
    visibility(hidden){
      this.hidden=hidden;
      if(hidden)for(const p of this.pads.values())this.arm(p);
    }
    arm(p){
      p.axis=p.shape.axes.map(()=>true);
      p.button=p.shape.buttons.map(()=>true);
    }
    zero(p){
      return {...p.shape,connected:true,axes:p.shape.axes.map(()=>0),buttons:p.shape.buttons.map(()=>0)};
    }
    process(samples){
      const out=samples.slice();
      for(const [i,p] of this.pads){
        const s=samples[i];
        if(!s||s.connected===false){
          if(p.present){p.present=false;p.pendingZero=true;this.arm(p);}
          p.eventMissing=false;
          if(p.pendingZero){out[i]=this.zero(p);p.pendingZero=false;}
        }
      }
      for(let i=0;i<samples.length;i++){
        const s=samples[i];
        if(!s||s.connected===false)continue;
        let p=this.pads.get(i);
        if(!p){
          p={shape:s,present:true,axis:[],button:[],eventMissing:false,pendingZero:false};
          this.pads.set(i,p);
        }
        // A disconnect event can precede the last stale non-null snapshot.
        if(p.eventMissing||this.hidden){out[i]=this.zero(p);continue;}
        p.present=true;p.shape=s;p.pendingZero=false;
        const axes=s.axes.map(v=>Number.isFinite(v)?v:0);
        const sticks=s.standard?Math.min(4,axes.length-axes.length%2):0;
        for(let k=0;k<sticks;k+=2){
          const magnitude=Math.hypot(axes[k],axes[k+1]);
          if(p.axis[k]||p.axis[k+1]){
            if(magnitude<=.23){p.axis[k]=false;p.axis[k+1]=false;}
            axes[k]=0;axes[k+1]=0;
          }else if(magnitude<.16){axes[k]=0;axes[k+1]=0;}
        }
        for(let k=sticks;k<axes.length;k++){
          if(!p.axis[k])continue;
          if(Math.abs(axes[k])<=.23)p.axis[k]=false;
          axes[k]=0;
        }
        const buttons=s.buttons.map((v,k)=>{
          if(!Number.isFinite(v))return 0;
          if(p.button[k]){
            if(v<=.12)p.button[k]=false;
            return 0;
          }
          return v;
        });
        out[i]={...s,axes,buttons};
      }
      return out;
    }
  }
  root.GlutKishiSampleGuard=SampleGuard;
  if(typeof module==='object')module.exports=SampleGuard;
  if(typeof window!=='object'||typeof document!=='object')return;
  const guard=new SampleGuard();
  root.glutKishiFilterSamples=(samples)=>{
    try{return guard.process(samples);}catch{return samples;}
  };
  window.addEventListener('gamepaddisconnected',e=>{if(e.gamepad)guard.disconnect(e.gamepad.index);});
  window.addEventListener('gamepadconnected',e=>{if(e.gamepad)guard.connect(e.gamepad.index);});
  document.addEventListener('visibilitychange',()=>guard.visibility(document.hidden));
})(typeof window==='object'?window:globalThis);
