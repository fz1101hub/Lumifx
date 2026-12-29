import '../../core/net/home_page_server.dart';
import '../common/app_text.dart';

// Televisions keep the browser they were sold with: these pages use only
// what one of ten years ago knows (no arrow functions, no `gap`, no
// `inset`, no `clamp`).

const _look = '''
*{box-sizing:border-box}
html,body{height:100%;margin:0;overflow:hidden}
body{font-family:sans-serif;background:#080c19;color:#f6f1e7}
.fill{position:absolute;top:0;left:0;width:100%;height:100%}
''';

/// Where the six digits shown on the phone are typed, with the arrows of a
/// remote control or its numbers.
String storyTvCodePage(AppLocalizations l10n, {required bool wrong}) {
  const escape = HomePageServer.escape;
  return '''<!doctype html>
<html lang="${escape(l10n.localeName)}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>LumiFX</title>
<style>
$_look
body{text-align:center;padding:9vh 6vw}
h1{font-size:28px;font-size:4.6vmin;margin:0 0 5vh}
p{color:#ffc3b0;font-size:22px;font-size:3.6vmin}
input{font:inherit;font-weight:bold;font-size:48px;font-size:11vmin;letter-spacing:.25em;text-indent:.25em;width:7em;max-width:100%;padding:2vmin;border-radius:3vmin;border:4px solid #3a4570;background:#141b33;color:inherit;text-align:center}
input:focus{border-color:#ffc96b;outline:0}
</style></head><body>
<h1>${escape(l10n.storyTvTypeCode)}</h1>
<input id="code" type="tel" inputmode="numeric" maxlength="6" autocomplete="off" autofocus aria-label="${escape(l10n.storyTvTypeCode)}">
${wrong ? '<p role="alert">${escape(l10n.storyTvWrongCode)}</p>' : ''}
<script>
var box=document.getElementById('code');
box.oninput=function(){var code=box.value.replace(/\\D/g,'');if(code.length===6)location.replace('/?c='+code);};
box.focus();
</script></body></html>''';
}

