// npm install --no-save jsdom@26.1.0; node tests/save-matrix-dom.cjs
// Integration checks with DOM and mocked RPCs, no production writes.
const {JSDOM,VirtualConsole}=require('jsdom');
const fs=require('fs'),assert=require('node:assert/strict');
const html=fs.readFileSync(process.argv[2]||'index.html','utf8').replace('<script src="assets/iperc-core.js?v=3"></script>',()=>'<script>'+fs.readFileSync('assets/iperc-core.js','utf8')+'</script>').replace('<script type="module">','<script>');
const errors=[];
const vc=new VirtualConsole();vc.on('jsdomError',e=>errors.push(e.message));
function create(cache,session,sessionKey){return new JSDOM(html,{url:'https://pp.test',runScripts:'dangerously',virtualConsole:vc,beforeParse(w){
 w.scrollTo=()=>{};w.HTMLElement.prototype.scrollIntoView=()=>{};w.cloud=[];w.workspace={organizacion:[],borrador:[]};w.failSave=false;w.delaySave=0;w.calls=0;
 if(cache)for(const [k,v] of Object.entries(cache))w.localStorage.setItem(k,v);
 if(session)w.sessionStorage.setItem(sessionKey,session);
 w.supabase={createClient:()=>({rpc:async(name,args)=>{
 if(name==='catalogos_riesgo_publicos')return{data:['elemento','peligro','energia','evento','consecuencia'].map(tipo=>({tipo,codigo:tipo,nombre:tipo}))};
 if(name==='pp_workspace_v2'){const items=w.workspace[args.p_tipo];if(args.p_action==='list')return{data:{ok:true,items:JSON.parse(JSON.stringify(items))}};if(args.p_action==='save'){w.workspace[args.p_tipo]=items.filter(i=>i.clave!==args.p_clave).concat({clave:args.p_clave,datos:args.p_datos,updated_at:new Date().toISOString()});return{data:{ok:true}}}if(args.p_action==='delete'){w.workspace[args.p_tipo]=items.filter(i=>i.clave!==args.p_clave);return{data:{ok:true}}}}
 if(name==='pp_listar_evaluaciones')return{data:{ok:true,records:JSON.parse(JSON.stringify(w.cloud))}};
 if(name==='pp_guardar_evaluacion'){w.calls++;await new Promise(r=>setTimeout(r,w.delaySave));if(w.failSave)return{error:{message:'Offline'}};w.cloud=w.cloud.filter(r=>r.id!==args.p_record.id).concat(args.p_record);return{data:{ok:true}}}
 return{data:{ok:true}};
 }})};
}})}
(async()=>{
let dom=create(),w=dom.window;
const run=code=>w.eval(code),tick=()=>new Promise(r=>setTimeout(r,30));
run("openApp({token:'test',perfil:{integrante_id:'regression',nombre:'Test'}})");await tick();
run(`for(let a=1;a<=3;a++)for(let b=1;b<=3;b++)for(let c=1;c<=3;c++)for(let d=1;d<=3;d++)for(let s=1;s<=3;s++){const result=eval4001({a,b,c,d,s}),score=(a+b+c+d)*s;if(result.score!==score||result.significant!==(score!==4)||result.category!==(score===4?'Trivial':score<=8?'Tolerable':score<=16?'Moderado':score<=24?'Importante':'Intolerable'))throw Error('C.6 incorrecto');}`);
run("switchView('evaluate');setCourseStep(6,false)");
assert.equal(await run('saveRecord(true)'),false);assert.equal(run('courseStep'),0);
function fill(){run(`for(const el of document.querySelectorAll('#risk-form [required]')){if(el.tagName==='SELECT'){if(!el.value)el.value=el.options[1]?.value||''}else el.value=el.type==='number'?'2':el.type==='date'?'2026-12-10':'Caso de prueba'};for(const id of ['element','hazard','event','consequence'])$(id).selectedIndex=1;$('exposure-frequency').value='esporadica';$('initial-basis').value='Fundamento de prueba';syncMethodPanels();updateInitial();updateResidual();setCourseStep(6,false);`)}
fill();await run("workspaceV2('save','organizacion','prueba',{nombre:'Prueba',estructura:[{sede:'Sede',area:'Área',proceso:'Proceso',puesto:'Puesto',actividad:'Actividad',tarea:'Tarea'}]})");await run("loadV2Workspace()");assert.equal(run('v2Organizations.length'),1);assert.equal(run("$('org-filter').options.length"),2);await run("$('v2-save-draft').onclick()");assert.equal(run('v2Drafts.length'),1);run("$('c4001-a').value='3';updateInitial()");assert.equal(await run('saveRecord(true)'),false);run("$('c4001-a').value='1';updateInitial();$('c4001-b-r').value='2';$('c4001-b-r').dataset.touched='1';updateResidual()");assert.equal(await run('saveRecord(true)'),false);run("$('c4001-b-r').value='1';updateResidual();$('v2-add-control').click()");assert.equal(await run('saveRecord(true)'),false);run("writeV2Controls([{id:'test-control',jerarquia:3,medida:'Prueba de medida',estado:'propuesto',responsable:'Supervisor',plazo:'2027-01-10',criterio:'Prueba funcional'}]);renderV2Editor();$('filter-text').value='no-match';window.delaySave=50");
await run('Promise.all([saveRecord(true),saveRecord(true)])');
assert.equal(run('records.length'),1);assert.equal(w.calls,1);assert.equal(w.cloud[0].gestion_v2.controles.length,1);assert.equal(w.cloud[0].gestion_v2.version,1);assert.equal(run('readV2Controls().length'),0);assert.equal(w.cloud[0].razon_social,'Caso de prueba');assert.equal(w.cloud[0].fecha_elaboracion,'2026-12-10');assert.equal(w.cloud[0].actividad_c7,'Caso de prueba');assert.equal(w.cloud[0].requisito_legal,'Caso de prueba');assert.equal(w.document.getElementById('c7-body').rows.length,1);assert.equal(w.document.getElementById('matrix-count').textContent,'1 / 1');
assert(w.document.getElementById('view-matrix').classList.contains('active'));
run("editRisk(records[0].id);$('area').value='Área editada'");assert.equal(await run('saveRecord(true)'),true);
assert.equal(run('records.length'),1);assert.equal(w.cloud[0].area,'Área editada');assert.equal(w.cloud[0].gestion_v2.version,2);
run("switchView('evaluate');window.failSave=true");fill();await run('saveRecord(true)');
assert.equal(run('records.length'),2);await run('syncFromCloud()');assert.equal(run('records.length'),2);assert.equal(run('getPendingIds().size'),1);
run('window.failSave=false');await run('syncFromCloud()');assert.equal(w.cloud.length,2);assert.equal(run('getPendingIds().size'),0);
const cache={};for(let i=0;i<w.localStorage.length;i++){let k=w.localStorage.key(i);cache[k]=w.localStorage.getItem(k)}
const session=run('JSON.stringify(currentSession)'),sessionKey=run('SESSION_KEY');
dom.window.close();
// Insert session through beforeParse using the actual source constant.
dom=create(cache,session,sessionKey);w=dom.window;await tick();
assert(w.document.getElementById('element').options.length>1);
run("switchView('evaluate');window.failSave=true");fill();run("window.oldSetItem=Storage.prototype.setItem;Storage.prototype.setItem=function(){throw Error('Quota exceeded')}");
assert.equal(await run('saveRecord(true)'),false);assert.equal(w.document.getElementById('scenario').value,'Caso de prueba');
run('Storage.prototype.setItem=window.oldSetItem');
assert.deepEqual(errors,[]);
w.close();
// Demo only inside an authenticated session; preserve the real account.
dom=create();w=dom.window;assert.equal(run("document.querySelector('#auth-gate #demo-open')"),null);assert.equal(run('startDemo()'),false);assert.equal(run('demoMode'),false);run("openApp({token:'test',perfil:{integrante_id:'regression',nombre:'Test'}})");await tick();await tick();run("records=[normalizeRecord({id:'real-test',metodo_evaluacion:'covenin_4001',razon_social:'Mi empresa real',actividad_tarea:'Trabajo real'})];renderAll();$('area').value='Borrador real sin guardar';switchView('dashboard')");const before=run('localStorage.length');run("$('demo-dashboard').click()");assert.equal(run('demoMode'),true);assert.equal(run('currentSession'),null);assert.equal(run('records.length'),3);assert.equal(run("$('v3-evidence-panel').hidden"),true);assert.equal(run('records[0].riesgo_inicial_valor'),24);assert.equal(run('records[0].riesgo_residual_valor'),18);assert.equal(run("riskClass('Intolerable')"),'very');assert.equal(run("riskClass('Trivial')"),'trivial');assert.equal(run("riskClass('Tolerable')"),'low');assert.equal(run("document.querySelector('main .section.active').id"),'view-evaluate');assert.equal(run('courseStep'),0);assert.equal(run("$('activity').value"),'Corte de perfiles con sierra');assert.equal(run("validateForm()"),true);for(let i=1;i<7;i++){run("$('course-next').click()");assert.equal(run('courseStep'),i)}assert.equal(run("$('demo-finish').hidden"),false);run("document.querySelector('#demo-step-jump button[data-step=0]').click();$('area').value='Taller de práctica modificado';$('demo-scenario').value='demo-ruido';$('demo-scenario').onchange()");assert.equal(run("records.find(r=>r.id==='demo-corte').area"),'Taller de práctica modificado');run("loadDemoScenario('demo-corte')");assert.equal(run("$('area').value"),'Taller de práctica modificado');
for(const id of ['dashboard','evaluate','matrix','controls','more','organizations','followup','drafts','library','reports','catalogs']){run(`document.querySelector('.nav-btn[data-view="${id}"]').click()`);assert.equal(run("document.querySelectorAll('main .section.active').length"),1);assert.equal(run("document.querySelector('main .section.active').id"),'view-'+id)}
run("loadDemoScenario('demo-corte')");assert.equal(await run('saveRecord(true)'),true);assert.equal(run('records.length'),3);assert.equal(w.calls,0);assert.equal(w.cloud.length,0);assert.equal(run('currentSession'),null);assert.equal(run("localStorage.length"),before);
w.ExcelJS=require('exceljs');w.jspdf=require('jspdf');require('jspdf-autotable');
run("switchView('reports')");
const wb=await run('createWorkbook(true)');assert.equal(wb.getWorksheet('Matriz_IPERC').rowCount,4);assert.equal(wb.getWorksheet('Modelo_C7').rowCount,4);assert(wb.getWorksheet('DEMO_NO_IMPORTAR'));assert.equal(wb.getWorksheet('Valoraciones').rowCount,4);assert(wb.getWorksheet('Plan_controles').rowCount>1);assert(wb.getWorksheet('Seguimiento').rowCount>1);const buf=await wb.xlsx.writeBuffer();assert(buf.byteLength>1000);
const doc=run('buildRiskReport(filteredRecords())');assert(doc.getNumberOfPages()>3);assert(doc.output('arraybuffer').byteLength>1000);
const downloads=[];w.captureDownloads=downloads;run("downloadBlob=(blob,name)=>window.captureDownloads.push({blob,name});");run("document.querySelector('[data-export=json-backup]').click();document.querySelector('[data-export=v2-export]').click()");assert.equal(downloads.length,2);assert(downloads.every(x=>x.name.startsWith('DEMO_')&&x.blob.size>100));
const pdfs=[];const RealPDF=w.jspdf.jsPDF;function CapturedPDF(...args){const pdf=new RealPDF(...args);pdf.save=name=>pdfs.push({name,bytes:pdf.output('arraybuffer').byteLength});return pdf}CapturedPDF.API=RealPDF.API;w.jspdf={jsPDF:CapturedPDF};run("document.querySelector('[data-export=pdf-export]').click();document.querySelector('[data-export=c7-pdf-export]').click()");assert.equal(pdfs.length,2);run("$('v3-executive').click();$('v3-plan-pdf').click();$('v3-follow-pdf').click();v3Report('ficha',[records[0]])");assert.equal(pdfs.length,6);assert(pdfs.every(p=>p.name.startsWith('DEMO_')&&p.bytes>1000));run("document.querySelector('[data-export=excel-export]').click()");for(let i=0;i<100&&downloads.length<3;i++)await tick();assert.equal(downloads.length,3);assert(downloads[2].name.endsWith('.xlsx')&&downloads[2].blob.size>1000);run("$('demo-download').click()");assert.equal(run("document.querySelector('main .section.active').id"),'view-reports');run("startDemo()");assert.equal(run('records.length'),3);run("$('demo-pdf').click()");assert.equal(pdfs.length,7);run("exitDemo()");assert.equal(run("demoMode"),false);assert.equal(run("currentSession.token"),"test");assert.equal(run("records.length"),1);assert.equal(run("records[0].id"),"real-test");assert.equal(run("$('area').value"),"Borrador real sin guardar");assert.equal(w.calls,0);assert.deepEqual(errors,[]);
w.close();console.log('PASS: navegación independiente (11 vistas), demo editable sin RPC, descargas reales de Excel, PDF C.7, informe PDF, CSV y JSON; validación, guardado, edición y recuperación.');
})().catch(e=>{console.error(e);process.exit(1)});
