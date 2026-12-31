(()=>{
if(location.hostname!=='www.chess.com')return;
const send=x=>window.webkit.messageHandlers.hod.postMessage(x);
const host=document.createElement('div');host.style.cssText='all:initial;position:fixed;inset:0;pointer-events:none;z-index:2147483647';document.documentElement.append(host);
const root=host.attachShadow({mode:'closed'});
root.innerHTML=`<style>
*{box-sizing:border-box;font:500 16px -apple-system,system-ui;color:white}button,select,input{pointer-events:auto;accent-color:#91bf58}button{border:none;background:#41413f;border-radius:12px;min-height:44px;padding:8px 13px}#pawn{position:absolute;top:17%;right:9px;background:#232322e8;border:1px solid #ffffff66;font-size:28px;width:46px;height:46px;padding:0;touch-action:none}#shade{position:absolute;inset:0;background:#0008;pointer-events:auto}section{position:absolute;bottom:0;left:50%;transform:translateX(-50%);width:min(100%,520px);border-radius:26px 26px 0 0;background:#262624f7;backdrop-filter:blur(20px);padding:12px 18px 22px;max-height:94%;overflow:auto}section:before{content:'';display:block;width:40px;height:5px;border-radius:8px;background:#626260;margin:0 auto 8px}header,label,footer{display:flex;align-items:center;justify-content:space-between;gap:8px}strong{font-size:23px;font-weight:700}small{color:#babbb6;font-size:14px}article{background:#ffffff10;border-radius:16px;margin:12px 0;padding:4px 14px}label{min-height:49px}label+label{border-top:1px solid #ffffff15}b{color:#a7d372}input[type=range]{width:44%;margin:0}#elo{width:100%;margin-bottom:13px}select{color:white;background:#50504d;border:0;border-radius:8px;padding:6px}input[type=checkbox]{appearance:none;border-radius:18px;background:#666;width:46px;height:28px;padding:3px}input:checked{background:#80aa4d}input[type=checkbox]:before{display:block;content:'';background:white;width:22px;height:22px;border-radius:50%}input:checked:before{transform:translateX(18px)}#go{background:#80a94c;width:100%;font-weight:700;margin-bottom:10px}footer button{flex:1;font-size:14px}svg{position:absolute;pointer-events:none}
</style><svg viewBox="0 0 800 800"></svg><button id="pawn" aria-label="Подсказки">♟</button><div id="shade" hidden><section><header><strong>Помощник</strong><button id="close">✕</button></header><small id="status">Шахматы</small>
<article><label>Сила подсказок<b id="rating"></b></label><input id="elo" type="range" min="100" max="1000" step="100"></article>
<article><label>Мой цвет<select id="side"><option value="0">Авто</option><option value="1">Белые</option><option value="-1">Чёрные</option></select></label><label>Стрелки<select id="count"><option>1</option><option>2</option><option>3</option></select></label><label>Толщина<select id="width"><option value="7">Тонкие</option><option value="13">Средние</option><option value="20">Толстые</option></select></label><label>Непрозрачность<input id="alpha" type="range" min="20" max="100"></label></article>
<article><label>Неидеальные ходы<input type="checkbox" id="soft"></label><label>Оценка в пешках<input type="checkbox" id="labels"></label><label>Цвет по оценке<input type="checkbox" id="color"></label></article>
<button id="go"></button><footer><button id="online">Онлайн</button><button id="home">Боты</button><button id="remove">Убрать до выхода</button></footer></section></div>`;
const $=id=>root.getElementById(id),pawn=$('pawn'),shade=$('shade'),svg=root.querySelector('svg');
let active=true,prev='',id=0,moves=[],flip=false,timer,drag;
const settings={side:0,elo:700,count:1,width:13,alpha:80,soft:true,labels:false,color:true};
try{Object.assign(settings,JSON.parse(localStorage.hodPrefs||'{}'));active=sessionStorage.hodPaused!=='1'}catch{}
function refresh(){$('rating').textContent='≈ '+settings.elo+' Эло';$('go').textContent=active?'Пауза':'Включить подсказки';prev='';moves=[];id++;svg.replaceChildren()}
for(const key of ['side','elo','count','width','alpha','soft','labels','color']){
 const el=$(key),prop=el.type==='checkbox'?'checked':'value';el[prop]=settings[key];el.oninput=()=>{settings[key]=+el[prop];refresh();try{localStorage.hodPrefs=JSON.stringify(settings)}catch{}};
}
pawn.onpointerdown=e=>{drag=[e.clientX,e.clientY,pawn.offsetLeft,pawn.offsetTop];pawn.setPointerCapture(e.pointerId)};
pawn.onpointermove=e=>{if(!drag)return;let [x,y,a,b]=drag;pawn.style.left=Math.max(0,Math.min(innerWidth-46,a+e.clientX-x))+'px';pawn.style.top=Math.max(0,Math.min(innerHeight-46,b+e.clientY-y))+'px'};
pawn.onpointerup=e=>{if(drag&&Math.hypot(e.clientX-drag[0],e.clientY-drag[1])<7)shade.hidden=false;drag=null};
pawn.onpointercancel=()=>drag=null;
$('close').onclick=()=>shade.hidden=true;shade.onclick=e=>{if(e.target===shade)shade.hidden=true};
$('online').onclick=()=>{location.assign('/play/online')};
$('home').onclick=()=>send({op:'home'});
$('go').onclick=()=>{active=!active;refresh();shade.hidden=true;try{sessionStorage.hodPaused=active?'0':'1'}catch{}};
window.hodHide=()=>{clearInterval(timer);host.remove()};
$('remove').onclick=()=>{send({op:'hide'});window.hodHide()};
function draw(){
 svg.replaceChildren();
 const pt=i=>{if(flip)i=63-i;return [50+100*(i%8),750-100*Math.floor(i/8)]};
 function elem(tag,attrs){const n=document.createElementNS('http://www.w3.org/2000/svg',tag);for(const k in attrs)n.setAttribute(k,attrs[k]);svg.append(n);return n}
 moves.slice(0,settings.count).reverse().forEach(([a,b,s,h],i,all)=>{
 const [x,y]=pt(a),[u,v]=pt(b),d=Math.hypot(u-x,v-y),w=+settings.width*(i===all.length-1?1:.6),c=settings.color?(s<-100?'#ff805d':s<0?'#ffc64b':'#44cd76'):'#51b5ff';
 elem('path',{d:`M0 ${-w/2} H${d-30} V-23 L${d} 0 L${d-30} 23 V${w/2} H0Z`,transform:`translate(${x} ${y}) rotate(${Math.atan2(v-y,u-x)*180/Math.PI})`,fill:c,opacity:settings.alpha/100*(i===all.length-1?1:.6)});
 if(settings.labels&&h!==undefined)elem('text',{x:u,y:v-20,'text-anchor':'middle',style:'font:bold 23px system-ui;paint-order:stroke;stroke:#222;stroke-width:4;fill:white'}).textContent=Math.abs(s)>25000?"Мат":(s>0?"+":"")+(s/100).toFixed(1);
 });
}
window.hodResult=([token,status,data])=>{if(token!==id||!active)return;moves=data;const sq=n=>'abcdefgh'[n%8]+(1+Math.floor(n/8));
 const side=(+settings.side||(flip?-1:1))===1?'Белые':'Чёрные';
 $('status').textContent=side+' · '+(data.length?sq(data[0][0])+' → '+sq(data[0][1])+' · '+data[0][3]:status);draw()};
function update(){
 const ok=/^\/(?:play\/(?:computer|bots|online)|game\/live|live)(?:\/|$)/.test(location.pathname);
 const board=ok&&[...document.querySelectorAll('wc-chess-board,chess-board,.board')].filter(b=>b.clientWidth>180).sort((a,b)=>b.clientWidth-a.clientWidth)[0];
 if(!active||!board){if(prev)refresh();$('status').textContent=!active?'На паузе':'Открой партию';return}
 const box=board.getBoundingClientRect();Object.assign(svg.style,{left:box.left+'px',top:box.top+'px',width:box.width+'px',height:box.height+'px'});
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
 prev=key;svg.replaceChildren();moves=[];send({id:++id,board:cells.join(''),turn:+settings.side||(flip?-1:1),elo:+settings.elo,soft:+settings.soft});
}
refresh();timer=setInterval(update,220);send({op:'init'});
})();
