/* Ooze Syndicate 2.0 - compact native room chat (Alpha 11 chat-ui.js): reading never opens the keyboard; composing is explicit. Messages carry the sender's player id ("pid", which marks your own) and the host-assigned seat label ("who"), rendered as text. The game draws its own CHAT button (lobby, under PAUSE) and calls OozeChat.show(); the DOM toggle stays hidden. */
(()=>{
 let last='',local='',pending='',unread=0,seen=0,panel,log,input,status,form,write;
 const mine=m=>m.pid!==undefined?String(m.pid)===local:m.seat===local;   // "You" by player id: seats repack when someone leaves
 const style=document.createElement('style');style.textContent=`
 #ooze-chat-toggle{position:fixed;z-index:650;right:max(10px,env(safe-area-inset-right));bottom:max(78px,env(safe-area-inset-bottom));min-width:80px;min-height:44px;background:#071e2bea;color:#8cffff;border:1px solid #1ee4ed;font:700 16px system-ui;touch-action:manipulation}
 #ooze-chat{position:fixed;z-index:1250;right:max(8px,env(safe-area-inset-right));top:max(8px,env(safe-area-inset-top));width:min(350px,94vw);height:190px;max-height:calc(100dvh - 16px);box-sizing:border-box;background:#04121bf2;color:#edffff;border:1px solid #16dbe8;display:flex;flex-direction:column;font:14px system-ui;touch-action:auto}
 #ooze-chat header{display:flex;align-items:center;justify-content:space-between;padding:2px 8px;font-weight:bold;gap:8px}
 #ooze-chat button{min-height:44px;padding:6px 12px;background:#16dbe8;color:#001820;border:0;font:700 14px system-ui;touch-action:manipulation}
 #ooze-chat-log{overflow-y:auto;overscroll-behavior:contain;touch-action:pan-y;flex:1;padding:0 8px;min-height:0}
 #ooze-chat-log p{margin:5px 0;white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.3}
 #ooze-chat-log strong{color:#70e9ef;font-size:12px;margin-right:6px}
 #ooze-chat form{display:flex;gap:5px;padding:5px}#ooze-chat form[hidden]{display:none}
 #ooze-chat input{min-width:0;flex:1;font:16px system-ui;padding:7px;background:#0d2632;color:white;border:1px solid #648b9d;user-select:text;-webkit-user-select:text;touch-action:auto}
 #ooze-chat-status{font-size:11px;padding:3px 8px;color:#bed0d5}
 #ooze-chat.composing #ooze-chat-status{display:none}#ooze-chat header,#ooze-chat form{flex-shrink:0}#ooze-chat .chat-actions{display:flex;justify-content:space-between;gap:8px;padding:3px 8px}
 #ooze-chat.i5{right:auto;max-height:none;height:auto;background:none;border:0;display:block;color:#f2e6d0;font:calc(39*var(--u)) OozeBody,system-ui;filter:drop-shadow(0 2px 6px #000a)}
 #ooze-chat.i5 .skin{position:absolute;inset:0;pointer-events:none;box-sizing:border-box;border-style:solid}
 #ooze-chat.i5 header{position:static;padding:0}#ooze-chat.i5 h2{position:absolute;margin:0;left:calc(71*var(--u));top:calc(15*var(--u));width:calc(390*var(--u));height:calc(88*var(--u));display:grid;place-items:center;font:calc(54*var(--u)) OozeHead,system-ui}
 #ooze-chat.i5 button{position:absolute;box-sizing:border-box;min-height:0;padding:0;background:none;color:#f2e6d0;border:0 solid;font:calc(42*var(--u)) OozeHead,system-ui}#ooze-chat.i5 button:active{filter:brightness(.7)}
 #ooze-chat.i5 .exit{left:calc(693*var(--u));top:calc(69*var(--u));width:calc(132*var(--u));height:calc(132*var(--u));background-size:100% 100%;font-size:0}
 #ooze-chat.i5 .exit::before,#ooze-chat.i5 .exit::after{content:"";position:absolute;left:28%;right:28%;top:calc(50% - 3.5*var(--u));height:calc(7*var(--u));background:#f2e6d0;transform:rotate(45deg)}#ooze-chat.i5 .exit::after{transform:rotate(-45deg)}
 #ooze-chat.i5 #ooze-chat-log{position:absolute;left:calc(42*var(--u));top:calc(134*var(--u));width:calc(640*var(--u));height:calc(222*var(--u));padding:0;scrollbar-width:none}
 #ooze-chat.i5 #ooze-chat-log p{margin:0 0 calc(12*var(--u));display:flex;gap:calc(24*var(--u));line-height:1.45}#ooze-chat.i5 #ooze-chat-log strong{font:calc(38*var(--u))/1.5 OozeHead,system-ui;flex:0 0 calc(168*var(--u));margin:0}
 #ooze-chat.i5 form{position:absolute;inset:0;padding:0;pointer-events:none}#ooze-chat.i5 form>*{pointer-events:auto}
 #ooze-chat.i5 input{position:absolute;box-sizing:border-box;left:calc(36*var(--u));top:calc(366*var(--u));width:calc(501*var(--u));height:calc(132*var(--u));padding:0 calc(14*var(--u));background:none;color:#f2e6d0;border:0 solid;font:max(16px,calc(42*var(--u))) OozeBody,system-ui;outline:0}
 #ooze-chat.i5 .send{left:calc(558*var(--u));top:calc(366*var(--u));width:calc(258*var(--u));height:calc(132*var(--u));line-height:0}
 #ooze-chat.i5 .send span{position:relative;top:calc(-4*var(--u));pointer-events:none}
 #ooze-chat.i5 .exit,#ooze-chat.i5 .send,#ooze-chat.i5 input{min-width:44px;min-height:44px} #ooze-chat.i5 .skin.low{display:none}
 #ooze-chat.i5.typing .skin{display:none}#ooze-chat.i5.typing .skin.low{display:block}#ooze-chat.i5.typing h2{display:none}
 #ooze-chat.i5.typing #ooze-chat-log{top:calc(27*var(--u));width:calc(768*var(--u));height:calc(56*var(--u));overflow:hidden}#ooze-chat.i5.typing #ooze-chat-log p{white-space:nowrap}#ooze-chat.i5.typing #ooze-chat-log p:not(:last-child){display:none}
 #ooze-chat.i5.typing input{left:calc(24*var(--u));top:calc(84*var(--u));width:calc(426*var(--u))}#ooze-chat.i5.typing .send{left:calc(462*var(--u));top:calc(84*var(--u));width:calc(234*var(--u))}#ooze-chat.i5.typing .exit{left:calc(708*var(--u));top:calc(84*var(--u))}
 #ooze-chat.i5 .chat-actions{display:none}#ooze-chat.i5 #ooze-chat-status{display:none}
 @media(pointer:coarse) and (orientation:landscape){#ooze-chat:not(.i5){width:min(320px,44vw);height:min(170px,46dvh)}#ooze-chat.composing:not(.i5){height:min(205px,70dvh);top:4px}}
 `;document.head.appendChild(style);
 const toggle=document.createElement('button');toggle.id='ooze-chat-toggle';toggle.textContent='Chat';toggle.hidden=true;toggle.setAttribute('aria-expanded','false');
 function close(){input?.blur();panel?.remove();panel=null;toggle.setAttribute('aria-expanded','false');document.getElementById('canvas')?.focus()}
 function render(){if(!log||!panel)return;const bottom=log.scrollHeight-log.scrollTop-log.clientHeight<48;log.replaceChildren();for(const m of JSON.parse(last||'[]')){const row=document.createElement('p'),name=document.createElement('strong'),body=document.createElement('span');name.textContent=(mine(m)?'You':String(m.who))+':';const w=skin&&skin.who[String(m.pid)];if(skin){name.textContent=w?w.name:String(m.who);if(w)name.style.color=w.color}body.textContent=String(m.text);row.append(name,body);log.append(row)}if(bottom)log.scrollTop=log.scrollHeight;unread=0;toggle.textContent='Chat'}
 function compose(){form.hidden=false;write.hidden=true;panel.classList.add('composing');input.focus()}
 /* The match's window in the game's own shapes (HudI5.chat_skin): place in shares of the canvas, images, fonts, the players' colours. */
 let skin=null,fonts=null;
 function slice(el,name,l,t,r,b){const src=skin.img[name],rep=(skin.rep||{})[name]||'stretch';const u='var(--u)';el.style.borderWidth=[t,r,b,l].map(v=>`calc(${v}*${u})`).join(' ');el.style.borderImage=`url(${src}) ${t} ${r} ${b} ${l} fill`;el.style.borderImageRepeat=rep}
 function place(){if(!panel||!skin)return;const c=(document.getElementById('canvas')||document.documentElement).getBoundingClientRect(),u=skin.u*c.height;panel.style.setProperty('--u',u+'px');panel.style.left=c.left+skin.x*c.width+'px';panel.style.width=skin.w*u+'px';
 // The phone's keyboard is up (it covers the page, only the visual viewport shrinks): one line, the field and the keys, just above it - the bar and the field stay in sight.
 const v=window.visualViewport,typing=!!v&&v.scale<1.05&&document.activeElement===input&&v.height<innerHeight*.8,h=(typing?234:skin.h)*u,top=c.top+skin.y*c.height;
 panel.classList.toggle('typing',typing);panel.style.height=h+'px';panel.style.top=(typing?Math.max(v.offsetTop+2,Math.min(top,v.offsetTop+v.height-h-4)):top)+'px';if(typing)log.scrollTop=log.scrollHeight}
 function dress(){if(!fonts&&window.FontFace){fonts=[['OozeHead',skin.head,95.2,25.2],['OozeBody',skin.body,96,31.7]].map(([n,d,up,down])=>{const f=new FontFace(n,`url(data:font/ttf;base64,${d})`,{ascentOverride:up+'%',descentOverride:down+'%'}) /* capitals in the middle of their line, as UiKit.cap */;document.fonts.add(f);f.load();return f})}
 panel.classList.add('i5');const back=document.createElement('div');back.className='skin';slice(back,'panel-tab',516,132,48,48);const low=document.createElement('div');low.className='skin low';slice(low,'machine-card',34,34,34,34);panel.prepend(back,low);
 const head=panel.querySelector('header'),title=document.createElement('h2');title.textContent='CHAT';head.firstChild.replaceWith(title);
 const exit=head.querySelector('button');exit.className='exit';exit.style.backgroundImage=`url(${skin.img['key-round']})`;
 form.hidden=false;const send=form.querySelector('button');send.className='send';send.innerHTML='<span>SEND</span>';slice(send,'key-oval',63,64,63,64);slice(input,'chat-field',22,22,22,22);
 for(const b of [send,exit])b.onmousedown=e=>e.preventDefault();   // the field keeps the focus: else the keyboard closes, the window moves and the tap misses its key
 input.placeholder='Message';input.onfocus=()=>{panel?.classList.add('composing');place()};input.onblur=()=>{panel?.classList.remove('composing');place()};place()}
 window.addEventListener('resize',place);window.visualViewport?.addEventListener('resize',place);window.visualViewport?.addEventListener('scroll',place);
 function open(){if(panel){close();return}panel=document.createElement('section');panel.id='ooze-chat';panel.setAttribute('aria-label','Compact room chat');toggle.setAttribute('aria-expanded','true');
 const head=document.createElement('header');head.textContent='CHAT';const exit=document.createElement('button');exit.type='button';exit.textContent='CLOSE ×';exit.setAttribute('aria-label','Close chat and return to match');exit.onclick=close;head.append(exit);
 log=document.createElement('div');log.id='ooze-chat-log';log.setAttribute('role','log');
 form=document.createElement('form');form.hidden=true;input=document.createElement('input');input.type='text';input.maxLength=256;input.placeholder='Message everyone';input.setAttribute('aria-label','Chat message');input.autocomplete='off';
 const send=document.createElement('button');send.type='submit';send.textContent='Send';status=document.createElement('div');status.id='ooze-chat-status';status.textContent='Match continues. Scroll for earlier messages.';
 const actions=document.createElement('div');actions.className='chat-actions';write=document.createElement('button');write.type='button';write.textContent='Write message';write.onclick=compose;actions.append(write);
 form.onsubmit=e=>{e.preventDefault();const text=input.value.trim();if(text){pending=text;input.value='';input.blur();form.hidden=!skin;input.placeholder='Message';write.hidden=false;panel.classList.remove('composing');status.textContent='Sent for delivery. Match continues.';document.getElementById('canvas')?.focus()}};
 form.append(input,send);panel.append(head,log,actions,form,status);panel.addEventListener('keydown',e=>{e.stopPropagation();if(e.key==='Escape')close()});document.body.append(panel);if(skin)dress();render();log.scrollTop=log.scrollHeight}
 toggle.onclick=open;
 window.OozeChat={sync(active,history,me){if(!toggle.isConnected)document.body.append(toggle);toggle.hidden=true;local=String(me);if(!active){close();last='';seen=0;unread=0;pending='';toggle.textContent='Chat';return}if(history!==last){const entries=JSON.parse(history);const latest=entries.length?Number(entries.at(-1).id):0;if(!panel)unread+=entries.filter(m=>Number(m.id)>seen&&!mine(m)).length;seen=latest;last=history;toggle.textContent=unread?'Chat ('+unread+')':'Chat';render()}},takeMessage(){const value=pending;pending='';return value},show(s){if(panel)return;skin=s?JSON.parse(s):null;open()},unread(){return unread},error(message){if(status&&panel){status.textContent=message;if(skin)input.placeholder=message}}};
})();
