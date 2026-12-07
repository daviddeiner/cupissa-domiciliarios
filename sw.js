// CUPISSA DOMICILIARIOS: PWA instalable, exclusivamente online.
self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',event=>event.waitUntil(self.clients.claim()));
self.addEventListener('fetch',event=>{if(event.request.method==='GET')event.respondWith(fetch(event.request));});


// CUPISSA | Avisos operativos y apertura segura dentro de la aplicación.
self.addEventListener('push',event=>{
 let d;try{d=event.data?.json();}catch{return;}
 if(!d?.tag?.startsWith('cupissa-operativo-')||(!d.pedido&&!d.prueba))return;
 event.waitUntil(self.registration.showNotification(d.title,{
  body:d.body,icon:new URL('assets/icon-192.png',self.registration.scope).href,
  badge:new URL('assets/icon-192.png',self.registration.scope).href,tag:d.tag,
  vibrate:[120,70,120],renotify:false,data:{pedido:d.pedido?String(d.pedido):null,prueba:!!d.prueba},
  actions:[{action:'open',title:d.prueba?'Abrir CUPISSA':'Ver pedido'}]
 }));
});
self.addEventListener('notificationclick',event=>{
 event.notification.close();
 const id=event.notification.data?.pedido;
 if(!id&&!event.notification.data?.prueba)return;
 const target=new URL('./',self.registration.scope);if(id)target.searchParams.set('pedido',id);
 event.waitUntil((async()=>{
  const clients=await self.clients.matchAll({type:'window',includeUncontrolled:true});
  const c=clients.find(c=>c.url.startsWith(self.registration.scope)&&new URL(c.url).pathname===target.pathname);
  if(c){try{await c.navigate(target.href);await c.focus();return;}catch{}}
  await self.clients.openWindow(target.href);
 })());
});