/// The story: its picture, slowly drawing nearer, the light of the lamps
/// at its foot, and the line being told.
String storyTvPage(AppLocalizations l10n, String code) {
  const escape = HomePageServer.escape;
  const js = HomePageServer.js;
  return '''<!doctype html>
<html lang="${escape(l10n.localeName)}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>LumiFX</title>
<style>
$_look
body{cursor:none}
.picture{height:84%;overflow:hidden;background-size:cover;background-position:center;opacity:0;-webkit-transition:opacity 1.2s;transition:opacity 1.2s}
.picture.on{opacity:1}
.near{-webkit-animation:near 40s ease-out both;animation:near 40s ease-out both}
@-webkit-keyframes near{to{-webkit-transform:scale(1.09)}}
@keyframes near{to{transform:scale(1.09)}}
#shade{background:-webkit-linear-gradient(top,rgba(8,12,25,0) 56%,rgba(8,12,25,.72) 74%,rgb(8,12,25) 84%);background:linear-gradient(to bottom,rgba(8,12,25,0) 56%,rgba(8,12,25,.72) 74%,rgb(8,12,25) 84%)}
#words{position:absolute;left:6%;right:6%;bottom:6%;text-align:center;text-shadow:0 2px 12px #080c19}
#line{font-size:30px;font-size:3.5vw;line-height:1.3;font-weight:bold}
#other{font-size:22px;font-size:2.6vw;line-height:1.35;color:#ffcb7d;margin-top:.3em}
#name{position:absolute;top:5%;left:6%;right:6%;font-size:20px;font-size:1.9vw;opacity:.75;text-shadow:0 1px 8px #080c19}
#lost{position:absolute;top:5%;right:6%;padding:10px 18px;border-radius:12px;background:#5a1f2a;font-size:20px;font-size:1.7vw;display:none}
@media (orientation:portrait){#line{font-size:6vw}#other{font-size:4.6vw}#name,#lost{font-size:4vw}}
@media (prefers-reduced-motion:reduce){.near{-webkit-animation:none;animation:none}}
</style></head><body>
<div class="fill picture" id="a"></div><div class="fill picture" id="b"></div>
<div class="fill" id="shade"></div>
<canvas class="fill" id="lamps" width="480" height="270"></canvas>
<div id="name"></div>
<div id="words" aria-live="polite"><div id="line"></div><div id="other"></div></div>
<div id="lost">${escape(l10n.quizPageLost)}</div>
<script>
(function(){
var code=${js(code)};
function el(id){return document.getElementById(id)}
var front=el('a'),back=el('b'),shown='',wanted='';
function picture(name){
  if(name===wanted)return;
  wanted=name;
  var url='/picture/'+encodeURIComponent(name)+'.png?c='+code,image=new Image();
  image.onload=function(){
    if(name!==wanted||name===shown)return;
    shown=name;
    var old=front;front=back;back=old;
    front.style.backgroundImage='url("'+url+'")';
    front.className='fill picture';
    front.offsetWidth;
    front.className='fill picture near on';
    back.className='fill picture near';
  };
  image.onerror=function(){if(name===wanted)wanted=shown};
  image.src=url;
}
function parse(hex){return [parseInt(hex.substr(1,2),16),parseInt(hex.substr(3,2),16),parseInt(hex.substr(5,2),16)]}
var lamps=[],goal=[],canvas=el('lamps'),pen=canvas.getContext('2d'),busy=false,last=0;
function draw(now){
  var i,k,moving=false,step=Math.min(1,(now-last)/140);last=now;
  pen.clearRect(0,0,480,270);
  for(i=0;i<goal.length;i++){
    lamps[i]=lamps[i]||[0,0,0];
    for(k=0;k<3;k++){lamps[i][k]+=(goal[i][k]-lamps[i][k])*step;if(Math.abs(goal[i][k]-lamps[i][k])>1)moving=true}
    var c=lamps[i],most=Math.max(c[0],c[1],c[2]);
    if(most<4)continue;
    var x=(i+.5)*480/goal.length,r=Math.max(90,Math.min(170,480/goal.length*1.3)),full=255/most;
    var rgb=Math.round(c[0]*full)+','+Math.round(c[1]*full)+','+Math.round(c[2]*full),light=pen.createRadialGradient(x,270,0,x,270,r);
    light.addColorStop(0,'rgba('+rgb+','+(.8*most/255)+')');
    light.addColorStop(.45,'rgba('+rgb+','+(.32*most/255)+')');
    light.addColorStop(1,'rgba('+rgb+',0)');
    pen.fillStyle=light;pen.fillRect(x-r,270-r,2*r,r);
  }
  busy=moving;
  if(moving)requestAnimationFrame(draw);
}
function tell(message){
  if(message.l){
    goal=[];for(var i=0;i<message.l.length;i++)goal.push(parse(message.l[i]));
    lamps.length=Math.min(lamps.length,goal.length);
    if(!busy){busy=true;last=(window.performance?performance.now():0);requestAnimationFrame(draw)}
    return;
  }
  picture(message.p);
  el('line').textContent=message.t||message.n;
  el('other').textContent=message.o;
  el('name').textContent=message.t?message.n:'';
  if(!message.n){goal=[];lamps=[];pen.clearRect(0,0,480,270)}
}
function connect(){
  var socket=new WebSocket('ws://'+location.host+'/live?c='+code);
  socket.onopen=function(){el('lost').style.display='none'};
  socket.onmessage=function(e){tell(JSON.parse(e.data))};
  socket.onclose=function(){el('lost').style.display='block';setTimeout(again,2000)};
}
function again(){
  var asked=new XMLHttpRequest();
  asked.open('GET','/?c='+code);
  asked.onload=function(){if(asked.status===403)location.reload();else connect()};
  asked.onerror=function(){setTimeout(again,2000)};
  asked.send();
}
connect();
})();
</script></body></html>''';
}
