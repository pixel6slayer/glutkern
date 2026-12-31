/* Only diagnostic counters, sandboxed to browser storage. No WAD/inputs/save contents. */
(function(root){
  'use strict';
  function create(storage,now=()=>Date.now()){
    const key='glutkern-home-last-session-v1', olderKey='glutkern-home-previous-v1';
    function get(k){
      try{return JSON.parse(storage?.getItem(k)||'null');}catch{return null;}
    }
    function put(k,v){try{storage?.setItem(k,JSON.stringify(v));}catch{}}
    const previous=get(key);
    const older=get(olderKey);
    let run=null;
    const clamp=(n,m)=>Math.max(0,Math.min(m,Math.floor(Number(n)||0)));
    function write(status){
      if(!run)return;
      run.elapsed=Math.max(0,now()-run.start);
      run.status=status;
      put(key,run);
    }
    function event(kind,fields={}){
      if(!run)return;
      run.events.push({s:Math.round((now()-run.start)/1000),kind,...fields});
      if(run.events.length>225)run.events.splice(0,run.events.length-225);
    }
    return {
      previous,
      start(profile,mode){
        if(previous)put(olderKey,previous);
        run={schema:2,build:'4.5',profile,mode,start:now(),elapsed:0,status:'running',events:[]};
        event('start');write('running');
      },
      mark(status){if(run?.status!==status)event(status);write(status);},
      pulse(){if(run?.status==='running')write('running');},
      sample(map,mode,depth,wave,live,fps,nodes,paused){
        event('sample',{map:clamp(map,99),mode:['glutkern','kampagne','endlos'][clamp(mode,2)],depth:clamp(depth,2000),
          wave:clamp(wave,100),live:clamp(live,300),fps:clamp(fps,144),nodes:clamp(nodes,200000),paused:!!paused});
        if(run)write(run.status);
      },
      arena(phase,from,to,depth){
        event(phase==='ready'?'arena-ready':'arena-leave',{from:clamp(from,99),to:clamp(to,99),depth:clamp(depth,2000)});
        if(run)write(run.status);
      },
      export(){return JSON.stringify({current:run,previous:previous||older},null,2);},
      notice(){
        if(!previous||!['running','context-lost','engine-exit'].includes(previous.status))return '';
        let mm=Math.floor(previous.elapsed/60000),ss=Math.floor(previous.elapsed/1000)%60;
        const t=Number.isFinite(mm)&&Number.isFinite(ss)?String(mm)+':'+String(ss).padStart(2,'0'):'';
        if(root.GlutLanguage){
          const tr=root.GlutLanguage.t;
          const state=previous.status==='context-lost'?'web.graphicsError':previous.status==='engine-exit'?'web.ended':'web.aborted';
          return tr(state)+(t?' '+tr('web.elapsed').replace('%s',t):'');
        }
        const note=previous.status==='context-lost'?'Grafikverbindung verloren.':
          previous.status==='engine-exit'?'Spiel wurde beendet.':'Letzte Sitzung wurde nicht regulär beendet.';
        return t?note+' Zuletzt aktiv bei '+t+'.':note;
      }
    };
  }
  root.GlutIPhoneStability={create};
  if(typeof module==='object')module.exports={create};
})(typeof window==='object'?window:globalThis);
