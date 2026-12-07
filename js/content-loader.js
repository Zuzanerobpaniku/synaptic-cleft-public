(function(){
const names=['introduction','proximity','resonance','architecture','bibliography'];
const titles=['Úvod','Synaptická proximita','Synaptická rezonancia','Synaptická architektúra'];
const esc=s=>s.replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function inline(s){return esc(s).replace(/\*\*\*(.+?)\*\*\*/g,'<strong><em>$1</em></strong>').replace(/\*\*(.+?)\*\*/g,'<strong>$1</strong>').replace(/\*([^*]+)\*/g,'<em>$1</em>').replace(/\b10\.\d{4,9}\/[-\w.();/]+/g,raw=>{const d=raw.replace(/[.;,)]+$/,'');return '<a href="https://doi.org/'+d+'" target="_blank" rel="noopener noreferrer">'+d+'</a>'+raw.slice(d.length);});}
async function load(el,path){try{const r=await fetch(path,{cache:'no-cache'});if(!r.ok)throw Error(r.status);el.innerHTML=(await r.text()).trim().split(/\r?\n\s*\r?\n/).map(b=>{const m=b.match(/^#{1,6}\s+(.+)/);return m?'<h2>'+inline(m[1])+'</h2>':'<p>'+inline(b.replace(/\r?\n/g,' '))+'</p>';}).join('');}catch(e){el.textContent='Text sa nepodarilo načítať.';console.error(path,e);}}
const nav=document.getElementById('navigation');
if(!nav||document.getElementById('documentation'))return;
nav.insertAdjacentHTML('beforeend','<a href="#documentation">Dokumentácia</a>');
const page=document.createElement('section');page.id='documentation';page.className='page';page.innerHTML='<div class="content-wrapper sources-page"><span class="eyebrow">KOMPLETNÉ TEXTY</span><h1>Dokumentácia diela</h1><p><a class="text-link" href="documentation/synapticka-strbina.pdf" target="_blank" rel="noopener">Otvoriť pôvodné PDF ↗</a></p>'+titles.map((t,i)=>'<details class="doc-chapter" id="doc-'+names[i]+'"><summary>'+t+'</summary><article class="article"></article></details>').join('')+'<a class="next-work" href="#sources">Vedecké zdroje a biologické dáta ↗</a></div>';document.getElementById('app').append(page);
// Extend existing navigation without replacing its behavior.
if(typeof pages!=='undefined'&&!pages.includes('documentation'))pages.push('documentation');
const author=document.querySelector('.hero .author');if(author)author.insertAdjacentHTML('afterend','<div class="exhibition"><span class="eyebrow">FYZICKÁ VÝSTAVA</span><strong>12.12.2026</strong><span>KC PONQ</span><span>Hrnčiarska 21, 040 01 Košice</span></div>');
const intro=document.getElementById('introduction-text');
const questions=['','Môžeme sa nachádzať v bezprostrednej blízkosti druhého človeka, a napriek tomu s ním nebyť v spojení?','Musíme byť navzájom synchronizovaní, aby sme si porozumeli, alebo môže porozumenie vznikať aj prostredníctvom rozdielnosti našich rytmov?','Ak poznáme štruktúru systému, znamená to, že rozumieme aj jeho fungovaniu?'];
names.forEach((n,i)=>{const el=document.getElementById(n+'-text');if(el)load(el,'content/'+n+'.md');if(i<4){const d=document.getElementById('doc-'+n);load(d.querySelector('article'),'documentation/'+n+'.md');if(el){const link=document.createElement('a');link.className='doc-link';link.href='#documentation';link.textContent='Kompletná dokumentácia diela ↗';link.addEventListener('click',()=>{d.open=true;});el.after(link);const q=el.parentElement.querySelector('blockquote');if(q&&questions[i])q.textContent=questions[i];}}});
if(intro){const p=document.createElement('p');p.className='web-note';p.textContent='Táto webová stránka predstavuje digitálne rozšírenie výstavy. Prostredníctvom interaktívnych generatívnych vizualizácií približuje základné princípy jednotlivých inštalácií, nenahrádza však ich pôvodnú priestorovú a audiovizuálnu podobu.';intro.after(p);}
window.addEventListener('installationchange',e=>{if(e.detail.page==='documentation')document.title='Dokumentácia diela | Zuzana Vyšňová';});
if(location.hash==='#documentation'&&typeof showPage==='function')showPage();
})();