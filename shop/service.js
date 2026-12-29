'use strict';
// Reuse the existing public reviews client. Database policies control staff access.
const SB="https://zmmmcbydniltjiocfdkx.supabase.co";
const ANON="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InptbW1jYnlkbmlsdGppb2NmZGt4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTUxMTY4NTEsImV4cCI6MjExMDY5Mjg1MX0.1cYTnmFGQn4wdEC1fDVxHHSbKomQXIB-9txbpVhxMlk";
const staffHint='19c87935891b4796a23713034c6441b9d36d18d54cdf9a7573247e5403f4d0bf';

function stored(key){try{return localStorage.getItem(key)||''}catch{return ''}}
async function shopApi(path,method='GET',data=null,admin=false,prefer=''){
 const head={apikey:ANON,'Content-Type':'application/json'};
 if(admin){
  const token=stored('mufa_token');
  if(!token)throw Error('Please sign in again.');
  head.Authorization='Bearer '+token;
 }
 if(prefer)head.Prefer=prefer;
 const controller=new AbortController(),timer=setTimeout(()=>controller.abort(),12000);
 try{
  const result=await fetch(SB+'/rest/v1/'+path,{method,headers:head,body:data?JSON.stringify(data):undefined,signal:controller.signal,cache:'no-store'});
  if(!result.ok)throw Error('Request failed');
  const text=await result.text();return text?JSON.parse(text):null;
 }finally{clearTimeout(timer)}
}
async function staffView(){
 // The hint only selects menu visibility. Supabase RLS enforces all read and write permissions.
 const email=stored('mufa_email').toLowerCase();
 if(!stored('mufa_token')||!email||!crypto.subtle)return;
 const hash=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(email));
 if([...new Uint8Array(hash)].map(x=>x.toString(16).padStart(2,'0')).join('')===staffHint)$('#staff').hidden=false;
}
const titles={
 pdf:'Match Detail Book 2027 · PDF',digital:'Match Detail Book 2027 · Digital',print:'Match Detail Book 2027 · Print',
 coach:goods.coach.title,starter:goods.starter.title,ref:goods.ref.title
};
function reviewLine(r,controls=''){
 const n=Number(r.rating);
 if(!Number.isInteger(n)||n<1||n>5)return '';
 return '<article class="review"><span class="stars" aria-label="'+n+' stars out of five">'+'★'.repeat(n)+'☆'.repeat(5-n)+'</span><b>'+htmlEscape(r.reviewer_name)+'</b><small>'+htmlEscape(r.product)+' · '+new Date(r.created_at).toLocaleDateString('en-GB')+'</small><p>'+htmlEscape(r.review_text)+'</p>'+controls+'</article>';
}
async function loadReviews(){
 const sum=$('#revSummary'),list=$('#revList');
 try{
  const rows=await shopApi('shop_reviews?status=eq.approved&select=product,reviewer_name,rating,review_text,created_at&order=created_at.desc&limit=50');
  if(!rows.length){sum.textContent='No reviews yet. Bought a book? Tell other buyers how you used it.';list.replaceChildren();return}
  const rating=rows.reduce((a,r)=>a+Number(r.rating),0)/rows.length;
  sum.textContent=rating.toFixed(1)+' / 5 from '+(rows.length===50?'the latest ':'')+rows.length+' approved review'+(rows.length>1?'s':'');
  list.innerHTML=rows.map(r=>reviewLine(r)).join('');
 }catch{sum.innerHTML='Reviews are unavailable. <button data-action="retryreviews" class="link">Try again</button>'}
}
const validReference=r=>/^(MDS|MUFA)-[A-Z0-9-]{5,55}$/.test(r);
function reviewForm(){
 show('Write a review','<p>Use your shop order reference so we can check your purchase. Only your display name, product, rating and review will appear publicly after approval.</p><form id="reviewForm">'+
 '<label for="revProduct">Product</label><select id="revProduct" required><option value="">Choose a product</option>'+Object.values(titles).map(t=>'<option>'+htmlEscape(t)+'</option>').join('')+'</select>'+
 '<label for="revOrder">Private order reference</label><input id="revOrder" required maxlength="60" autocapitalize="characters" autocomplete="off" placeholder="MDS-… or MUFA-…" list="recentRefs"><datalist id="recentRefs">'+localOrders().reverse().filter(o=>validReference(o.ref)).slice(0,15).map(o=>'<option value="'+htmlEscape(o.ref)+'">'+htmlEscape(o.name)+'</option>').join('')+'</datalist>'+
 '<label for="revName">Public display name</label><input id="revName" maxlength="60" required autocomplete="nickname">'+
 '<label for="revRating">Rating</label><select id="revRating" required><option value="">Choose a rating</option>'+[5,4,3,2,1].map(n=>'<option value="'+n+'">'+n+' star'+(n===1?'':'s')+'</option>').join('')+'</select>'+
 '<label for="revText">Your review</label><textarea rows="4" id="revText" minlength="10" maxlength="600" required placeholder="What helped on matchday or in training?"></textarea>'+
 '<input hidden aria-hidden="true" tabindex="-1" id="revWeb" type="text" autocomplete="off"><p class="fine">Leave out phone numbers, payment information and private codes.</p><p class="error" id="revError" role="alert"></p>'+
 '<button type="submit" class="btn primary full">Send for approval</button></form>','write');
}
async function submitReview(form){
 const name=$('#revName').value.trim(),ref=$('#revOrder').value.trim().toUpperCase(),product=$('#revProduct').value,rating=Number($('#revRating').value),msg=$('#revText').value.trim();
 const error=$('#revError'),send=form.querySelector('button');
 if(send.disabled||$('#revWeb').value)return;
 if(!validReference(ref)){error.textContent='Check the order reference in My purchases or in the WhatsApp order message.';return}
 if(!name||msg.length<10||!Object.values(titles).includes(product)||rating<1||rating>5){error.textContent='Please add a display name, product, rating and at least ten characters.';return}
 if(/https?:\/\/|www\.|(?:MUFA|MDS)-|\d{7,}/i.test(name+' '+msg)){error.textContent='Remove links, order references and phone numbers from the public fields.';return}
 if(Date.now()-Number(stored('mufaReviewAt'))<60000){error.textContent='Please wait a minute between reviews.';return}
 send.disabled=true;error.textContent='';send.textContent='Sending…';
 try{
  await shopApi('shop_reviews','POST',{product,reviewer_name:name,rating,review_text:msg,order_ref:ref,status:'pending'},false,'return=minimal');
  try{localStorage.setItem('mufaReviewAt',Date.now())}catch{}
  if(form.isConnected)show('Review received','<p>Thank you. We’ll check your purchase and review before publishing it.</p><button class="btn primary full" data-action="close">Done</button>','sent',false);
 }catch{
  send.disabled=false;send.textContent='Send for approval';error.textContent='The review did not go through. Check your connection and try again.';
 }
}
function showStaff(){
 if($('#staff').hidden)return;
 show('Manage shop','<div id="orderDesk"></div><h3>Pending reviews</h3><p>Check each reference, product and Wave payment in the original sales record. Approval removes the private order reference from the public review.</p><div id="pending"></div>','staff');
 if(typeof startOrderDesk==='function')startOrderDesk();
 loadPending();
}
async function loadPending(){
 const panel=$('#pending');if(!panel)return;
 panel.textContent='Loading…';
 try{
  const pending=await shopApi('shop_reviews?status=eq.pending&select=id,product,reviewer_name,rating,review_text,created_at,order_ref&order=created_at.asc','GET',null,true);
  if(!panel.isConnected)return;
  current.pending=pending;
  panel.innerHTML=pending.map((r,i)=>reviewLine(r,'<code>'+htmlEscape(r.order_ref||'No reference')+'</code><label><input id="checked-'+i+'" type="checkbox"> I checked the buyer, product and payment.</label><div class="inline-actions">'+['Approve','Reject','Delete'].map(a=>'<button class="btn '+(a==='Approve'?'primary':'border')+'" data-action="moderate" data-index="'+i+'" data-choice="'+a+'">'+a+'</button>').join('')+'</div>')).join('')||'<p>No pending reviews.</p>';
 }catch{panel.textContent='Unable to load pending reviews. Sign in again as an administrator on the academy homepage.'}
}
async function moderate(btn){
 if(current?.layout!=='staff'||$('#staff').hidden)return;
 const {choice,index}=btn.dataset,r=current.pending[index];
 if(!r||!['Approve','Reject','Delete'].includes(choice))return;
 if(choice==='Approve'&&(!$('#checked-'+index).checked||!r.order_ref)){notice('Check this order and its reference before approval.');return}
 if(choice==='Delete'&&!confirm('Delete this review permanently?'))return;
 const payload=choice==='Delete'?null:{status:choice==='Approve'?'approved':'rejected',moderated_at:new Date().toISOString()};
 if(choice==='Approve')payload.order_ref=null;
 const buttons=btn.closest('article').querySelectorAll('button');
 buttons.forEach(b=>b.disabled=true);
 try{
  const result=await shopApi('shop_reviews?status=eq.pending&id=eq.'+encodeURIComponent(r.id)+'&select=id',payload?'PATCH':'DELETE',payload,true,'return=representation');
  if(!Array.isArray(result)||result.length!==1)throw Error();
  loadPending();loadReviews();
 }catch{buttons.forEach(b=>b.disabled=false);notice('Update failed. Check your admin login and refresh.')}
}
actions.review=reviewForm;actions.retryreviews=loadReviews;actions.staff=showStaff;actions.moderate=moderate;
body.addEventListener('submit',e=>{if(e.target.id==='reviewForm')submitReview(e.target)});
staffView();loadReviews();
