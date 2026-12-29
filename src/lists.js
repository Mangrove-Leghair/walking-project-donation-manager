
/* ---------- lists: one search, filter, sort and "show more" bar, shared by every list ----------
   A table (or a block of .item rows) opts in with data-list="name". Each filter is [where, label, kind].
   "where" is a column number, or the name of a data- attribute on the row. Kinds: undefined = pick a value,
   'amt' = rupee ranges. A filter shows only when it would split the list. */
const FILTERS={
reg:{h:'Search name, PAN, email or receipt',f:[[3,'Platform'],['often','How often'],['how','Paid by'],['proj','Project'],[5,'Amount','amt']],note:1,unit:'donation'},
don:{h:'Search name, PAN, email or tag',f:[['src','Platform'],[5,'Tag'],['idok','PAN or ID'],[4,'Total given','amt']],unit:'donor'},
fix:{h:'Search name or email',f:[[1,'Problem'],['src','Platform'],['reach','Email address'],[3,'Amount','amt']],unit:'donor'},
set:{h:'Search name',f:[['sent','Emailed'],[3,'Amount','amt']],unit:'donor'},
out:{h:'Search name or reference',f:[[2,'Platform'],[4,'Reason'],[5,'Amount','amt']],unit:'payment'},
form:{h:'Search name or ID number',f:[[1,'ID type'],[3,'Donation type'],[5,'Amount','amt']],unit:'donor row'},
rec:{h:'Search name or receipt number',f:[[2,'Source'],['no','Receipt number'],[3,'Amount','amt']],unit:'donation'},
pay:{h:'Search settlement or UTR',f:[['bank','Bank'],[3,'Amount','amt']],unit:'payout'},
bank:{h:'Search description',f:[[3,'What it is'],[2,'Amount','amt']],unit:'credit'},
mon:{h:'Search name or email',f:[[1,'Status'],[2,'Monthly amount','amt']],unit:'donor'},
prof:{h:'Search receipt or payment ID',f:[[1,'Source'],['st','Status'],[4,'Amount','amt']],unit:'donation'},
task:{h:'Search tasks',f:[['due','Due'],['who','Who'],['donor','Donor']],unit:'task'},
hist:{h:'Search history',f:[[1,'What'],['by','Who']],unit:'change'},
people:{h:'Search email',f:[[1,'Role'],['st','Status']],unit:'person'}};
const AMT=[['u','Under ₹1,000',v=>v<1e3],['m','₹1,000 to ₹4,999',v=>v>=1e3&&v<5e3],['o','₹5,000 and over',v=>v>=5e3]];
const cellNum=c=>+(c?.textContent.replace(/[^\d.-]/g,'')||0),cellDay=c=>c?.textContent.match(/(\d\d)\/(\d\d)\/(\d{4})/)?.slice(1).reverse().join('')||'';
const cellVals=c=>{if(!c)return[];const s=c.querySelector('select');if(s)return[s.selectedOptions[0].text];const m=c.querySelectorAll('.tag,:scope>div:not(.row):not(.sm)');return(m.length?[...m]:[c]).map(x=>(x.firstChild?.textContent||'').trim()).filter(Boolean)};
const rowVals=(r,w)=>typeof w==='number'?cellVals(r.cells[w]):(r.dataset[w]||'').split('|').filter(Boolean);
const PAGE=()=>innerWidth<=760?20:50;
function lists(root=$('body')){for(const T of root.querySelectorAll('[data-list]:not([data-on])')){T.dataset.on='1';const key=T.dataset.list,C=FILTERS[key],tab=T.tagName==='TABLE',rows=tab?[...T.tBodies[0].rows].filter(r=>r.cells.length>1):[...T.children];if(rows.length<4)continue;
const st=(ui.l??={})[key]??={q:'',v:{},s:'',n:0,open:false},text=rows.map(r=>(r.textContent+' '+(r.dataset.x||'')).toLowerCase());
const F=C.f.map(([w,l,k],i)=>{if(k==='amt'){const v=rows.map(r=>cellNum(r.cells[w])),o=AMT.filter(a=>v.some(a[2])).map(a=>[a[0],a[1]]);return{i,l,o,ok:(r,x)=>AMT.find(a=>a[0]===x)[2](cellNum(r.cells[w]))}}
const n={};for(const r of rows)for(const v of new Set(rowVals(r,w)))n[v]=(n[v]||0)+1;const o=Object.keys(n).sort((a,b)=>n[b]-n[a]).slice(0,40).map(v=>[v,`${v.length>42?v.slice(0,40)+'…':v} (${n[v]})`]);return{i,l,o,part:o.length===1&&n[o[0][0]]<rows.length,ok:(r,x)=>rowVals(r,w).includes(x)}}).filter(f=>f.o.length>1||f.part);
for(const k in st.v)if(!F.some(f=>f.i==k&&f.o.some(o=>o[0]===st.v[k])))delete st.v[k];
const SO=[];if(tab)[...T.tHead.rows[0].cells].forEach((h,c)=>{const l=h.textContent;if(!l)return;if(rows.some(r=>cellDay(r.cells[c])))SO.push([c+'d',`${l}: newest first`],[c+'a',`${l}: oldest first`]);else if(rows.some(r=>/₹/.test(r.cells[c]?.textContent)&&h.className==='n'))SO.push([c+'h',`${l}: highest first`],[c+'l',`${l}: lowest first`]);else if(l==='Donor'||l==='Email')SO.push([c+'n',`${l}: A to Z`])});
const bar=document.createElement('div');bar.className='lb';bar.innerHTML=`<div class="lt"><input type="search" class="ls" data-k="${key}" aria-label="${esc(C.h)}" placeholder="${esc(C.h)}" value="${esc(st.q)}"><button type="button" class="lf" aria-expanded="${st.open}">Filters</button></div><div class="lo">${F.map(f=>`<select data-i="${f.i}" aria-label="${esc(f.l)}"><option value="">${esc(f.l)}: all</option>${f.o.map(([v,l])=>`<option value="${esc(v)}" ${st.v[f.i]===v?'selected':''}>${esc(l)}</option>`).join('')}</select>`).join('')}${SO.length?`<select class="so" aria-label="Sort"><option value="">Sort</option>${SO.map(([v,l])=>`<option value="${v}" ${st.s===v?'selected':''}>${esc(l)}</option>`).join('')}</select>`:''}</div><p class="lc sm mut" role="status"></p>`;
const more=document.createElement('div');more.className='row lm';T.before(bar);T.after(more);if(!F.length&&!SO.length)bar.querySelector('.lf').remove();
const box=tab?T.tBodies[0]:T,un=n=>`${n.toLocaleString('en-IN')} ${C.unit==='person'?(n===1?'person':'people'):C.unit+(n===1?'':'s')}`,ac=tab?[...T.tHead.rows[0].cells].findIndex((h,c)=>h.className==='n'&&rows.some(r=>/₹/.test(r.cells[c]?.textContent))):-1;
const run=()=>{const q=st.q.trim().toLowerCase();let R=rows.filter((r,i)=>(!q||text[i].includes(q))&&F.every(f=>!st.v[f.i]||f.ok(r,st.v[f.i])));const on=!!q||Object.values(st.v).some(Boolean);
if(st.s){const c=parseInt(st.s),k=st.s.at(-1),g=k==='d'||k==='a'?r=>cellDay(r.cells[c]):k==='n'?r=>r.cells[c].textContent.trim().toLowerCase():r=>cellNum(r.cells[c]),up=k==='a'||k==='l'||k==='n';R=R.map((r,i)=>[g(r),i,r]).sort((x,y)=>x[0]===y[0]?x[1]-y[1]:x[0]===''?1:y[0]===''?-1:(x[0]<y[0])===up?-1:1).map(x=>x[2])}
const lim=PAGE()+st.n,show=R.slice(0,lim);box.replaceChildren(...show);
if(!R.length){const e=document.createElement(tab?'tr':'p');e.innerHTML=tab?`<td colspan="${T.tHead.rows[0].cells.length}" data-l="">Nothing matches these filters.</td>`:'Nothing matches these filters.';box.append(e)}
bar.querySelector('.lc').innerHTML=`${on?`<b>${un(R.length)}</b> of ${rows.length}`:un(R.length)}${ac>=0?`, ${inr(Math.round(R.reduce((t,r)=>t+cellNum(r.cells[ac]),0)*100))}`:''}${on?` <button type="button" class="lnk sm lx">Clear filters</button>${C.note?' Downloads still include everything in this period.':''}`:''}`;
const nf=Object.values(st.v).filter(Boolean).length,fb=bar.querySelector('.lf');if(fb){fb.textContent=nf?`Filters (${nf})`:'Filters';fb.setAttribute('aria-expanded',st.open)}bar.classList.toggle('open',st.open);for(const s of bar.querySelectorAll('select'))s.classList.toggle('on',!!s.value);
more.innerHTML=R.length>lim?`<button type="button" class="mo">Show ${Math.min(PAGE(),R.length-lim)} more</button><button type="button" class="lnk al">Show all ${R.length}</button>`:''};
bar.querySelector('.ls').oninput=e=>{st.q=e.target.value;st.n=0;run()};
bar.onchange=e=>{const s=e.target;if(s.tagName!=='SELECT')return;if(s.classList.contains('so'))st.s=s.value;else st.v[s.dataset.i]=s.value;st.n=0;run()};
bar.onclick=e=>{const b=e.target.closest('button');if(!b)return;if(b.classList.contains('lf')){st.open=!st.open;run()}if(b.classList.contains('lx')){st.q='';st.v={};st.n=0;bar.querySelector('.ls').value='';for(const s of bar.querySelectorAll('.lo select:not(.so)'))s.value='';run();bar.querySelector('.ls').focus()}};
more.onclick=e=>{const b=e.target.closest('button');if(b){st.n=b.classList.contains('al')?1e6:st.n+PAGE();run()}};
run()}}
