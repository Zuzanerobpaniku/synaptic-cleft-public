'use strict';
// Port of lifecycle, continuous memory, discrete epochs and activation events.
class SignalEngine {
 constructor(){this.reset()}
 reset(){this.last=-1;this.n=Array.from({length:24},()=>({g:0,s:0,a:-1,r:-1,q:0,origin:-1,epochs:[],events:[]}));this.count=0;this.records=0}
 pack(t,levels,hold,data){if(t<this.last)this.reset();if(t===this.last)return;const dt=this.last<0?0:t-this.last;this.last=t;data.fill(0,3720*4);let cursor=4944;this.count=0;this.records=0;
 for(let i=0;i<24;i++){const n=this.n[i],g=levels[i],group=Math.floor(i/3),old=n.s,was=n.g>0,continuous=[2,6,7].includes(group);let activated=false;
 if(!hold){if(g>n.g){activated=old===0||old===3;n.s=1}else if(g<n.g)n.s=3;if(g>=1&&n.s!==3)n.s=2;if(g<=0)n.s=0;}
 if(activated){n.a=t;n.r=-1}if(n.s===3&&old!==3)n.r=t;if(n.s===0){n.a=-1;n.r=-1}n.g=g;
 const enabled=n.s===1||n.s===2;let local=g>0?Math.max(0,t-n.a):0,amp=enabled?1:0;
 if(continuous){if(g>0&&!was){n.origin=t;n.q=0}else n.q=Math.max(0,Math.min(1,n.q+(n.s===3?-1:1)*dt/.75));if(g<=0){n.q=0;n.origin=-1}local=g>0?Math.max(0,t-n.origin):0;amp=n.q*n.q*(3-2*n.q)}
 data.set([local,n.s,n.s===3?Math.max(0,n.r-n.a):-1,amp],(3720+i)*4);
 n.events=n.events.filter(start=>{const age=t-start;return age>=0&&age<=5.5&&g>0&&(g>=1||age*.23<=g)});if(activated&&g>0&&n.events.length<192)n.events.push(t);const ages=n.events.map(x=>t-x).sort((a,b)=>a-b),address=3768+i*48;data.set([ages.length,address,ages.length?Math.max(0,1-ages[0]/.35):0,0],(3744+i)*4);data.set(ages.map(a=>a*.23),address*4);this.count+=ages.length;
 if(continuous)continue;if(g<=0){n.epochs=[];continue}if(n.s===3){for(const e of n.epochs)if(e.cutoff===null)e.cutoff=t}else if(enabled&&!n.epochs.some(e=>e.cutoff===null))n.epochs.push({start:t,cutoff:null,cycle:-1,cancel:0,limits:Array(12).fill(1)});
 const period={0:5,1:6,3:8,4:7,5:6.5}[group],life=group===4?5.8:period;const offsets=group===1?Array.from({length:5},(_,k)=>k*.32):group===5?Array.from({length:9},(_,k)=>.25+k*.085+Math.sin(k*2.399+.8)*.025):[0];const speeds=offsets.map((_,k)=>group===1?.27:group===5?.65+.18*Math.sin(k*2.399+.8):.23);const survivors=[],start=cursor;
 for(const e of n.epochs){const age=t-e.start,cycle=Math.floor(age/period),cs=e.start+cycle*period,c=t-cs;if(age<0)continue;if(e.cutoff!==null&&(cs+offsets[0]>=e.cutoff||c>=life))continue;survivors.push(e);if(c>=life)continue;if(cycle!==e.cycle){e.cycle=cycle;e.cancel=0;e.limits.fill(1)}let mask=0;if(group===3){for(let k=0;k<12;k++){if(c<3.8*(1-(1-k/11)**2))continue;if(n.s===3)e.limits[k]=Math.min(e.limits[k],g);if(g<=k/12)e.cancel|=1<<k;if(!(e.cancel&(1<<k)))mask|=1<<k}}else{for(let k=0;k<offsets.length;k++){if(c<offsets[k]||(e.cutoff!==null&&cs+offsets[k]>=e.cutoff))continue;if(g<1&&Math.min((c-offsets[k])*speeds[k],1)>g)e.cancel|=1<<k;if(!(e.cancel&(1<<k)))mask|=1<<k}}if(mask&&cursor+4<=data.length/4){data.set([c,mask,age%(2*Math.PI/38),0],cursor*4);data.set(e.limits,(cursor+1)*4);cursor+=4;this.records++}}
 n.epochs=survivors;data.set([start,(cursor-start)/4,0,0],(4920+i)*4);
 }
 }
}
