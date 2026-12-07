'use strict';
class PairControl {
 constructor(growth){this.growth=growth;this.mode='auto';this.x=[.04,.96];this.z=[null,null];this.present=[true,true];this.missing=null;this.wait=false;this.start=0;}
 zone(x,prev){const d=Math.abs(x-.5),bounds=Array.from({length:7},(_,i)=>.15+i*.05);let raw=8;for(const b of bounds)if(d>b)raw--;if(prev===null)return raw;while(prev<raw&&d<=bounds[7-prev]-.0075)prev++;while(prev>raw&&d>=bounds[8-prev]+.0075)prev--;return prev;}
 tick(t){if(this.mode==='auto'){const q=(1-Math.cos((t-this.start)*2*Math.PI/44))/2;this.x=[.04+.42*q,.96-.42*q];this.present=[true,true];}if(!this.present.every(Boolean)){if(this.missing===null)this.missing=t;if(t-this.missing>=.5){this.wait=true;this.growth.hold=false;this.growth.setTarget(0);}return;}this.missing=null;if(this.wait){if(this.growth.cursor>0){this.growth.hold=false;this.growth.setTarget(0);return;}this.wait=false;this.z=[null,null];}if((this.x[0]<.5)===(this.x[1]<.5)){this.growth.hold=true;return;}this.growth.hold=false;this.z=this.x.map((x,i)=>this.zone(x,this.z[i]));this.growth.setTarget(Math.min(...this.z));}
}
if(typeof module!=='undefined')module.exports=PairControl;
