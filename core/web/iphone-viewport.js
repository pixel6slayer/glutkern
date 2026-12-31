/* Backing buffer fits the actual viewport; content uses a separate safe rectangle. */
(function(root){
  'use strict';
  function measure(width,height,dpr,insets=[0,0,0,0],profile="sharp"){
    const pixels=(n)=>Number.isFinite(n)&&n>0?n:0;
    width=Math.max(2,pixels(width));height=Math.max(2,pixels(height));
    const limit={sharp:[1.55,1440,1000000],balanced:[1.25,1200,700000],fast:[1.0,960,450000]}[profile]||[1.55,1440,1000000];
    const s=Math.min(pixels(dpr)||1,limit[0],limit[1]/width,Math.sqrt(limit[2]/(width*height)));
    let w=Math.max(2,Math.round(width*s)),h=Math.max(2,Math.round(height*s));
    // 16 Pro Max landscape: 2868:1320 = 239:110. At its nominal viewport,
    // a 1434×660 backbuffer is exactly half resolution, with no aspect change.
    if(width>height&&Math.abs(width/height-239/110)<.001){
      const k=Math.round(Math.min(w/239,h/110));
      if(k>=4 && Math.abs(239*k-w)<=6 && Math.abs(110*k-h)<=4){w=239*k;h=110*k;}
    }
    const cut=(v,limit)=>Math.min(.24,pixels(v)/limit);
    const [l,t,r,b]=insets;
    return {w,h,left:cut(l,width),top:cut(t,height),right:cut(r,width),bottom:cut(b,height)};
  }
  root.GlutIPhoneViewport={measure};
  if(typeof module==='object')module.exports={measure};
})(typeof window==='object'?window:globalThis);
