import '../../core/net/home_page_server.dart';
import 'quiz_phones.dart';

/// The page a player opens: their name, then one large button. What it
/// shows is decided by the phone that runs the quiz ([QuizView]).
String quizPhonePage(String code, QuizPageText text) {
  const escape = HomePageServer.escape;
  const js = HomePageServer.js;
  return '''<!doctype html>
<html lang="${escape(text.language)}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="theme-color" content="#080c19">
<title>${escape(text.title)}</title>
<style>
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
html,body{height:100%}
body{margin:0;font-family:system-ui,sans-serif;background:#080c19;color:#f6f1e7;-webkit-user-select:none;user-select:none;touch-action:manipulation}
main{min-height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:28px;padding:24px;text-align:center}
[hidden]{display:none!important}
h1{font-size:1.5rem;margin:0}
input{font:inherit;font-size:1.5rem;width:min(320px,100%);padding:16px;border-radius:18px;border:2px solid #3a4570;background:#141b33;color:inherit;text-align:center;-webkit-user-select:text;user-select:text}
input:focus{outline:3px solid #ffc96b}
#go{font:inherit;font-weight:700;font-size:1.25rem;border:0;border-radius:18px;padding:16px 40px;min-height:56px;background:#ffc96b;color:#1d1300}
#top{font-size:1.45rem;font-weight:600;line-height:1.3;min-height:2.6em;display:flex;align-items:center}
#big{--c:#5b6bd8;position:relative;isolation:isolate;font:inherit;font-weight:800;font-size:clamp(1.3rem,7vmin,2.6rem);line-height:1.2;width:min(76vmin,440px);height:min(76vmin,440px);border-radius:50%;border:0;padding:12%;color:#f6f1e7;background:none;transition:transform .08s;overflow-wrap:anywhere}
#big::before{content:"";position:absolute;inset:0;z-index:-1;border-radius:50%;background:var(--c);opacity:.28;transition:opacity .15s,box-shadow .2s}
#big.on::before,#big.turn::before{opacity:1}
#big.on::before{box-shadow:0 0 70px -6px var(--c)}
#big.turn::before{box-shadow:0 0 0 10px #fff,0 0 110px 14px var(--c)}
#big.on,#big.turn{color:#fff}
#big.dark{color:#1a1200}
#big.on:active{transform:scale(.95)}
@media (orientation:landscape) and (max-height:560px){main{gap:14px;padding:12px 24px}#top{min-height:0;font-size:1.2rem}#big{width:58vmin;height:58vmin;padding:6%}ol{grid-template-columns:1fr 1fr;width:min(640px,100%)}}
#me{display:flex;align-items:center;gap:10px;font-weight:600}
i{width:18px;height:18px;border-radius:50%;flex:none}
ol{list-style:none;margin:0;padding:0;width:min(420px,100%);display:grid;gap:8px}
li{display:flex;align-items:center;gap:12px;padding:12px 16px;border-radius:14px;background:#141b33;font-size:1.15rem;text-align:start}
li b{margin-inline-start:auto}
li:first-child{background:#3a2c10}
#lost{position:fixed;inset:auto 16px 16px;padding:14px;border-radius:14px;background:#5a1f2a}
@media (prefers-reduced-motion:reduce){#big,#big::before{transition:none}}
</style></head><body>
<main id="join"><h1>${escape(text.title)}</h1>
<input id="name" maxlength="${QuizPhones.maxName}" autocomplete="given-name" enterkeyhint="go" aria-label="${escape(text.name)}" placeholder="${escape(text.name)}">
<button id="go">${escape(text.join)}</button></main>
<main id="play" hidden><div id="top"></div>
<button id="big" disabled></button>
<ol id="scores" hidden></ol>
<div id="me"><i></i><span></span></div></main>
<div id="lost" role="status" hidden></div>
<div id="say" aria-live="assertive" style="position:absolute;width:1px;height:1px;overflow:hidden"></div>
<script>
"use strict";
const code=${js(code)},FULL=${js(text.full)},LOST=${js(text.lost)};
const \$=id=>document.getElementById(id);
const store={get(k){try{return localStorage.getItem(k)}catch(e){return null}},set(k,v){try{localStorage.setItem(k,v)}catch(e){}}};
// This phone's place in this game, also after a reload.
let key=store.get("lumifx-quiz-"+code);
if(!key){key=Array.from({length:4},()=>Math.random().toString(36).slice(2,10)).join("");store.set("lumifx-quiz-"+code,key);}
let ws=null,joined=false,turn=false,tries=0,sound=null;
const note=text=>{\$("lost").textContent=text;\$("lost").hidden=!text;};
function connect(){
  ws=new WebSocket("ws://"+location.host+"/play?c="+encodeURIComponent(code));
  const mine=ws;
  ws.onopen=()=>{tries=0;note("");ws.send(JSON.stringify({t:"join",key,name:\$("name").value}));};
  ws.onmessage=e=>{if(mine!==ws)return;const m=JSON.parse(e.data);
    if(m.t==="ping")ws.send('{"t":"pong"}');
    else if(m.t==="show")show(m);
    else if(m.t==="full"){leave();note(FULL);}
    else if(m.t==="gone"){leave();}};
  ws.onclose=()=>{if(mine!==ws||!joined)return;note(LOST);\$("big").disabled=true;
    \$("big").className=\$("big").className.replace("on","");
    setTimeout(()=>{if(mine===ws&&joined)connect();},Math.min(4000,400*2**tries++));};
}
function leave(){joined=false;const old=ws;ws=null;if(old)old.close();\$("join").hidden=false;\$("play").hidden=true;}
function join(){
  joined=true;store.set("lumifx-name",\$("name").value);
  // Sound may start only from a tap.
  try{sound=sound||new (window.AudioContext||window.webkitAudioContext)();sound.resume();}catch(e){}
  document.activeElement.blur();connect();
}
function ding(){try{if(!sound)return;[660,880].forEach((f,i)=>{const o=sound.createOscillator(),g=sound.createGain(),t=sound.currentTime+i*.12;o.frequency.value=f;g.gain.setValueAtTime(.25,t);g.gain.exponentialRampToValueAtTime(.001,t+.35);o.connect(g).connect(sound.destination);o.start(t);o.stop(t+.36);});}catch(e){}}
const isLight=h=>{const n=parseInt(h.slice(1),16);return .299*(n>>16)+.587*(n>>8&255)+.114*(n&255)>150;};
function show(m){
  \$("join").hidden=true;\$("play").hidden=false;note("");
  \$("top").textContent=m.top;
  const big=\$("big");big.textContent=m.big;big.style.setProperty("--c",m.color);
  big.className=(m.turn?"turn ":m.buzz?"on ":"")+(isLight(m.color)&&(m.turn||m.buzz)?"dark":"");
  big.disabled=!m.buzz;
  \$("me").firstChild.style.background=m.color;\$("me").lastChild.textContent=m.me;
  const list=\$("scores");list.hidden=!m.scores.length;big.hidden=!!m.scores.length;list.textContent="";
  for(const s of m.scores){const li=document.createElement("li"),i=document.createElement("i"),n=document.createElement("span"),b=document.createElement("b");i.style.background=s.c;n.textContent=s.n;b.textContent=s.s;li.append(i,n,b);list.append(li);}
  if(m.scores.length)\$("top").textContent=m.big;
  \$("say").textContent=m.big;
  if(m.turn&&!turn){if(navigator.vibrate)navigator.vibrate([90,50,90]);ding();}
  turn=m.turn;
}
function buzz(e){e.preventDefault();const big=\$("big");if(big.disabled||!ws||ws.readyState!==1)return;ws.send('{"t":"buzz"}');big.disabled=true;if(navigator.vibrate)navigator.vibrate(40);}
\$("big").addEventListener("pointerdown",buzz);
// A keyboard or a screen reader sends only this.
\$("big").addEventListener("click",buzz);
\$("go").onclick=join;
\$("name").value=store.get("lumifx-name")||"";
\$("name").onkeydown=e=>{if(e.key==="Enter")join();};
document.addEventListener("visibilitychange",()=>{if(!document.hidden&&joined&&(!ws||ws.readyState>1))connect();});
</script></body></html>''';
}
