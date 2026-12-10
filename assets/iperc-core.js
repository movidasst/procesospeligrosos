// Motor COVENIN 4001:2026 (proyecto). C.4, C.6 y C.7; C.5 se consulta por separado.
(function(root){'use strict';
function riskClass(catOrBand){
  const s=String(catOrBand||'').toLowerCase();
  if(s==='pending'||s==='pendiente')return'pending';
  if(s.includes('elimin'))return'eliminated';
  if(s==='intolerable'||s==='muy alto'||s==='crítico'||s==='critico'||s==='very'||s==='i')return'very';
  if(s==='trivial')return'trivial';if(s==='tolerable')return'low';
  if(['low','bajo','aceptable','tolerable','trivial','iv'].some(x=>s===x||s.includes(x)))return'low';
  if(['medium','medio','moderado','significativo','posible','iii'].some(x=>s===x||s.includes(x)))return'medium';
  if(['high','alto','importante','ii'].some(x=>s===x||s.includes(x)))return'high';
  return'very';
}
function riskRank(catOrBand){return {eliminated:0,trivial:1,low:2,medium:3,high:4,very:5}[riskClass(catOrBand)]??-1}
const covFactors=['a','b','c','d','s'];
function eval4001(v){
  if(!covFactors.every(k=>[1,2,3].includes(v[k])))return {score:null,display:'—',category:'Pendiente',band:'pending',action:'Selecciona los cinco índices para obtener el resultado.'};
  const ip=v.a+v.b+v.c+v.d, score=ip*v.s;
  const levels=[
    [4,'Trivial','low','No se requiere una acción adicional.'],
    [8,'Tolerable','low','Comprueba periódicamente la eficacia de los controles y considera mejoras de bajo costo.'],
    [16,'Moderado','medium','Define medidas, recursos y un plazo para reducir el riesgo.'+(v.s===3?' Revisa con mayor precisión la probabilidad ante la gravedad del daño.':'')],
    [24,'Importante','high','Reduce el riesgo antes de iniciar. Si el trabajo está en curso, intervén con mayor urgencia que para un riesgo moderado.'],
    [36,'Intolerable','very','Detén o impide el inicio del trabajo hasta reducir el riesgo. Si resulta imposible reducirlo, prohíbe la actividad.']
  ];
  const [,category,band,guidance]=levels.find(([max])=>score<=max);
  return {ip,score,category,band,significant:score!==4,action:'IP '+ip+' × S '+v.s+' = '+score+'. Significativo: '+(score===4?'no':'sí')+'. '+guidance};
}
const covScale=['Trivial','Tolerable','Moderado','Importante','Intolerable'];
const covRanges=['4','5–8','9–16','17–24','25–36'];
root.IPERCCore=Object.freeze({riskClass,riskRank,covFactors:Object.freeze(covFactors),eval4001,covScale:Object.freeze(covScale),covRanges:Object.freeze(covRanges)});
})(globalThis);
