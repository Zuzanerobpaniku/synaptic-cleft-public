'use strict';
// Port of advance_growth_cursor / evaluate_growth, synaptic_engine.py.
const Growth = (()=>{
 const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
 function advance(cursor,target,dt,grow=1.5,retract=1.5,hold=false){
  cursor=clamp(cursor,0,8);target=clamp(target,0,8);dt=Math.max(0,dt);
  if(hold)return cursor;
  return target>cursor?Math.min(target,cursor+dt/Math.max(.001,grow)):target<cursor?Math.max(target,cursor-dt/Math.max(.001,retract)):cursor;
 }
 class Engine {
  constructor(){this.cursor=0;this.target=0;this.hold=false;this.grow=1.5;this.retract=1.5;this.elapsed=0;this.wall=0;this.expected=0;this.levels=new Float32Array(24);this.complete=true;}
  setTarget(n){if(!Number.isInteger(n)||n<0||n>8)throw Error('Invalid level');if(n===this.target)return;this.target=n;this.elapsed=0;this.wall=0;this.expected=Math.abs(n-this.cursor)*(n>this.cursor?this.grow:this.retract);this.complete=n===this.cursor;}
  tick(raw){if(!Number.isFinite(raw))throw Error('Invalid dt');raw=Math.max(0,raw);const dt=Math.min(.1,raw);if(!this.complete){this.wall+=raw;if(!this.hold){const remaining=Math.abs(this.target-this.cursor)*(this.target>this.cursor?this.grow:this.retract);this.elapsed+=Math.min(dt,remaining);this.cursor=advance(this.cursor,this.target,dt,this.grow,this.retract,false);this.complete=this.cursor===this.target;}}for(let i=0;i<24;i++)this.levels[i]=clamp(this.cursor-Math.floor(i/3),0,1);}
 }
 return {Engine,advance};
})();
if(typeof module!=='undefined')module.exports=Growth;
