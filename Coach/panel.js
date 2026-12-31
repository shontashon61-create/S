(()=>{
if(location.hostname!=='www.chess.com')return;
const send=x=>window.webkit.messageHandlers.hod.postMessage(x);
const host=document.createElement('div');host.style.cssText='all:initial;position:fixed;inset:0;pointer-events:none;z-index:2147483647';document.documentElement.append(host);
const root=host.attachShadow({mode:'closed'});
root.innerHTML=`<style>
*{box-sizing:border-box;font:500 16px -apple-system,system-ui;color:white}button,select,input{pointer-events:auto;accent-color:#91bf58}button{border:none;background:#41413f;border-radius:12px;min-height:44px;padding:8px 13px}#pawn{position:absolute;top:40%;right:0;background:#292929ed;border:1px solid #ffffff44;border-right:0;border-radius:8px 0 0 8px;box-shadow:0 1px 5px #0004;font:600 13px -apple-system,system-ui;font-variant-numeric:tabular-nums;min-height:31px;height:31px;min-width:47px;padding:0 7px;touch-action:none}#pawn:before{content:'';position:absolute;inset:-6px 0}#shade{position:absolute;inset:0;background:#0008;pointer-events:auto}section{position:absolute;bottom:0;left:50%;transform:translateX(-50%);width:min(100%,520px);border-radius:26px 26px 0 0;background:#262624f7;backdrop-filter:blur(20px);padding:12px 18px 22px;max-height:94%;overflow:auto}section:before{content:'';display:block;width:40px;height:5px;border-radius:8px;background:#626260;margin:0 auto 8px}header,label,footer{display:flex;align-items:center;justify-content:space-between;gap:8px}strong{font-size:23px;font-weight:700}small{color:#babbb6;font-size:14px}article{background:#ffffff10;border-radius:16px;margin:12px 0;padding:4px 14px}label{min-height:49px}label+label{border-top:1px solid #ffffff15}b{color:#a7d372}input[type=range]{width:44%;margin:0}#elo{width:100%;margin-bottom:13px}select{color:white;background:#50504d;border:0;border-radius:8px;padding:6px}input[type=checkbox]{appearance:none;border-radius:18px;background:#666;width:46px;height:28px;padding:3px}input:checked{background:#80aa4d}input[type=checkbox]:before{display:block;content:'';background:white;width:22px;height:22px;border-radius:50%}input:checked:before{transform:translateX(18px)}#go{background:#80a94c;width:100%;font-weight:700;margin-bottom:10px}footer button{flex:1;font-size:14px}svg{position:absolute;pointer-events:none}
</style><svg viewBox="0 0 800 800"></svg><button id="pawn" aria-label="Подсказки">•••</button><div id="shade" hidden><section><header><strong>Помощник</strong><button id="close">✕</button></header><small id="status">Шахматы</small>
<article><label>Сила подсказок<b id="rating"></b></label><input id="elo" type="range" min="100" max="1000" step="100"></article>
<article><label>Во весь экран<input type="checkbox" id="layout" checked></label><label>Мой цвет<select id="side"><option value="0">Авто</option><option value="1">Белые</option><option value="-1">Чёрные</option></select></label><label>Стрелки<select id="count"><option>1</option><option>2</option><option>3</option></select></label><label>Толщина<select id="width"><option value="7">Тонкие</option><option value="13">Средние</option><option value="20">Толстые</option></select></label><label>Непрозрачность<input id="alpha" type="range" min="20" max="100"></label></article>
<article><label>Неидеальные ходы<input type="checkbox" id="soft"></label><label>Подписи ходов<input type="checkbox" id="labels"></label><label>Оценка<select id="unit"><option value="0">Проценты</option><option value="1">Пешки</option></select></label><label>Цвет по оценке<input type="checkbox" id="color"></label></article><small style="display:block;margin:10px 0">Проценты — ориентир по оценке движка, без учёта рейтинга и времени.</small>
<button id="go"></button><footer><button id="online">Онлайн</button><button id="home">Боты</button><button id="remove">Убрать до выхода</button></footer></section></div>`;
const $=id=>root.getElementById(id),pawn=$('pawn'),shade=$('shade'),svg=root.querySelector('svg');
let active=true,prev='',id=0,moves=[],flip=false,timer,drag;
const settings={side:0,elo:700,count:1,width:13,alpha:80,soft:true,labels:true,color:false,unit:0,version:11};
try{const old=JSON.parse(localStorage.hodPrefs||'{}');Object.assign(settings,old);if(old.version!==11)Object.assign(settings,{version:11,labels:true,color:false,unit:0});active=sessionStorage.hodPaused!=='1'}catch{}
let shifted=false;
function refresh(){pawn.textContent=active?'•••':'Ⅱ';$('rating').textContent='≈ '+settings.elo+' Эло';$('go').textContent=active?'Пауза':'Включить подсказки';prev='';moves=[];id++;svg.replaceChildren()}
for(const key of ['side','elo','count','width','alpha','unit','soft','labels','color']){
 const el=$(key),prop=el.type==='checkbox'?'checked':'value';el[prop]=settings[key];el.oninput=()=>{settings[key]=+el[prop];refresh();try{localStorage.hodPrefs=JSON.stringify(settings)}catch{}};
}
pawn.onpointerdown=e=>{drag=[e.clientX,e.clientY,pawn.offsetLeft,pawn.offsetTop];pawn.setPointerCapture(e.pointerId)};
pawn.onpointermove=e=>{if(!drag)return;let dy=e.clientY-drag[1];if(Math.abs(dy)>4){shifted=true;pawn.style.top=Math.max(6,Math.min(innerHeight-38,drag[3]+dy))+'px'}};
pawn.onclick=e=>{if(e.detail===0)shade.hidden=false};
pawn.onpointerup=e=>{if(drag&&Math.hypot(e.clientX-drag[0],e.clientY-drag[1])<7)shade.hidden=false;drag=null};
pawn.onpointercancel=()=>drag=null;
$('close').onclick=()=>shade.hidden=true;shade.onclick=e=>{if(e.target===shade)shade.hidden=true};
$('online').onclick=()=>{location.assign('/play/online')};
$('home').onclick=()=>send({op:'home'});
$('go').onclick=()=>{active=!active;refresh();shade.hidden=true;try{sessionStorage.hodPaused=active?'0':'1'}catch{}};
window.hodHide=()=>{clearInterval(timer);restore();style.remove();host.remove()};
$('remove').onclick=()=>{send({op:'hide'});window.hodHide()};
function metric(s){
 if(Math.abs(s)>25000)return s>0?'М1':'−М1';
 if(+settings.unit)return (s>0?'+':'')+(s/100).toFixed(1);
 return Math.max(1,Math.min(99,Math.round(100/(1+Math.exp(-s/275)))))+'%';
}
function draw(){
 pawn.textContent=moves.length?metric(moves[0][2]):'…';
 svg.replaceChildren();
 const pt=i=>{if(flip)i=63-i;return [50+100*(i%8),750-100*Math.floor(i/8)]};
 function elem(tag,attrs){const n=document.createElementNS('http://www.w3.org/2000/svg',tag);for(const k in attrs)n.setAttribute(k,attrs[k]);svg.append(n);return n}
 moves.slice(0,settings.count).reverse().forEach(([a,b,s,h],i,all)=>{
 const [x,y]=pt(a),[u,v]=pt(b),d=Math.hypot(u-x,v-y),main=i===all.length-1;
 const w=+settings.width*(main?1.32:.88),c=settings.color?(s<-100?'#ff805d':s<0?'#ffd43b':'#44cd76'):'#ffda30';
 elem('path',{d:`M0 ${-w/2} H${d-43} V-23 L${d-4} 0 L${d-43} 23 V${w/2} H0Z`,transform:`translate(${x} ${y}) rotate(${Math.atan2(v-y,u-x)*180/Math.PI})`,fill:c,stroke:settings.color?'#26251c88':'#bf9103','stroke-width':2.6,'stroke-linejoin':'round',opacity:settings.alpha/100*(main?1:.64)});
 if(settings.labels){
 const value=metric(s),width=Math.max(70,value.length*15+14),cx=Math.max(width/2+2,Math.min(798-width/2-2,u));
 elem('rect',{x:cx-width/2,y:v-18,width,height:36,rx:6,fill:'#242522',opacity:.81});
 elem('text',{x:cx,y:v+10,'text-anchor':'middle',style:'font:600 27px -apple-system,system-ui;fill:white'}).textContent=value;
 }
 });
}
window.hodResult=([token,status,data])=>{if(token!==id||!active)return;moves=data;const sq=n=>'abcdefgh'[n%8]+(1+Math.floor(n/8));
 const side=(+settings.side||(flip?-1:1))===1?'Белые':'Чёрные';
 $('status').textContent=side+' · '+(data.length?sq(data[0][0])+' → '+sq(data[0][1])+' · '+data[0][3]:status);draw()};
const scene=document.createElement('div');
scene.hidden=true;root.prepend(scene);
scene.innerHTML=`<style>
#north,#south{position:absolute;left:0;right:0;background:#152e25;pointer-events:auto;overflow:hidden}
#north{top:0;background:radial-gradient(ellipse at 50% 130%,#214534 0 42%,#183829 43% 63%,#152e25 64%)}
#south{bottom:0;display:flex;flex-direction:column;justify-content:space-between}
#north nav{display:grid;grid-template-columns:52px 1fr 52px;align-items:center;text-align:center;padding:5px 8px}
#north strong{font:700 19px -apple-system,system-ui;letter-spacing:-.7px}
#north em{color:#91bb59;font:24px Georgia;vertical-align:middle}
#north button,#south button{display:flex;align-items:center;justify-content:center;flex-direction:column;background:none;color:#aec1b6;gap:6px;padding:3px 0;font-size:12px}
#north button{font-size:27px}
#north aside{position:absolute;bottom:13px;left:4%;right:4%;display:flex;gap:14px;align-items:center}
#face{width:clamp(43px,14vw,76px);aspect-ratio:1;object-fit:contain;display:grid;place-items:center;font:42px Georgia;color:#aad18a}
#face img{width:100%;height:100%;object-fit:contain}
#bubble{position:relative;background:#fafbf9;color:#292d2a;border-radius:12px;padding:13px 15px;flex:1;min-width:0;font:500 15px -apple-system,system-ui}
#bubble:before{content:'';position:absolute;top:50%;left:-9px;border-width:7px 10px 7px 0;border-style:solid;border-color:transparent #fafbf9 transparent transparent}
#line{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden;font:inherit;color:inherit}
#south footer{display:grid;grid-template-columns:repeat(4,1fr);padding:0 6px clamp(8px,4vh,46px);gap:0}
#south svg{position:static;width:25px;height:25px;stroke:#aabdb1;fill:none;stroke-width:2.1;stroke-linecap:round;stroke-linejoin:round}
#south button:active,#north button:active{background:#ffffff16}
#clocks{display:flex;justify-content:space-between;padding:9px 16px}
#clocks span{font:600 16px ui-monospace,monospace;color:#e5eee7}
@media(max-height:700px){#north aside{bottom:5px}#bubble{padding:7px 12px}#face{width:40px}#south footer{padding-bottom:6px}}
</style>
<div id="north"><nav><button id="leave" aria-label="Вернуться к сайту">←</button><strong><em>♟</em> Chess.com</strong></nav><aside><div id="face">♞</div><div id="bubble"><span id="line"></span></div></aside></div>
<div id="south"><div id="clocks"><span></span><span></span></div><footer></footer></div>`;
const iconPaths=['M4 5h16M4 12h16M4 19h16','M5 22V3m0 1c6-5 8 4 15 0v11c-7 4-9-5-15 0','M9 18h6M10 21h4M9 15C9 12 6 12 6 8a6 6 0 1 1 12 0c0 4-3 4-3 7Z','M9 5 3 11l6 6M4 11h8q9 0 9 9'];
['Настройки','Сдаться','Подсказка','Отменить'].forEach((name,i)=>{
 const btn=document.createElement('button');
 btn.innerHTML='<svg viewBox="0 0 24 24"><path d="'+iconPaths[i]+'"/></svg>'+name;
 $('south').querySelector('footer').append(btn);
 btn.onclick=()=>{
 if(!i){shade.hidden=false;return}
 if(i===2){if(!active)$('go').click();if(moves.length)draw();else{refresh();update()}return}
 const match=i===1?/^(resign|сдаться)$/i:/^(undo|take back|отменить|отменить ход|вернуть ход)$/i;
 const action=[...document.querySelectorAll('button,[role=button]')].find(e=>e.getClientRects().length&&!e.disabled&&[e.title,e.getAttribute('aria-label'),e.textContent].some(v=>v&&match.test(v.trim())));
 if(!action){leave();return}
 if(i===1){leave();action.scrollIntoView({block:'center'});action.focus();return}
 action.click();
 };
});
const style=document.createElement('style');document.head.append(style);
style.textContent='html[data-hod-view],html[data-hod-view] body{overflow:hidden!important;background:#152e25!important} [data-hod-parent]{transform:none!important;contain:none!important;overflow:visible!important;filter:none!important;perspective:none!important;isolation:auto!important;z-index:auto!important} [data-hod-board]{position:fixed!important;inset:auto!important;top:var(--hod-top)!important;left:0!important;width:100vw!important;height:100vw!important;max-width:none!important;max-height:none!important;margin:0!important;transform:none!important;z-index:2147483640!important;border-radius:0!important}';
let target=null,siteMode=false,lastURL='',avatar='';
function restore(){
 if(!target)return;
 target.removeAttribute('data-hod-board');
 document.querySelectorAll('[data-hod-parent]').forEach(n=>n.removeAttribute('data-hod-parent'));
 document.documentElement.removeAttribute('data-hod-view');
 document.documentElement.style.removeProperty('--hod-top');scene.hidden=true;target=null;
}
function leave(){siteMode=true;restore();$('layout').checked=false;refresh()}
$('leave').onclick=leave;
$('layout').onchange=()=>{siteMode=!$('layout').checked;shade.hidden=true;refresh();update()};
const visible=sel=>[...document.querySelectorAll(sel)].find(n=>n.getClientRects().length);
function arrange(board){
 if(lastURL!==location.pathname){lastURL=location.pathname;siteMode=false;$('layout').checked=true}
 const bot=/^\/play\/(computer|bots)/.test(location.pathname);
 const clockList=[...document.querySelectorAll('.clock-time-monospace,.clock-time,[data-cy="clock-time"]')].filter(e=>e.getClientRects().length);
 const opponent=visible('.player-top .user-username-component,.player-top .user-tagline-username,.player-top [class*="username"],[data-cy="player-top"] [class*="username"],[class*="bot-name"]');
 const dialog=visible('[role="dialog"],dialog[open],.modal-content,.game-over-modal,[class*="game-over-modal"],[aria-modal="true"]');
 if(!board||siteMode||dialog||innerWidth>720||innerHeight-innerWidth<215||(!bot&&clockList.length<2)||(bot&&!opponent&&!visible('button[aria-label*="сдаться" i],button[aria-label*="resign" i],[class*="resign"],.player-top'))){restore();return}
 if(target!==board){
 restore();target=board;document.documentElement.setAttribute('data-hod-view','');
 for(let n=board.parentElement;n&&n!==document.documentElement;n=n.parentElement)n.setAttribute('data-hod-parent','');
 board.setAttribute('data-hod-board','');scene.hidden=false;
 }
 const y=Math.round((innerHeight-innerWidth)*.58);
 document.documentElement.style.setProperty('--hod-top',y+'px');
 const rect=board.getBoundingClientRect();
 if(Math.abs(rect.top-y)>4||Math.abs(rect.width-innerWidth)>4){restore();return}
 $('north').style.height=y+'px';$('south').style.top=(y+innerWidth)+'px';
 const msg=bot&&visible('[class*="bot-speech"],[class*="bot-message"],[class*="speech-bubble"]');
 const text=msg?.textContent.trim()||opponent?.textContent.trim()||(bot?'Партия с ботом':'Партия онлайн');
 $('line').textContent=text.slice(0,120);
 const pic=visible('.player-top img,[class*="bot-avatar"] img,img[class*="bot-avatar"]');
 const url=pic?.currentSrc||pic?.src||'';
 if(url!==avatar){avatar=url;$('face').textContent='♞';if(url.startsWith('https://')){let img=new Image();img.src=url;img.onerror=()=>{$('face').textContent='♞'};$('face').replaceChildren(img)}}
 [...$('clocks').children].forEach((e,i)=>e.textContent=clockList[i]?.textContent.trim()||'');
}

function update(){
 const ok=/^\/(?:play\/(?:computer|bots|online)|game\/live|live)(?:\/|$)/.test(location.pathname);
 const board=ok&&[...document.querySelectorAll('wc-chess-board,chess-board,.board')].filter(b=>b.clientWidth>180).sort((a,b)=>b.clientWidth-a.clientWidth)[0];
 arrange(board);
 if(!active||!board){if(prev)refresh();$('status').textContent=!active?'На паузе':'Открой партию';return}
 const box=board.getBoundingClientRect();if(!shifted)pawn.style.top=Math.max(6,Math.min(innerHeight-38,box.top+box.height*.325-15))+"px";Object.assign(svg.style,{left:box.left+'px',top:box.top+'px',width:box.width+'px',height:box.height+'px'});
 let votes=0;let cells=Array(64).fill(1),total=0;
 for(const p of (board.querySelector('.piece')?board:board.shadowRoot||board).querySelectorAll('.piece')){
 let m=String(p.className).match(/square-([1-8])([1-8])/),color=String(p.className).match(/\b([wb])[prnbqk]\b/);if(!m||!color)continue;
 const r=p.getBoundingClientRect();
 if(box.width&&r.width){
 const dx=(r.left+r.width/2-box.left)*8/box.width,dy=(r.top+r.height/2-box.top)*8/box.height;
 const file=+m[1]-.5,rank=+m[2]-.5;
 if(Math.hypot(dx-file,dy-8+rank)<.38)votes++;
 if(Math.hypot(dx-8+file,dy-rank)<.38)votes--;
 }
 cells[+m[1]-1+8*(m[2]-1)]=color[1]==='w'?2:0;total++;
 }
 if(total<2){if(prev)refresh();$('status').textContent='Фигуры не найдены';return}
 flip=votes?votes<0:!!board.closest('.flipped')||board.getAttribute('orientation')==='black';
 const key=location.pathname+cells.join('')+flip;if(key===prev)return;
 prev=key;pawn.textContent='…';svg.replaceChildren();moves=[];send({id:++id,board:cells.join(''),turn:+settings.side||(flip?-1:1),elo:+settings.elo,soft:+settings.soft});
}
refresh();timer=setInterval(update,220);send({op:'init'});
})();

