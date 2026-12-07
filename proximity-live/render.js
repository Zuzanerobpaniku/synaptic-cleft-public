'use strict';
(async()=>{const canvas=document.querySelector('#view'),status=document.querySelector('#status');try{
const gl=canvas.getContext('webgl2',{antialias:true,alpha:false});if(!gl)throw Error('WebGL 2 unavailable');
const get=async(n,k)=>{const r=await fetch(n);if(!r.ok)throw Error(n+' HTTP '+r.status);return r[k]()};
const [m,vb,ib,vs,fs]=await Promise.all([get('data.json','json'),get('vertices.bin','arrayBuffer'),get('indices.bin','arrayBuffer'),get('vertex.glsl','text'),get('pixel.glsl','text')]);
if(vb.byteLength!==m.vertices*m.stride||ib.byteLength!==m.triangles*12)throw Error('Data size mismatch');
function shader(type,src){const s=gl.createShader(type);gl.shaderSource(s,src);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(s));return s}
const program=gl.createProgram();gl.attachShader(program,shader(gl.VERTEX_SHADER,vs));gl.attachShader(program,shader(gl.FRAGMENT_SHADER,fs));gl.linkProgram(program);if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));gl.useProgram(program);gl.disable(gl.BLEND);gl.disable(gl.CULL_FACE);gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);gl.depthMask(true);
const vao=gl.createVertexArray();gl.bindVertexArray(vao);const v=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,v);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(vb),gl.STATIC_DRAW);let offset=0;Object.entries(m.attributes).forEach(([name,size],i)=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,size,gl.FLOAT,false,m.stride,offset);offset+=size*4});const idx=gl.createBuffer();gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,idx);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint32Array(ib),gl.STATIC_DRAW);
const tex=gl.createTexture();gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,tex);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.NEAREST);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.NEAREST);gl.texStorage2D(gl.TEXTURE_2D,1,gl.RGBA32F,256,64);gl.uniform1i(gl.getUniformLocation(program,'uSynapticData'),0);
const growth=new Growth.Engine(); const signals=new SignalEngine();
const data=new Float32Array(256*64*4), shared=new Float32Array(48*4), motion=new Float32Array(48), moving=new Float32Array(48);const smooth=(a,b,x)=>{const u=Math.max(0,Math.min(1,(x-a)/(b-a)));return u*u*(3-2*u)};
function pack(t){t=Math.fround(t);for(let i=0;i<24;i++){const p=Math.fround(i*Math.fround(2.39996323));motion[2*i]=Math.sin(t*.35+p)*.035;motion[2*i+1]=Math.cos(t*.27+p*1.37)*.025;moving[2*i]=m.centers[i][0]+motion[2*i];moving[2*i+1]=m.centers[i][1]+motion[2*i+1]}
for(let i=0;i<24;i++){let rx=0,ry=0;for(let j=0;j<24;j++){if(i===j)continue;const dx=moving[2*i]-moving[2*j],dy=moving[2*i+1]-moving[2*j+1],d=Math.hypot(dx,dy);if(d<.32&&d>.0001){const w=(1-smooth(.10,.32,d))/Math.max(d,.0001);rx+=dx*w;ry+=dy*w}}const f=Math.hypot(rx,ry),s=f>.0001?Math.min(f*.035,.08)/Math.max(f,.0001):1;rx*=s;ry*=s;const hx=moving[2*i]+rx-m.centers[i][0],hy=moving[2*i+1]+ry-m.centers[i][1],hd=Math.hypot(hx,hy),hs=-Math.max(hd-.12,0)*.35/Math.max(hd,1e-12);shared.set([motion[2*i],motion[2*i+1],rx,ry,hx*hs,hy*hs,t,growth.levels[i]],i*8)}data.set(shared,3672*4);signals.pack(t,growth.levels,growth.hold,data);gl.texSubImage2D(gl.TEXTURE_2D,0,0,0,256,64,gl.RGBA,gl.FLOAT,data)}
const pair=new PairControl(growth);const sliders=[...document.querySelectorAll('input[type=range]')];const presence=[...document.querySelectorAll('input[type=checkbox]')];const auto=document.querySelector('#auto'),manual=document.querySelector('#manual');function setMode(m){pair.mode=m;pair.start=t;pair.z=[null,null];sliders.forEach(e=>e.disabled=m==='auto');presence.forEach(e=>e.disabled=m==='auto');auto.setAttribute('aria-pressed',m==='auto');manual.setAttribute('aria-pressed',m==='manual');}auto.onclick=()=>setMode('auto');manual.onclick=()=>setMode('manual');sliders.forEach((e,i)=>e.oninput=()=>{pair.x[i]=Math.max(0,Math.min(0.499, i===0?Number(e.value):1-Number(e.value)));if(i===1)pair.x[i]=1-pair.x[i];pair.x[1-i]=1-pair.x[i];sliders[1-i].value=pair.x[1-i];e.value=pair.x[i];});presence.forEach((e,i)=>e.onchange=()=>pair.present[i]=e.checked);let visible=true;window.addEventListener('message',e=>{if(e.origin===location.origin&&e.source===parent&&e.data?.type==='synaptic-visibility')visible=!!e.data.active;});
let mode='fit',paused=false,t=0,last=null,frames=0,report=0;const center=gl.getUniformLocation(program,'center'),half=gl.getUniformLocation(program,'halfsize');function draw(now){if(!visible||document.hidden){last=null;requestAnimationFrame(draw);return;}if(last!==null&&!paused){const dt=(now-last)/1000;t+=Math.min(dt,.1);pair.tick(t);growth.tick(dt);}last=now;const dpr=Math.min(devicePixelRatio||1,2),w=Math.max(1,Math.round(canvas.clientWidth*dpr)),hpx=Math.max(1,Math.round(canvas.clientHeight*dpr));if(canvas.width!==w||canvas.height!==hpx){canvas.width=w;canvas.height=hpx}const aspect=w/hpx,lo=m.bounds.min,hi=m.bounds.max;let x=(lo[0]+hi[0])/2,y=(lo[1]+hi[1])/2,h=Math.max((hi[1]-lo[1])/2,(hi[0]-lo[0])/2/aspect)*1.04;if(mode==='reference'){x=0;y=0;h=3.42956*Math.tan(Math.PI/8)}sliders.forEach((e,i)=>{if(pair.mode==='auto')e.value=pair.x[i];});pack(t);gl.viewport(0,0,w,hpx);gl.clearColor(0,0,0,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.uniform2f(center,x,y);gl.uniform2f(half,h*aspect,h);gl.drawElements(gl.TRIANGLES,m.triangles*3,gl.UNSIGNED_INT,0);frames++;if(now-report>1000){const e=gl.getError();status.textContent=`WebGL 2: ${e?'ERROR '+e:'OK'} | FPS: ${(frames*1000/(now-report)).toFixed(1)}\nTime: ${t.toFixed(2)} | 24 neurons | ${m.vertices} vertices | 14 inputs stored (P + 13)\nCursor: ${growth.cursor.toFixed(4)} | Target: L${growth.target} | ${growth.hold?"HOLD":growth.complete?"COMPLETE":growth.target>growth.cursor?"GROW":"RETRACT"}\nActive simulation: ${growth.elapsed.toFixed(3)} s / expected ${growth.expected.toFixed(3)} s | visible frame time incl. HOLD: ${growth.wall.toFixed(3)} s\nGroups: ${Array.from({length:8},(_,i)=>(growth.levels[i*3]*100).toFixed(0)+"%").join(" | ")}\nGrowth-ready contacts: ${m.contacts.filter(([a,b,x,y])=>growth.levels[a]>0&&growth.levels[b]>0&&growth.levels[a]>=x&&growth.levels[b]>=y).length}/416 (before distance dithering)\nActivation events: ${signals.count} | Discrete records: ${signals.records} | Lokálna aktivita`;report=now;frames=0}requestAnimationFrame(draw)}document.querySelector('#fit').onclick=()=>mode='fit';document.querySelector('#original').onclick=()=>mode='reference';document.querySelector('#pause').onclick=e=>{paused=!paused;e.target.textContent=paused?'Pokračovať':'Pozastaviť'};document.querySelector('#reset').onclick=()=>{t=0;last=null;signals.reset()};canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();status.textContent='WebGL context lost'});const axis=document.querySelector('#pair-axis');
const distance=document.querySelector('#pair-distance');
const pointA=document.querySelector('#point-a');
const pointB=document.querySelector('#point-b');

function movePair(e){
    const r=axis.getBoundingClientRect();
    const x=Math.max(0,Math.min(1,
        (e.clientX-r.left)/r.width));
    const a=Math.min(0.499,x,1-x);
    pair.x[0]=a;
    pair.x[1]=1-a;
    distance.value=a;
}

axis.addEventListener('pointerdown',e=>{
    setMode('manual');
    axis.setPointerCapture(e.pointerId);
    movePair(e);
});

axis.addEventListener('pointermove',e=>{
    if(axis.hasPointerCapture(e.pointerId))
        movePair(e);
});

distance.addEventListener('input',()=>{
    setMode('manual');
    pair.x[0]=Number(distance.value);
    pair.x[1]=1-pair.x[0];
});

function updatePairUI(){
    pointA.style.left=(pair.x[0]*100)+'%';
    pointB.style.left=(pair.x[1]*100)+'%';
    requestAnimationFrame(updatePairUI);
}
updatePairUI();
setMode('auto');requestAnimationFrame(draw);
}catch(e){status.textContent='CHYBA: '+e.message;console.error(e)}})();
