let adminDeliveryNotices;
async function startModule(){document.getElementById('tab-section-domicilios').classList.remove('hidden');
 if(!adminDeliveryNotices&&window.CupissaOperationalPush){adminDeliveryNotices=window.CupissaOperationalPush({db:supabaseClient,app:'admin_domicilios',worker:'./sw.js',button:'admin-delivery-notices',onOpen:window.cupissaAbrirAvisoEntrega});adminDeliveryNotices.sync();adminDeliveryNotices.open();}
 await window.cupissaCargarDomicilios();}
