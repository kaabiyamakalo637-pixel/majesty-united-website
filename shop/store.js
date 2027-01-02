'use strict';
const $=s=>document.querySelector(s), $$=s=>[...document.querySelectorAll(s)];
const C=window.MAJESTY_SHOP_CONFIG;
const htmlEscape=v=>String(v??'').replace(/[<>&"']/g,t=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;',"'":'&#39;'}[t]));
const money=n=>'D'+Number(n).toLocaleString('en-GB');
const wa=txt=>'https://wa.me/'+C.WHATSAPP+'?text='+encodeURIComponent(txt);
const media=f=>'media/'+f+'?v=msp1';
const paths={
 arrow:'M4 12h16m-6-6 6 6-6 6',back:'M20 12H4m6-6-6 6 6 6',
 bag:'M4 7h16l1 14H3L4 7Zm4 1V6a4 4 0 0 1 8 0v2',
 close:'m6 6 12 12M18 6 6 18',menu:'M3 5h18M3 12h18M3 19h18',
 search:'M17 10.5a6.9 6.9 0 1 1-13.8 0 6.9 6.9 0 0 1 13.8 0Zm-2 5 6 6',
 book:'M12 6Q8 3 2 4v15q6-1 10 2 4-3 10-2V4q-6-1-10 2v15',
 heart:'M12 21 3.5 12.4C-2 5.4 7-1.2 12 6c5-7.2 14-.6 8.5 6.4Z',
 external:'M6 18 18 6M7 6h11v11',key:'M14 14a6 6 0 1 0-4-4l-8 8v4h4l1-3h3l4-5Zm3-7h.1',
 star:'m12 2 3 6.5 7 .9-5.2 5 1.2 7-6-3.4-6 3.4 1.2-7-5.2-5 7-.9Z',
 share:'M12 15V2m-5 5 5-5 5 5M5 12v9h14v-9',tick:'m4 13 5 5L21 6',
 copy:'M8 8h13v13H8zM3 16V3h13',plus:'M12 4v16M4 12h16',minus:'M4 12h16'
};
function icon(k){return '<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="'+paths[k]+'"/></svg>'}
$$('[data-icon]').forEach(node=>node.insertAdjacentHTML('afterbegin',icon(node.dataset.icon)));
const teams=["URRFA Match Officials", "Angal Futa FC", "Bakadaji FC", "Basse FC", "Batapa 11 FC", "Bena Basse FC", "Briffu FC", "EJ Stars", "Foday Kunda FC", "Get Stars FC", "Gambisara United FC", "Garawol United FC", "Jakaba FC", "Kantora United FC", "Kerewan FC", "Kulari Half Die FC", "Kulari United FC", "Kuteh Jumbulu FC", "Maka Masireh FC", "Manju FC", "River Fish FC", "Saamanafa FC", "Suduwol FC", "T-Junction FC", "Tabaitou Golden Stars FC", "Tabanding FC"];
const treasurerClubs=[{"id": "C01", "name": "Angal Futa FC"}, {"id": "C02", "name": "Get Stars FC"}, {"id": "C03", "name": "Bakadaji FC"}, {"id": "C04", "name": "Basse FC"}, {"id": "C05", "name": "Batapa 11 FC"}, {"id": "C06", "name": "Bena Basse FC"}, {"id": "C07", "name": "Briffu FC"}, {"id": "C08", "name": "EJ Stars"}, {"id": "C09", "name": "Foday Kunda FC"}, {"id": "C10", "name": "Gambisara United FC"}, {"id": "C11", "name": "Garawol United FC"}, {"id": "C12", "name": "Jakaba FC"}, {"id": "C13", "name": "Kantora United FC"}, {"id": "C14", "name": "Kerewan FC"}, {"id": "C15", "name": "Kulari Half Die FC"}, {"id": "C16", "name": "Kulari United FC"}, {"id": "C17", "name": "Kuteh Jumbulu FC"}, {"id": "C18", "name": "Maka Masireh FC"}, {"id": "C19", "name": "Manju FC"}, {"id": "C20", "name": "River Fish FC"}, {"id": "C21", "name": "Saamanafa FC"}, {"id": "C22", "name": "Suduwol FC"}, {"id": "C23", "name": "T Junction FC"}, {"id": "C24", "name": "Tabaitou Golden Stars FC"}, {"id": "C25", "name": "Tabanding FC"}];
const goods={
 match:{title:'Match Detail Book 2027',tag:'Match books',caption:'25 clubs and match officials',group:['match','ref'],image:'club1.webp',extra:'red.jpg',price:'From D500',text:'Record your squad, line-ups, substitutions, goals and cards. Keep your season in one place.',pages:['club1.webp','club4.webp','club3.webp','org1.webp','org3.webp','org4.webp'],tags:'third division pdf digital printed matchday details hardcopy tablet referee scores stats officials '+teams.join(' ')},
 treasurer:{title:'Club Treasurer’s Book PRO 2027',tag:'Club finance',caption:'25 club editions · Printable PDF or editable digital',group:['finance'],image:'treasurer/C02.webp',price:'From D250',text:'Manage cash, mobile money and bank balances, income, expenses, outstanding payments and season reports. Choose the 86-page printable workbook or interactive editable book with automatic balances and reports.',pages:['treasurer/C02.webp','treasurer/accounts.webp','treasurer/monthly.webp'],tags:'finance treasurer ledger cash wave mobile money printable interactive '+treasurerClubs.map(c=>c.name).join(' ')},
 tactics:{title:'Football Tactics in Motion',tag:'Interactive coaching',caption:'The Late Run · Play the attack, then defend it.',group:['coach','free'],price:'Free',text:'Make a decision as the right-back, defend the same attack and try the cone drill.',pages:[],tags:'free sample football formation drill training build-up attack defend right back voice audio coach'},
 coach:{title:'Football Academy PRO',tag:'Coaching',caption:'48-page workbook, planner and videos',group:['coach'],image:'coach.jpg',price:'D750',text:'Plan sessions from U6 through U23 and adult football. Includes a 48-page PDF, an offline planner and video animations of drills and tactics.',pages:['coach.jpg','training3.webp','training4.webp','training5.webp'],tags:'sessions all ages drills tactics training pdf'},
 ref:{title:'Referee’s Notebook',tag:'Referees',caption:'Pocket edition for 24 matches',group:['ref'],image:'ref1.webp',price:'Enquire',text:'A pocket-size match record for goals, cards, substitutions and incidents. Ask us about price and availability before paying.',pages:['ref1.webp','ref2.webp','ref3.webp','ref4.webp'],tags:'referee officials match cards changes'},
 reading:{title:'The Royal Lion Mindset: Awa’s Season',tag:'Free sample',caption:'A football story from Basse · Opening chapters',group:['read'],image:'awa-cover.svg',price:'Free excerpt',text:'Meet Awa, a young goalkeeper in Basse fighting to be seen, heard and remembered. Read the opening chapters here or request the free 15-page preview on WhatsApp.',pages:['awa-cover.svg','awa-title-02.svg','awa-ch1-04.svg','awa-ch3-12.svg'],tags:'awa season royal lion mindset girls football story basse books omar'},
 clapping:{title:'When Nobody Is Clapping',tag:'Free sample',caption:'Football stories for young players',group:['read'],image:'reading1.webp',price:'Free excerpt',text:'A young footballer’s guide to confidence, character and pressure by O. K. Makalo. Read Fatou’s chapter here or request the 20-page sample on WhatsApp.',pages:['reading1.webp','reading3.webp','reading5.webp','reading6.webp','reading7.webp'],tags:'when nobody is clapping fatou mindset education books omar'},
 starter:{title:'Football Academy Starter Pack',tag:'Club management',caption:'9 pages of club templates',group:['coach'],image:'starter.jpg',price:'D500',text:'Start a player register, plan fixtures and approach sponsors. This nine-page PDF includes a sponsor letter and captions for your club’s social channels.',pages:['starter.jpg'],tags:'pdf players sponsor records fixtures'},
 pressure:{title:'Unbreakable on the Pitch',tag:'Reading',caption:'A 21-day mental training plan',group:['read'],image:'pressure.jpg',price:'Coming soon',text:'Mental strength for young footballers under pressure. This upcoming field manual includes illustrated explanations, reset routines and a 21-day plan.',pages:['pressure.jpg'],tags:'books mindset confidence'}
};
const ids=Object.keys(goods);
function readList(key){try{const data=JSON.parse(localStorage.getItem(key)||'[]');return Array.isArray(data)?data:[]}catch{return []}}
function saveList(key,data){try{localStorage.setItem(key,JSON.stringify(data));return true}catch{return false}}
let favourites=readList('mdsSaved').filter(id=>ids.includes(id)),basket=[],group='all';
const cover=(id,extra=false)=>'<span class="book'+(extra?' extra':'')+'"><img loading="lazy" alt="" src="'+media(goods[id][extra?'extra':'image'])+'"></span>';
function card(id){
 const g=goods[id], like=favourites.includes(id);
 if(id==='tactics'){
  const href='/shop/tactics/';
  return '<article class="card"><a href="'+href+'" class="thumb tactics" aria-label="Play The Late Run"><img alt="" src="/shop/tactics/cover.jpg" width="1200" height="760" loading="lazy"></a>'+
   '<button class="like" data-like="tactics" aria-label="Save '+g.title+'" aria-pressed="'+like+'">'+icon('heart')+'</button>'+
   '<div class="label">'+g.tag+'</div><h3><a class="product-title" href="'+href+'">'+g.title+'</a></h3><p>'+g.caption+'</p>'+
   '<a class="btn primary tim-play" href="'+href+'">Play free sample'+icon('arrow')+'</a></article>';
 }
 const matchName=id==='match'&&findTeam($('#q').value.trim().toLowerCase());
 return '<article class="card"><button data-product="'+id+'" class="thumb '+id+'" aria-label="View '+g.title+'">'+(matchName?'<span class="book"><img loading="lazy" src="'+media(editionImage(matchName))+'" alt=""></span>':(g.extra?cover(id,true):'')+cover(id))+'</button><button class="like" data-like="'+id+'" aria-label="Save '+g.title+'" aria-pressed="'+like+'">'+icon('heart')+'</button><div class="label">'+g.tag+'</div><h3><button class="product-title" data-product="'+id+'">'+g.title+'</button></h3><p>'+(matchName||g.caption)+'</p><div class="price"><span>'+g.price+'</span><button data-preview="'+id+'">'+(g.pages.length>1?'Preview':'Details')+icon('arrow')+'</button></div></article>';
}
function render(){
 const query=$('#q').value.trim().toLowerCase().split(/\s+/);
 const shown=ids.filter(id=>{
 const g=goods[id],raw=[g.title,g.tag,g.caption,g.tags,g.text].join(' ').toLowerCase();
 return (group==='all'||group==='free'&&g.pages.length>1||g.group.includes(group))&&query.every(word=>raw.includes(word));
 });
 if(group==='free'&&shown.includes('tactics'))shown.unshift(shown.splice(shown.indexOf('tactics'),1)[0]);
 $('#grid').innerHTML=shown.map(card).join('')||'<div class="empty"><h3>No matching resources</h3><p>Try a different club or product.</p><button class="btn border" data-action="endsearch">Show all products</button></div>';
 $$('.filters button').forEach(el=>el.setAttribute('aria-pressed',el.dataset.show===group));
 $('#reading').hidden=group!=='all'||!!$('#q').value;
 counters();
}
function counters(){
 for(let [key,n] of [['fav',favourites.length],['bag',basket.length]]){const el=$('#'+key+'count');el.textContent=n;el.hidden=!n}
}
render();

const drawer=$('#drawer'),body=$('#drawer-body');
let historyStack=[],current=null,noticeTimer,activeBook='match',mode='pdf',team='',ctMode='ctpdf',ctTeam='';
const focusStart=()=>{body.scrollTop=0;$('#drawer-head h2').setAttribute('tabindex','-1');$('#drawer-title').focus({preventScroll:true})};
function show(title,content,layout='',remember=true){
 if(drawer.open&&remember&&current)historyStack.push({...current,scroll:body.scrollTop,nodes:[...body.childNodes]});
 current={title,layout};drawer.className=layout;
 $('#drawer-title').textContent=title;$('#return').hidden=!historyStack.length;
 body.innerHTML=content;
 if(!drawer.open){drawer.showModal();document.body.classList.add('locked')}
 focusStart();
}
function back(){
 if(!historyStack.length){drawer.close();return}
 const prev=historyStack.pop();
 if(prev.layout==='cart')return showCart(false);
 if(prev.layout==='saved')return showSaved(false);
 if(prev.layout==='orders')return showOrders(false);
 if(prev.layout==='detail')return showProduct(prev.id,false);
 if(prev.layout==='covers')return covers(false);
 if(prev.layout==='payment')draft=prev.order;
 show(prev.title,'',prev.layout,false);current={title:prev.title,layout:prev.layout,id:prev.id,index:prev.index,order:prev.order};body.replaceChildren(...prev.nodes);body.scrollTop=prev.scroll;
}
drawer.addEventListener('close',()=>{document.body.classList.remove('locked');historyStack=[];current=null;body.replaceChildren()});
drawer.addEventListener('cancel',e=>{if(historyStack.length){e.preventDefault();back()}});
drawer.addEventListener('click',e=>{if(e.target===drawer)drawer.close()});
function notice(s){
 const n=$('#notice');(drawer.open?drawer:document.body).append(n);n.textContent=s;n.hidden=false;
 clearTimeout(noticeTimer);noticeTimer=setTimeout(()=>n.hidden=true,2500);
}
function empty(t,p,label='Browse products'){return '<section class="empty"><h3>'+t+'</h3><p>'+p+'</p><button class="btn primary" data-action="browse">'+label+icon('arrow')+'</button></section>'}
function chooseGroup(g){
 group=g;$('#q').value='';$('#searchbar').hidden=true;render();
 if(drawer.open)drawer.close();
 const selected=$('.filters [aria-pressed="true"]');
 $('.filters').scrollLeft=selected.offsetLeft-$('.filters').offsetLeft-16;
 $('#collection').scrollIntoView({block:'start'});
}
$('#q').addEventListener('input',render);
function search(){
 if(drawer.open)drawer.close();
 $('#searchbar').hidden=false;group='all';render();
 $('#collection').scrollIntoView({block:'start'});$('#q').focus();
}
function showSaved(remember=true){show('Favourites',favourites.length?'<div class="grid">'+favourites.map(card).join('')+'</div>':empty('No favourites yet','Tap the heart on a book to save it on this device.'),'saved',remember)}
function like(id){
 const saved=favourites.includes(id);
 favourites=saved?favourites.filter(k=>k!==id):[...favourites,id];
 if(!saveList('mdsSaved',favourites))notice('Saved for this visit only.');
 $$('[data-like="'+id+'"]').forEach(el=>el.setAttribute('aria-pressed',!saved));counters();
 if(current?.layout==='saved')showSaved(false);
}
function ask(label,message,style='primary'){
 return '<a class="btn '+style+'" href="'+wa(message)+'" target="_blank" rel="noopener noreferrer">'+label+icon('external')+'</a>';
}
$('#whatsapp').href=wa('Hello Majesty Digital Shop, I need help with an order.');
const purchaseOptions={
 ctpdf:{name:'Printable PDF',cost:250,sku:'CT27-PDF',summary:'86-page club-branded workbook',detail:'Receive your protected printable workbook and opening password after payment verification.'},
 ctapp:{name:'Interactive editable',cost:498,sku:'CT27-APP',summary:'Phone, tablet and laptop',detail:'Receive your own club access code after payment verification. Create your own password once and return to your private book.'},
 digital:{name:'Interactive digital',cost:750,sku:'MD27-APP',summary:'Phone, tablet and laptop',detail:'We send a personal code and a link after payment verification. Matches save in your browser. Export a backup before switching devices.'},
 pdf:{name:'Fillable PDF',cost:500,sku:'MD27-PDF',summary:'A file for your club or match officials',detail:'We send a protected PDF and its opening code. Open it in a PDF reader with form support.'},
 print:{name:'Printed book',cost:1250,sku:'MD27-PRINT',summary:'A physical copy for matchday',detail:'Check availability and collection on WhatsApp before paying. Printing is separate from digital delivery.'},
 coach:{name:'Football Academy PRO',cost:750,sku:'ACADEMY-PRO'},
 starter:{name:'Football Academy Starter Pack',cost:500,sku:'STARTER-PACK'}
};
function editionImage(name){
 const i=teams.indexOf(name);
 return i===0?'org1.webp':i===5?'red.jpg':i===6||i<0?'club1.webp':'clubs/'+String(i).padStart(2,'0')+'.jpg';
}
function findTeam(q){
 if(q.length<2)return '';
 const r=teams.filter(t=>t.toLowerCase().includes(q));
 return r.length===1?r[0]:teams.find(t=>t.toLowerCase()===q)||'';
}
function covers(remember=true){
 const content='<p class="fine">Choose the cover for your PDF or printed book.</p><label class="sr-only" for="filterTeam">Find a club</label><input id="filterTeam" type="search" placeholder="Club name or match officials" autocomplete="off"><div class="editions">'+teams.map((t,i)=>'<button data-action="pick" data-index="'+i+'" aria-pressed="'+(team===t)+'"><img loading="lazy" alt="" src="'+media(editionImage(t))+'"><span>'+htmlEscape(t)+'</span></button>').join('')+'</div><p id="noEditions" hidden>No matching editions. Try another name.</p>';
 show('25 clubs and match officials',content,'covers',remember);
 $('#filterTeam').oninput=e=>{
  const q=e.target.value.trim().toLowerCase();
  $$('.editions button').forEach((b,i)=>b.hidden=!teams[i].toLowerCase().includes(q));
  $('#noEditions').hidden=!!$('.editions button:not([hidden])');
 };
}
function pickEdition(b){
 team=teams[+b.dataset.index];if(mode==='digital')mode='pdf';
 if(historyStack.at(-1)?.layout==='detail')back();else showProduct('match',false);
 $('#team')?.scrollIntoView({block:'center'});
}
function formatPicker(){
 return '<fieldset class="formats"><legend>Choose your format</legend>'+['pdf','digital','print'].map(key=>{
 const x=purchaseOptions[key];return '<label><input type="radio" name="format" value="'+key+'" '+(mode===key?'checked':'')+'><span><b>'+x.name+'</b><small>'+x.summary+'</small></span><b>'+money(x.cost)+'</b></label>'}).join('')+'</fieldset><div id="edition"><label for="team">Club or officials’ edition</label><select id="team"><option value="">Choose an edition</option>'+teams.map(t=>'<option '+(team===t?'selected':'')+'>'+htmlEscape(t)+'</option>').join('')+'</select><button class="link" data-action="covers">'+icon('book')+'Browse all 26 covers</button></div><p id="formatNote" aria-live="polite"></p>';
}
function ctCover(name){return 'treasurer/'+(treasurerClubs.find(c=>c.name===name)?.id||'C02')+'.webp'}
function ctPicker(){return '<fieldset class="formats"><legend>Choose your format</legend>'+['ctpdf','ctapp'].map(k=>{const x=purchaseOptions[k];return '<label><input type="radio" name="ctformat" value="'+k+'" '+(ctMode===k?'checked':'')+'><span><b>'+x.name+'</b><small>'+x.summary+'</small></span><b>'+money(x.cost)+'</b></label>'}).join('')+'</fieldset><div id="ctedition"><label for="ctteam">Choose your club</label><select id="ctteam"><option value="">Choose a club</option>'+treasurerClubs.map(c=>'<option '+(ctTeam===c.name?'selected':'')+'>'+htmlEscape(c.name)+'</option>').join('')+'</select></div><p id="formatNote" aria-live="polite"></p>'}
function productActions(id){
 if(['match','treasurer','coach','starter'].includes(id))return '<div class="buy-tools"><button class="btn primary" id="buy" data-action="buy">Buy now</button><button class="btn border" data-action="add" id="add">'+icon('bag')+'Add to basket</button></div>';
 if(id==='reading')return '<button class="btn primary full" data-preview="reading">'+icon('book')+' Read excerpt</button>'+ask('Request the 15-page preview','Hello, please send the free 15-page preview of The Royal Lion Mindset: Awa’s Season.','border full')+'<p>Opening chapters preview. The full book is still under review.</p>';
 if(id==='clapping')return '<button class="btn primary full" data-preview="clapping">'+icon('book')+' Read excerpt</button>'+ask('Request the 20-page sample','Hello, please send the free 20-page sample of When Nobody Is Clapping.','border full')+'<p>Adapted from The Royal Lion Mindset. The full book is still under review.</p>';
 if(id==='ref')return ask('Ask about availability','Hello, what are the price and collection options for the Referee’s Notebook 2027?','primary full');
 return '<p class="message">This title is in preparation. No orders or payments are open yet.</p>';
}
function showProduct(id,remember=true){
 if(id==='tactics')return location.assign('/shop/tactics/');
 const g=goods[id];if(!g)return;
 activeBook=id;
 const selected=$('#q').value.trim().toLowerCase();
 if(id==='match'&&selected.length>1&&remember){const found=findTeam(selected);if(found){team=found;mode='pdf'}}
 const intro='<div class="detail-top"><div class="thumb '+id+'">'+cover(id)+'</div><div><div class="label">'+g.tag+'</div><h3>'+g.title+'</h3><b>'+g.price+'</b></div></div>';
 const demo=id==='match'?'<button class="link" data-action="demo">'+icon('plus')+'Try the digital book</button>':'';
 const extras=id==='match'?'<button class="link open-book" data-action="open">'+icon('key')+'Already have a code? Open digital book</button>':
 id==='treasurer'?'<a class="link open-book" href="https://treasurer.majestyunitedfa.com/">'+icon('key')+'Already have a code? Open treasurer book</a>':
 id==='coach'||id==='starter'?'<button class="link" data-action="bundle">'+icon('plus')+' Get both coaching packs · D1,250</button>'+ask('Ask for a PDF sample','Hello, please send me a preview of '+g.title+'.','plain'):'';
 show('Product details',intro+(id==='match'?promoBox():'')+'<p>'+g.text+'</p><div class="inline-actions"><button data-preview="'+id+'" class="link">'+icon('book')+(g.pages.length===1?'View cover':'Preview pages')+'</button>'+demo+'<button data-share="'+id+'" class="link">'+icon('share')+'Share</button></div>'+(id==='match'?formatPicker():id==='treasurer'?ctPicker():'')+productActions(id)+extras,'detail',remember);
 current.id=id;configure();
}
function configure(){
 const x=purchaseOptions[activeBook==='match'?mode:activeBook==='treasurer'?ctMode:activeBook];if(!x)return;
 const print=x.sku==='MD27-PRINT', needsTeam=activeBook==='match'&&mode!=='digital';
 if(activeBook==='treasurer'){
  $('#formatNote').textContent=x.detail;$('.detail-top img').src=media(ctCover(ctTeam));$('.detail-top img').alt=ctTeam||'Sample cover';$('.detail-top b').textContent=money(x.cost)+' · '+x.name;
 }
 if($('#edition')){
  $('#edition').hidden=!needsTeam;$('#formatNote').textContent=x.detail;
  const cover=$('.detail-top img');
  cover.src=media(editionImage(needsTeam?team:''));cover.alt=needsTeam&&team?team+' cover':'Sample cover';
  $('.detail-top b').textContent=money(x.cost)+' · '+x.name;
 }
 $('#buy').textContent=print?'Check availability on WhatsApp':'Buy now · '+money(x.cost);
 $('#add').hidden=print;
 if($('#formatNote'))$('#formatNote').className='';
}
body.addEventListener('change',e=>{
 if(e.target.name==='ctformat'){ctMode=e.target.value;configure()}
 if(e.target.id==='ctteam'){ctTeam=e.target.value;configure()}
 if(e.target.name==='format'){mode=e.target.value;configure()}
 if(e.target.id==='team'){team=e.target.value;configure()}
});
function preview(id,index=0,remember=true){
 if(id==='tactics')return location.assign('/shop/tactics/');
 const g=goods[id],length=g.pages.length;
 const selected=id==='match'&&mode!=='digital'&&team;
 const page=selected&&team===teams[0]?(index+3)%6:index;
 const custom=selected&&page===0&&team!==teams[0];
 const arrows=length>1?'<div class="pager"><button class="btn border" data-page="'+(index-1)+'" '+(index===0?'disabled':'')+' aria-label="Previous page">'+icon('back')+'</button><span>Preview '+(index+1)+' of '+length+'</span><button class="btn border" data-page="'+(index+1)+'" '+(index===length-1?'disabled':'')+' aria-label="Next page">'+icon('arrow')+'</button></div>':'';
 const desc=custom?team+' cover':({match:['Bena Basse cover','Team sheet · Bena Basse','Season tracker · Bena Basse','Match officials cover','Match record','Decisions and report'],reading:['Cover','Awa’s Season','Five O’Clock','Ninety Seconds'],clapping:['Cover','Before the first whistle','The mistake you keep replaying','Fatou at training','The next Saturday'],coach:['Coach’s workbook','Training session','Rondo drill','Four-gate game'],treasurer:['Get Stars sample cover','Accounts and mobile money','Monthly statement'],ref:['Pocket notebook','Scorecard','Cards and changes','Incident report']})[id]?.[page]||'Cover';
 const action=id==='reading'?ask('Request the 15-page preview','Please send the free 15-page preview of The Royal Lion Mindset: Awa’s Season.','primary full'):id==='clapping'?ask('Request the full sample','Please send the 20-page preview of When Nobody Is Clapping.','primary full'):
 id==='match'?'<button class="btn primary full" data-action="todetail">Choose a format</button>':'<button class="btn primary full" data-action="todetail">See product details</button>';
 show(g.title,arrows+'<button id="zoom" data-action="zoom" aria-label="Change page size"><img alt="'+desc+'" src="'+media(custom?editionImage(team):g.pages[page])+'"></button><small class="page-caption">'+desc+' · Tap the page to zoom</small>'+action,'reader',remember);
 current.id=id;current.index=index;
}
drawer.addEventListener('keydown',e=>{
 if(current?.layout!=='reader')return;
 if(e.key==='ArrowRight')$('[aria-label="Next page"]')?.click();
 if(e.key==='ArrowLeft')$('[aria-label="Previous page"]')?.click();
});
function demo(added=false,remember=true){
 show('Try a match event','<div class="scorebox"><div class="label">Practice match · second half</div><div class="board"><span><img src="media/bena.webp" alt="">Bena Basse</span><b>2 : '+(added?'2':'1')+'</b><span><img src="media/batapa.webp" alt="">Batapa 11</span></div><p aria-live="polite">'+(added?'64′ · Goal · A. Badjie · Batapa 11':'61′ · Goal · A. Bojang · Bena Basse')+'</p><button class="btn gold full" data-action="'+(added?'reset':'goal')+'">'+(added?'Reset this match':'+ Add a goal for Batapa 11')+'</button></div><p>This fictional match shows how scoring works in the digital edition. Your practice events stay here.</p><button class="btn primary full" data-action="digital">View digital edition · D750</button>','trial',remember);
}
function openDigital(){location.assign('/shop/match-book/')}
function menu(){show('Majesty Digital Shop','<div class="menu-list">'+[['browse','book','Shop all resources'],['covers','book','Club and officials’ covers'],['samples','book','Free samples'],['orders','bag','My purchases'],['saved','heart','Favourites'],['open','key','Open digital book'],['help','external','Order help'],['qr','share','Share this shop']].map(([a,i,t])=>'<button data-action="'+a+'">'+icon(i)+t+icon('arrow')+'</button>').join('')+'</div>','menu')}
function share(id){
 const url=C.SHOP_URL+(id==='match'&&team&&mode!=='digital'?'#edition-'+teams.indexOf(team):id==='match'?'#match-detail-book':id?'#product-'+id:'');
 const text=id?goods[id].title+' · '+goods[id].price:'Majesty Digital Shop';
 if(navigator.share)return navigator.share({url,title:text,text}).catch(e=>{if(e.name!=='AbortError')copy(url)});
 copy(url);
}
async function copy(t){
 try{await navigator.clipboard.writeText(t);notice('Copied')}catch{window.prompt('Copy this text',t)}
}
function qr(){show('Share the shop','<img class="shop-qr" src="media/qr.png" alt="Scan to visit Majesty Digital Shop"><p class="center">majestyunitedfa.com/shop/</p><button class="btn primary full" data-action="share">'+icon('share')+'Share shop link</button>','qr')}


const promoActive=()=>Date.now()<Date.parse(C.PROMO_EXPIRY||'2027-01-02T00:00:00Z');
const promoClaimed=()=>readList('mdsPromoClaims').some(x=>x&&x.code===(C.PROMO_CODE||'MATCHSTARTER'));
const isMatchLine=x=>['pdf','digital','print'].includes(x.key);
function promoBox(){return promoActive()?'<div class="promo-box"><div class="label">2027 Season Launch Offer</div><p><b>Buy any Match Detail Book 2027, get a FREE Academy Starter Pack worth D500.</b></p><p>Use code <code>'+htmlEscape(C.PROMO_CODE||'MATCHSTARTER')+'</code> in your basket. Offer ends 1 January 2027. Payment via Wave.</p></div>':''}
function applyPromo(code){
 code=String(code||'').trim().toUpperCase();
 if(code!==(C.PROMO_CODE||'MATCHSTARTER'))return false;
 if(!promoActive()){notice('This offer ended on 1 January 2027.');return true}
 if(!basket.some(isMatchLine)){notice('Add a Match Detail Book first, then use MATCHSTARTER.');return true}
 if(basket.some(x=>x.key==='starter')){notice('Academy Starter Pack is already in your basket.');return true}
 if(promoClaimed()){notice('MATCHSTARTER was already claimed on this device. One free Starter Pack per order.');return true}
 basket.push({key:'starter',team:'',promo:true});persist();notice('Free Academy Starter Pack added');showCart(false);return true;
}
const validLine=x=>x&&typeof x.key==='string'&&Object.hasOwn(purchaseOptions,x.key)&&x.key!=='print'&&(['digital','starter','coach'].includes(x.key)?x.team==='':['ctpdf','ctapp'].includes(x.key)?treasurerClubs.some(c=>c.name===x.team):teams.includes(x.team))&&(!x.promo||x.key==='starter');
const matches=(a,b)=>a.key===b.key&&a.team===b.team;
function unique(lines){return lines.filter((item,n,ls)=>ls.findIndex(o=>matches(o,item))===n)}
function lineInfo(item){
 const d=purchaseOptions[item.key];
 if(['ctpdf','ctapp'].includes(item.key))return {...d,id:'treasurer',label:'Club Treasurer’s Book PRO 2027 · '+d.name+' · '+item.team};
 return {...d,cost:item.promo?0:d.cost,id:['starter','coach'].includes(item.key)?item.key:'match',label:(['starter','coach'].includes(item.key)?d.name:'Match Detail Book 2027 · '+d.name+(item.team?' · '+item.team:''))+(item.promo?' · FREE with MATCHSTARTER':'')};
}
basket=unique(readList('mdsBasket').filter(validLine));counters();
function persist(){if(!saveList('mdsBasket',basket))notice('Basket saved for this visit only');counters()}
function total(lines){return lines.reduce((sum,e)=>sum+lineInfo(e).cost,0)}
function productLine(x,i,canRemove){
 const l=lineInfo(x);
 return '<div class="orderline"><div class="mini-cover '+l.id+'"><img src="'+media(l.id==='match'?editionImage(x.team):l.id==='treasurer'?ctCover(x.team):goods[l.id].image)+'" alt=""></div><div><b>'+htmlEscape(l.label)+'</b><small>'+(x.promo?'FREE · worth D500':money(l.cost))+'</small></div>'+(canRemove?'<button class="remove" data-remove="'+i+'" aria-label="Remove '+htmlEscape(l.label)+'">'+icon('close')+'</button>':'')+'</div>';
}
const sumRow=lines=>'<div class="total"><strong>Total</strong><strong>'+money(total(lines))+'</strong></div>';
function startPurchase(action){
 const x={key:activeBook==='match'?mode:activeBook==='treasurer'?ctMode:activeBook,team:activeBook==='treasurer'?ctTeam:activeBook==='match'&&mode!=='digital'?team:''};
 if(activeBook==='treasurer'&&!treasurerClubs.some(c=>c.name===ctTeam)){ $('#formatNote').textContent='Choose your club to continue.';$('#formatNote').className='error';$('#ctteam').focus();return; }
 if(['pdf','print'].includes(x.key)&&!teams.includes(x.team)){
 $('#formatNote').textContent='Choose a club or the match officials’ edition to continue.';$('#formatNote').className='error';
 $('#team').focus();return;
 }
 if(x.key==='print')return printRequest(x);
 if(!validLine(x))return;
 if(action==='buy')return checkout([x]);
 if(!basket.some(b=>matches(b,x)))basket.push(x);
 persist();showCart()
}
function showCart(remember=true){
 const both=['starter','coach'].every(k=>basket.some(x=>x.key===k));
 const bundle=!both?'<button class="link" data-action="bundle">Add both coaching packs · D1,250</button>':'<p>Both coaching packs included · D1,250.</p>';
 show('Shopping basket',basket.length?basket.map((l,i)=>productLine(l,i,true)).join('')+
 sumRow(basket)+'<button class="btn primary full" data-action="checkout">Continue with Wave '+icon('arrow')+'</button><button class="btn border full" data-action="browse">Keep shopping</button><div class="tip">'+bundle+'<small>One of each selected edition. Ask us about multiple copies.</small></div><details><summary>Have a discount code?</summary><form id="offer"><label for="discount">Offer code</label><input type="text" id="discount" maxlength="24" autocomplete="off" pattern="[A-Za-z0-9_\\-]{2,24}" required><p>Enter MATCHSTARTER with a Match Detail Book to add the free Academy Starter Pack (worth D500). Offer ends 1 January 2027.</p><button class="btn border full">Apply code '+icon('external')+'</button></form></details>':empty('Your basket is empty','Choose a match book or a coaching pack to get started.'),'cart',remember)
}
function bundle(){
 basket=unique([...basket,{key:'coach',team:''},{key:'starter',team:''}]);persist();
 showCart(current?.layout!=='cart')
}
const orderKey='mufaOrders';
const localOrders=()=>readList(orderKey).filter(o=>o&&typeof o.ref==='string'&&typeof o.name==='string'&&Number.isFinite(+o.amount));
function saveOrder(o){
 const next=[...localOrders().filter(prev=>prev.ref!==o.ref),o];
 return saveList(orderKey,next);
}
function makeOrder(items){
 const rows=items.map(lineInfo),sku=rows.length>1?'SET':rows[0].sku;
 return {ref:'MDS-'+sku+'-'+Array.from(crypto.getRandomValues(new Uint8Array(12)),b=>b.toString(16).padStart(2,'0')).join('').toUpperCase(),name:rows.map(i=>i.label).join(' + '),amount:total(items),date:new Date().toLocaleDateString('en-GB'),items:items.map(x=>({key:x.key,team:x.team,...(x.promo?{promo:true}:{})})),...(items.some(x=>x.promo)?{promo:C.PROMO_CODE||'MATCHSTARTER'}:{}),status:'Started'};
}
function listOrdersText(o){return o.name+' · '+money(o.amount)+'\nOrder reference: '+o.ref}
function printRequest(item){
 const order=makeOrder([item]);
 const note=saveOrder({...order,status:'Print enquiry'})?'':'<p>Keep your order reference. This browser cannot store it.</p>';
 show('Printed book','<div class="label">Availability request</div>'+productLine(item,0,false)+(promoActive()?'<p><b>Promo MATCHSTARTER:</b> free Academy Starter Pack worth D500 with this book, after payment verification. Offer ends 1 January 2027.</p>':'')+'<p>Confirm availability and collection on WhatsApp before sending payment. Opening this message creates an enquiry only.</p><code>'+order.ref+'</code>'+note+ask('Check availability on WhatsApp','Hello, please confirm stock and collection for one printed book.'+(promoActive()?'\nPromo code: MATCHSTARTER · Free Academy Starter Pack':'')+'\n'+listOrdersText(order),'primary full'),'print');
}
let draft=null;
function checkout(items,resume){
 if(!items.length||!items.every(validLine)||!C||C.MODE!=='manual-wave-live'||(resume&&(!/^MDS-[A-Z0-9-]{5,55}$/.test(resume.ref)||resume.amount!==total(items)))){notice('Checkout is unavailable. Please contact the shop.');return}
 draft=resume||makeOrder(items);
 const stored=saveOrder(draft);
 const d=items.map(i=>i.key);
 const how=[d.includes('ctapp')?'Treasurer book link and personal club access code.': '',d.includes('ctpdf')?'Protected printable treasurer workbook and opening password.':'',d.includes('digital')?'Digital book link and personal access code.':'',d.includes('pdf')?'Selected PDF and opening code.':'',d.includes('coach')?'Private coaching pack with planner and videos.':'',d.includes('starter')?'Starter Pack PDF.':''].filter(Boolean).join(' ');
 show('Pay with Wave','<div class="label">Order summary</div>'+items.map((x,i)=>productLine(x,i,false)).join('')+sumRow(items)+
 '<div class="wave"><small>Send '+money(draft.amount)+' by Wave to</small><strong>'+htmlEscape(C.WAVE_DISPLAY)+'</strong><div>Coach Jallow · Majesty United Football Academy</div><button class="link" data-action="wave">'+icon('copy')+'Copy Wave number</button></div><p>Check the recipient before paying. Send the payment screenshot and reference to the shop on WhatsApp. We verify each payment before delivery.</p>'+
 '<div class="refbox"><code>'+htmlEscape(draft.ref)+'</code><button class="mini" data-copy="'+htmlEscape(draft.ref)+'" aria-label="Copy order reference">'+icon('copy')+'</button></div>'+
 (!stored?'<p class="error">Save your reference. This browser cannot keep it.</p>':'')+
 '<form id="proof"><label for="name">Your full name</label><input type="text" id="name" required autocomplete="name" maxlength="76" pattern=".*\\S.*"><label for="tel">WhatsApp number</label><input type="tel" autocomplete="tel" id="tel" required minlength="7" maxlength="25" pattern="\\+?[0-9 ]{7,24}"><p class="fine">Your name and phone go in the WhatsApp message. Attach your receipt there.</p><button class="btn primary full">Send proof on WhatsApp '+icon('external')+'</button><div id="sent" role="status"></div></form><p class="fine"><b>After verification</b><br>'+how+'</p>','payment');
 current.order=draft;
}
function sendProof(){
 const name=$('#name').value.trim(),phone=$('#tel').value.trim(),o=draft;
 if(!name||phone.replace(/\D/g,'').length<7){notice('Enter a name and valid WhatsApp number');return}
 const text=['Hello Majesty Digital Shop, I paid by Wave.',listOrdersText(o),...(o.promo?['Promo code: '+o.promo+' · Free Academy Starter Pack included']:[]),'Name: '+name,'Phone: '+phone,'I will attach my payment screenshot.'].join('\n');
 window.open(wa(text),'_blank','noopener,noreferrer');
 $('#sent').innerHTML='<p>After sending your receipt in WhatsApp, tap below to save the order for follow-up.</p><button type="button" class="btn border full" data-action="proofsent">I sent my receipt</button>'+ask('Reopen WhatsApp',text,'plain');
}
function proofSent(){
 const o={...draft,status:'Awaiting verification'};
 if(!saveOrder(o)){notice('Save your reference before leaving.');return}
 if(o.promo)saveList('mdsPromoClaims',[...readList('mdsPromoClaims'),{code:o.promo,ref:o.ref,amount:o.amount,date:new Date().toISOString()}]);basket=basket.filter(item=>!o.items.some(i=>matches(i,item)));persist();historyStack=[];showOrders(false);
}
function followUp(o){
 return ask('Ask about this order','Hello, please check the status of my order.\n'+listOrdersText(o),'plain');
}
function showOrders(remember=true){
 const list=localOrders().reverse();
 show('My purchases','<button data-action="open" class="btn primary full">'+icon('key')+'Open digital match book</button><a class="btn border full" href="https://treasurer.majestyunitedfa.com/">Open treasurer book</a><p>Orders started in this browser appear here. Use your reference to check delivery with us. A saved order is not proof of payment.</p><div id="lookup"></div>'+
 (list.length?list.map((o,i)=>'<div class="receipt"><div class="label" data-receipt="'+i+'">'+htmlEscape(o.status||'Order started')+'</div><h3>'+htmlEscape(o.name)+'</h3><div>'+money(+o.amount)+' · '+htmlEscape(o.date)+'</div><div class="refbox"><code>'+htmlEscape(o.ref)+'</code><button class="mini" data-copy="'+htmlEscape(o.ref)+'" aria-label="Copy reference">'+icon('copy')+'</button></div><div data-status="'+i+'"></div>'+
 (Array.isArray(o.items)&&o.items.length&&o.status==='Started'&&o.items.every(validLine)&&total(o.items)===o.amount?'<button class="link" data-resume="'+i+'">Resume checkout</button>':'')+followUp(o)+'</div>').join(''):empty('No purchases on this device','If you ordered on another device, send your reference to the shop.'))+ask('WhatsApp support','Hello, I need help finding an order.','border full'),'orders',remember);
 current.orders=list;
 if(typeof updateReceipts==='function')updateReceipts(list);
}
function goTo(id){
 if(drawer.open)drawer.close();
 $('#'+id).scrollIntoView({block:'start'});
}
const actions={
 covers:()=>covers(),pick:pickEdition,search,endsearch:()=>chooseGroup('all'),saved:()=>showSaved(),bag:()=>showCart(),menu,orders:()=>showOrders(),help:()=>goTo('help'),
 close:()=>drawer.close(),back,open:openDigital,browse:()=>chooseGroup('all'),samples:()=>chooseGroup('free'),
 add:()=>startPurchase('add'),buy:()=>startPurchase('buy'),bundle,checkout:()=>checkout([...basket]),wave:()=>copy(C.WAVE_NUMBER),proofsent:proofSent,
 demo:()=>demo(),goal:()=>demo(true,false),reset:()=>demo(false,false),digital:()=>{mode='digital';if(historyStack.at(-1)?.layout==='detail')back();else showProduct('match',false)},
 todetail:()=>{if(historyStack.at(-1)?.layout==='detail')back();else showProduct(current.id,false)},
 zoom:()=>$('#zoom').classList.toggle('enlarged'),qr,share:()=>share()
};
document.addEventListener('click',e=>{
 const btn=e.target.closest('button,a');if(!btn||btn.disabled)return;
 const d=btn.dataset;
 if(d.show){e.preventDefault();chooseGroup(d.show)}
 else if(d.product)showProduct(d.product);
 else if(d.preview)preview(d.preview);
 else if(d.like)like(d.like);
 else if(d.share)share(d.share);
 else if(d.copy)copy(d.copy);
 else if(d.page!==undefined)preview(current.id,+d.page,false);
 else if(d.remove!==undefined){basket.splice(+d.remove,1);persist();showCart(false)}
 else if(d.resume!==undefined){const order=current.orders[+d.resume];checkout(order.items,order)}
 else if(d.action&&Object.hasOwn(actions,d.action))actions[d.action](btn);
});
body.addEventListener('submit',e=>{
 e.preventDefault();
 if(e.target.id==='proof')sendProof();
 if(e.target.id==='offer'){if(applyPromo($('#discount').value))return;window.open(wa('Please check my offer code '+$('#discount').value+' for '+basket.map(x=>lineInfo(x).label).join(' + ')+'. Regular total '+money(total(basket))+'. Please confirm the total before I pay.'),'_blank','noopener,noreferrer')}
});
function openRoute(){
 const slug=location.hash.slice(1);
 if(!/^(product-|match-detail-book$|editions$|edition-|purchases$|samples$)/.test(slug))return;
 historyStack=[];
 if(slug.startsWith('product-')&&ids.includes(slug.slice(8)))showProduct(slug.slice(8),false);
 if(slug==='match-detail-book')showProduct('match',false);
 if(slug==='editions')covers(false);
 if(/^edition-([0-9]|1[0-9]|2[0-5])$/.test(slug)){team=teams[+slug.slice(8)];mode='pdf';showProduct('match',false)}
 if(slug==='purchases')showOrders(false);
 if(slug==='samples')chooseGroup('free');
}
window.addEventListener('hashchange',openRoute);
window.addEventListener('DOMContentLoaded',openRoute,{once:true});

