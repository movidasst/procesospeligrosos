CREATE OR REPLACE FUNCTION private.pp_covenin_guard_v2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare d jsonb:=new.data; v jsonb; stage text; k text; a integer; b integer; c integer; e integer; s integer; n integer; ip integer; nr integer; cat text; band text; eliminated boolean; item jsonb; changed boolean; has_control boolean; has_verified boolean; has_elimination boolean:=false; ver integer;
begin
 if new.metodo <> 'covenin_4001' then return new; end if;
 v:=coalesce(d->'gestion_v2','{}'::jsonb);
 ver:=case when coalesce(v->>'version','') ~ '^[0-9]{1,8}$' then (v->>'version')::integer else 0 end;
 if ver<1 then raise exception 'VALIDACION_COVENIN: versión documental requerida'; end if;
 if coalesce(d->>'razon_social','') like 'DEMO · %' or coalesce(d->>'id','') like 'demo-%' then raise exception 'VALIDACION_COVENIN: datos de demostración'; end if;
 if coalesce(d->>'estado_residual','') not in ('previsto','verificado') then raise exception 'Estado residual inválido'; end if;
 if coalesce(v->>'estado_documental','elaborado') not in ('','elaborado','revisado','aprobado','archivado') then raise exception 'Estado documental inválido'; end if;
 if coalesce(v->>'estado_documental','') in ('revisado','aprobado','archivado') and btrim(coalesce(v->>'revisor',''))='' then raise exception 'Falta revisor'; end if;
 if coalesce(v->>'especial_estado','') not in ('','no_determinada','no_requerida','pendiente','realizada') then raise exception 'Estado de evaluación especializada inválido'; end if;
 if v->>'especial_estado'='realizada' and (btrim(coalesce(v->>'especial_metodo',''))='' or btrim(coalesce(v->>'especial_resultado',''))='' or btrim(coalesce(v->>'especial_evidencia',''))='') then raise exception 'Evaluación especializada incompleta'; end if;
 if v->>'especial_estado'='no_requerida' and btrim(coalesce(v->>'especial_metodo',''))='' then raise exception 'Falta justificación de evaluación especializada'; end if;
 if coalesce(d->>'fecha_elaboracion','') !~ '^\d{4}-\d{2}-\d{2}
 has_control:=false; has_verified:=false;
 foreach k in array array['eliminar','sustituir','ingenieria','administrativo','epp'] loop
   if btrim(coalesce(d->>('cont_'||k),''))<>'' then
     has_control:=true;
     if d->>('estado_'||k)='implementado' then has_verified:=true; if k='eliminar' then has_elimination:=true; end if; end if;
   end if;
 end loop;
 if jsonb_typeof(v->'controles')='array' then
   if jsonb_array_length(v->'controles')>60 then raise exception 'Máximo 60 controles'; end if;
   for item in select value from jsonb_array_elements(v->'controles') loop
     if coalesce(item->>'jerarquia','') !~ '^[1-5]$' or btrim(coalesce(item->>'medida',''))='' or btrim(coalesce(item->>'responsable',''))='' or btrim(coalesce(item->>'plazo',''))='' or btrim(coalesce(item->>'criterio',''))='' or coalesce(item->>'estado','') not in ('propuesto','aprobado','en_ejecucion','implementado','verificado') then raise exception 'Medida individual incompleta'; end if;
     has_control:=true;
     if item->>'estado'='verificado' then
       if btrim(coalesce(item->>'evidencia',''))='' or btrim(coalesce(item->>'verificador',''))='' or btrim(coalesce(item->>'fecha',''))='' then raise exception 'Control sin evidencia de eficacia'; end if;
       if coalesce(item->>'fecha','') !~ '^\d{4}-\d{2}-\d{2}
   end loop;
 end if;
 if eliminated and (coalesce(d->>'estado_residual','')<>'verificado' or not has_elimination or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Eliminación sin evidencia'; end if;
 foreach stage in array array['inicial','residual'] loop
   if stage='residual' and eliminated then nr:=0; cat:='Eliminado'; band:='eliminated';
   else
     foreach k in array array['a','b','c','d','s'] loop
       if coalesce(d->>('c4001_'||k||'_'||stage),'') !~ '^[1-3]$' then raise exception 'Índice COVENIN inválido: % %',k,stage; end if;
     end loop;
     a:=(d->>('c4001_a_'||stage))::integer; b:=(d->>('c4001_b_'||stage))::integer; c:=(d->>('c4001_c_'||stage))::integer; e:=(d->>('c4001_d_'||stage))::integer; s:=(d->>('c4001_s_'||stage))::integer;
     ip:=a+b+c+e; nr:=ip*s;
     cat:=case when nr=4 then 'Trivial' when nr<=8 then 'Tolerable' when nr<=16 then 'Moderado' when nr<=24 then 'Importante' else 'Intolerable' end;
     band:=case when nr<=8 then 'low' when nr<=16 then 'medium' when nr<=24 then 'high' else 'very' end;
     if stage='inicial' then
       if coalesce(d->>'trabajadores_expuestos','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Número de personas expuestas inválido'; end if;
       n:=(d->>'trabajadores_expuestos')::integer;
       if a<>(case when n<=3 then 1 when n<=12 then 2 else 3 end) then raise exception 'Índice A no coincide con personas expuestas'; end if;
     end if;
   end if;
   d:=d||jsonb_build_object('riesgo_'||stage||'_valor',nr,'riesgo_'||stage||'_texto',cat,'riesgo_'||stage||'_banda',band,'riesgo_'||stage||'_display',nr::text);
   if stage='inicial' then new.riesgo_inicial:=nr;new.categoria_inicial:=cat;new.banda_inicial:=band;
   else new.riesgo_residual:=nr;new.categoria_residual:=cat;new.banda_residual:=band; end if;
 end loop;
 if new.riesgo_residual<new.riesgo_inicial and not has_control then raise exception 'Reducción sin medidas'; end if;
 if d->>'estado_residual'='verificado' and (not has_verified or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Residual verificado sin evidencia'; end if;
 if true then
   if btrim(coalesce(d->>'razon_social',''))='' or btrim(coalesce(d->>'fecha_elaboracion',''))='' or btrim(coalesce(d->>'actividad_c7',''))='' or btrim(coalesce(d->>'requisito_legal',''))='' then raise exception 'Faltan datos C.7'; end if;
   if d->>'estado_residual'='verificado' and (btrim(coalesce(v->>'verificador',''))='' or btrim(coalesce(v->>'fecha_verificacion',''))='') then raise exception 'Falta fecha o verificador del residual'; end if;
   if not eliminated then
     foreach k in array array['a','b','c','d','s'] loop
       if d->>('c4001_'||k||'_inicial') is distinct from d->>('c4001_'||k||'_residual') then
         if not has_control or coalesce(v->>'fundamento_cambios','') !~* ('(^|[;\n])[[:space:]]*'||k||'[[:space:]]*:[[:space:]]*[^;\n]+') then raise exception 'Falta fundamento del índice %',k; end if;
       end if;
     end loop;
   end if;
 end if;
 new.data:=d; return new;
end $function$
 then raise exception 'Fecha de elaboración inválida'; end if;
 perform (d->>'fecha_elaboracion')::date;
 if d->>'estado_residual'='verificado' and (coalesce(v->>'fecha_verificacion','') !~ '^\d{4}-\d{2}-\d{2}
 has_control:=false; has_verified:=false;
 foreach k in array array['eliminar','sustituir','ingenieria','administrativo','epp'] loop
   if btrim(coalesce(d->>('cont_'||k),''))<>'' then
     has_control:=true;
     if d->>('estado_'||k)='implementado' then has_verified:=true; end if;
   end if;
 end loop;
 if jsonb_typeof(v->'controles')='array' then
   if jsonb_array_length(v->'controles')>60 then raise exception 'Máximo 60 controles'; end if;
   for item in select value from jsonb_array_elements(v->'controles') loop
     if coalesce(item->>'jerarquia','') !~ '^[1-5]$' or btrim(coalesce(item->>'medida',''))='' or btrim(coalesce(item->>'responsable',''))='' or btrim(coalesce(item->>'plazo',''))='' or btrim(coalesce(item->>'criterio',''))='' or coalesce(item->>'estado','') not in ('propuesto','aprobado','en_ejecucion','implementado','verificado') then raise exception 'Medida individual incompleta'; end if;
     has_control:=true;
     if item->>'estado'='verificado' then
       if btrim(coalesce(item->>'evidencia',''))='' or btrim(coalesce(item->>'verificador',''))='' or btrim(coalesce(item->>'fecha',''))='' then raise exception 'Control sin evidencia de eficacia'; end if;
       has_verified:=true;
     end if;
   end loop;
 end if;
 if eliminated and (coalesce(d->>'estado_residual','')<>'verificado' or coalesce(d->>'estado_eliminar','')<>'implementado' or btrim(coalesce(d->>'cont_eliminar',''))='' or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Eliminación sin evidencia'; end if;
 foreach stage in array array['inicial','residual'] loop
   if stage='residual' and eliminated then nr:=0; cat:='Eliminado'; band:='eliminated';
   else
     foreach k in array array['a','b','c','d','s'] loop
       if coalesce(d->>('c4001_'||k||'_'||stage),'') !~ '^[1-3]$' then raise exception 'Índice COVENIN inválido: % %',k,stage; end if;
     end loop;
     a:=(d->>('c4001_a_'||stage))::integer; b:=(d->>('c4001_b_'||stage))::integer; c:=(d->>('c4001_c_'||stage))::integer; e:=(d->>('c4001_d_'||stage))::integer; s:=(d->>('c4001_s_'||stage))::integer;
     ip:=a+b+c+e; nr:=ip*s;
     cat:=case when nr=4 then 'Trivial' when nr<=8 then 'Tolerable' when nr<=16 then 'Moderado' when nr<=24 then 'Importante' else 'Intolerable' end;
     band:=case when nr<=8 then 'low' when nr<=16 then 'medium' when nr<=24 then 'high' else 'very' end;
     if stage='inicial' and ver>0 then
       if coalesce(d->>'trabajadores_expuestos','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Número de personas expuestas inválido'; end if;
       n:=(d->>'trabajadores_expuestos')::integer;
       if a<>(case when n<=3 then 1 when n<=12 then 2 else 3 end) then raise exception 'Índice A no coincide con personas expuestas'; end if;
     end if;
   end if;
   d:=d||jsonb_build_object('riesgo_'||stage||'_valor',nr,'riesgo_'||stage||'_texto',cat,'riesgo_'||stage||'_banda',band,'riesgo_'||stage||'_display',nr::text);
   if stage='inicial' then new.riesgo_inicial:=nr;new.categoria_inicial:=cat;new.banda_inicial:=band;
   else new.riesgo_residual:=nr;new.categoria_residual:=cat;new.banda_residual:=band; end if;
 end loop;
 if new.riesgo_residual<new.riesgo_inicial and not has_control then raise exception 'Reducción sin medidas'; end if;
 if d->>'estado_residual'='verificado' and (not has_verified or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Residual verificado sin evidencia'; end if;
 if ver>0 then
   if btrim(coalesce(d->>'razon_social',''))='' or btrim(coalesce(d->>'fecha_elaboracion',''))='' or btrim(coalesce(d->>'actividad_c7',''))='' or btrim(coalesce(d->>'requisito_legal',''))='' then raise exception 'Faltan datos C.7'; end if;
   if d->>'estado_residual'='verificado' and (btrim(coalesce(v->>'verificador',''))='' or btrim(coalesce(v->>'fecha_verificacion',''))='') then raise exception 'Falta fecha o verificador del residual'; end if;
   if not eliminated then
     foreach k in array array['a','b','c','d','s'] loop
       if d->>('c4001_'||k||'_inicial') is distinct from d->>('c4001_'||k||'_residual') then
         if not has_control or coalesce(v->>'fundamento_cambios','') !~* ('(^|[;\n])[[:space:]]*'||k||'[[:space:]]*:[[:space:]]*[^;\n]+') then raise exception 'Falta fundamento del índice %',k; end if;
       end if;
     end loop;
   end if;
 end if;
 new.data:=d; return new;
end $function$
 or (v->>'fecha_verificacion')::date>current_date) then raise exception 'Fecha de verificación inválida'; end if;
 eliminated:=coalesce(d->'peligro_eliminado'='true'::jsonb,false);
 has_control:=false; has_verified:=false;
 foreach k in array array['eliminar','sustituir','ingenieria','administrativo','epp'] loop
   if btrim(coalesce(d->>('cont_'||k),''))<>'' then
     has_control:=true;
     if d->>('estado_'||k)='implementado' then has_verified:=true; end if;
   end if;
 end loop;
 if jsonb_typeof(v->'controles')='array' then
   if jsonb_array_length(v->'controles')>60 then raise exception 'Máximo 60 controles'; end if;
   for item in select value from jsonb_array_elements(v->'controles') loop
     if coalesce(item->>'jerarquia','') !~ '^[1-5]$' or btrim(coalesce(item->>'medida',''))='' or btrim(coalesce(item->>'responsable',''))='' or btrim(coalesce(item->>'plazo',''))='' or btrim(coalesce(item->>'criterio',''))='' or coalesce(item->>'estado','') not in ('propuesto','aprobado','en_ejecucion','implementado','verificado') then raise exception 'Medida individual incompleta'; end if;
     has_control:=true;
     if item->>'estado'='verificado' then
       if btrim(coalesce(item->>'evidencia',''))='' or btrim(coalesce(item->>'verificador',''))='' or btrim(coalesce(item->>'fecha',''))='' then raise exception 'Control sin evidencia de eficacia'; end if;
       has_verified:=true;
     end if;
   end loop;
 end if;
 if eliminated and (coalesce(d->>'estado_residual','')<>'verificado' or coalesce(d->>'estado_eliminar','')<>'implementado' or btrim(coalesce(d->>'cont_eliminar',''))='' or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Eliminación sin evidencia'; end if;
 foreach stage in array array['inicial','residual'] loop
   if stage='residual' and eliminated then nr:=0; cat:='Eliminado'; band:='eliminated';
   else
     foreach k in array array['a','b','c','d','s'] loop
       if coalesce(d->>('c4001_'||k||'_'||stage),'') !~ '^[1-3]$' then raise exception 'Índice COVENIN inválido: % %',k,stage; end if;
     end loop;
     a:=(d->>('c4001_a_'||stage))::integer; b:=(d->>('c4001_b_'||stage))::integer; c:=(d->>('c4001_c_'||stage))::integer; e:=(d->>('c4001_d_'||stage))::integer; s:=(d->>('c4001_s_'||stage))::integer;
     ip:=a+b+c+e; nr:=ip*s;
     cat:=case when nr=4 then 'Trivial' when nr<=8 then 'Tolerable' when nr<=16 then 'Moderado' when nr<=24 then 'Importante' else 'Intolerable' end;
     band:=case when nr<=8 then 'low' when nr<=16 then 'medium' when nr<=24 then 'high' else 'very' end;
     if stage='inicial' and ver>0 then
       if coalesce(d->>'trabajadores_expuestos','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Número de personas expuestas inválido'; end if;
       n:=(d->>'trabajadores_expuestos')::integer;
       if a<>(case when n<=3 then 1 when n<=12 then 2 else 3 end) then raise exception 'Índice A no coincide con personas expuestas'; end if;
     end if;
   end if;
   d:=d||jsonb_build_object('riesgo_'||stage||'_valor',nr,'riesgo_'||stage||'_texto',cat,'riesgo_'||stage||'_banda',band,'riesgo_'||stage||'_display',nr::text);
   if stage='inicial' then new.riesgo_inicial:=nr;new.categoria_inicial:=cat;new.banda_inicial:=band;
   else new.riesgo_residual:=nr;new.categoria_residual:=cat;new.banda_residual:=band; end if;
 end loop;
 if new.riesgo_residual<new.riesgo_inicial and not has_control then raise exception 'Reducción sin medidas'; end if;
 if d->>'estado_residual'='verificado' and (not has_verified or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Residual verificado sin evidencia'; end if;
 if ver>0 then
   if btrim(coalesce(d->>'razon_social',''))='' or btrim(coalesce(d->>'fecha_elaboracion',''))='' or btrim(coalesce(d->>'actividad_c7',''))='' or btrim(coalesce(d->>'requisito_legal',''))='' then raise exception 'Faltan datos C.7'; end if;
   if d->>'estado_residual'='verificado' and (btrim(coalesce(v->>'verificador',''))='' or btrim(coalesce(v->>'fecha_verificacion',''))='') then raise exception 'Falta fecha o verificador del residual'; end if;
   if not eliminated then
     foreach k in array array['a','b','c','d','s'] loop
       if d->>('c4001_'||k||'_inicial') is distinct from d->>('c4001_'||k||'_residual') then
         if not has_control or coalesce(v->>'fundamento_cambios','') !~* ('(^|[;\n])[[:space:]]*'||k||'[[:space:]]*:[[:space:]]*[^;\n]+') then raise exception 'Falta fundamento del índice %',k; end if;
       end if;
     end loop;
   end if;
 end if;
 new.data:=d; return new;
end $function$
 or (item->>'fecha')::date>current_date then raise exception 'Fecha de control verificado inválida'; end if;
       has_verified:=true; if item->>'jerarquia'='1' then has_elimination:=true; end if;
     end if;
   end loop;
 end if;
 if eliminated and (coalesce(d->>'estado_residual','')<>'verificado' or coalesce(d->>'estado_eliminar','')<>'implementado' or btrim(coalesce(d->>'cont_eliminar',''))='' or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Eliminación sin evidencia'; end if;
 foreach stage in array array['inicial','residual'] loop
   if stage='residual' and eliminated then nr:=0; cat:='Eliminado'; band:='eliminated';
   else
     foreach k in array array['a','b','c','d','s'] loop
       if coalesce(d->>('c4001_'||k||'_'||stage),'') !~ '^[1-3]$' then raise exception 'Índice COVENIN inválido: % %',k,stage; end if;
     end loop;
     a:=(d->>('c4001_a_'||stage))::integer; b:=(d->>('c4001_b_'||stage))::integer; c:=(d->>('c4001_c_'||stage))::integer; e:=(d->>('c4001_d_'||stage))::integer; s:=(d->>('c4001_s_'||stage))::integer;
     ip:=a+b+c+e; nr:=ip*s;
     cat:=case when nr=4 then 'Trivial' when nr<=8 then 'Tolerable' when nr<=16 then 'Moderado' when nr<=24 then 'Importante' else 'Intolerable' end;
     band:=case when nr<=8 then 'low' when nr<=16 then 'medium' when nr<=24 then 'high' else 'very' end;
     if stage='inicial' and ver>0 then
       if coalesce(d->>'trabajadores_expuestos','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Número de personas expuestas inválido'; end if;
       n:=(d->>'trabajadores_expuestos')::integer;
       if a<>(case when n<=3 then 1 when n<=12 then 2 else 3 end) then raise exception 'Índice A no coincide con personas expuestas'; end if;
     end if;
   end if;
   d:=d||jsonb_build_object('riesgo_'||stage||'_valor',nr,'riesgo_'||stage||'_texto',cat,'riesgo_'||stage||'_banda',band,'riesgo_'||stage||'_display',nr::text);
   if stage='inicial' then new.riesgo_inicial:=nr;new.categoria_inicial:=cat;new.banda_inicial:=band;
   else new.riesgo_residual:=nr;new.categoria_residual:=cat;new.banda_residual:=band; end if;
 end loop;
 if new.riesgo_residual<new.riesgo_inicial and not has_control then raise exception 'Reducción sin medidas'; end if;
 if d->>'estado_residual'='verificado' and (not has_verified or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Residual verificado sin evidencia'; end if;
 if ver>0 then
   if btrim(coalesce(d->>'razon_social',''))='' or btrim(coalesce(d->>'fecha_elaboracion',''))='' or btrim(coalesce(d->>'actividad_c7',''))='' or btrim(coalesce(d->>'requisito_legal',''))='' then raise exception 'Faltan datos C.7'; end if;
   if d->>'estado_residual'='verificado' and (btrim(coalesce(v->>'verificador',''))='' or btrim(coalesce(v->>'fecha_verificacion',''))='') then raise exception 'Falta fecha o verificador del residual'; end if;
   if not eliminated then
     foreach k in array array['a','b','c','d','s'] loop
       if d->>('c4001_'||k||'_inicial') is distinct from d->>('c4001_'||k||'_residual') then
         if not has_control or coalesce(v->>'fundamento_cambios','') !~* ('(^|[;\n])[[:space:]]*'||k||'[[:space:]]*:[[:space:]]*[^;\n]+') then raise exception 'Falta fundamento del índice %',k; end if;
       end if;
     end loop;
   end if;
 end if;
 new.data:=d; return new;
end $function$
 then raise exception 'Fecha de elaboración inválida'; end if;
 perform (d->>'fecha_elaboracion')::date;
 if d->>'estado_residual'='verificado' and (coalesce(v->>'fecha_verificacion','') !~ '^\d{4}-\d{2}-\d{2}
 has_control:=false; has_verified:=false;
 foreach k in array array['eliminar','sustituir','ingenieria','administrativo','epp'] loop
   if btrim(coalesce(d->>('cont_'||k),''))<>'' then
     has_control:=true;
     if d->>('estado_'||k)='implementado' then has_verified:=true; end if;
   end if;
 end loop;
 if jsonb_typeof(v->'controles')='array' then
   if jsonb_array_length(v->'controles')>60 then raise exception 'Máximo 60 controles'; end if;
   for item in select value from jsonb_array_elements(v->'controles') loop
     if coalesce(item->>'jerarquia','') !~ '^[1-5]$' or btrim(coalesce(item->>'medida',''))='' or btrim(coalesce(item->>'responsable',''))='' or btrim(coalesce(item->>'plazo',''))='' or btrim(coalesce(item->>'criterio',''))='' or coalesce(item->>'estado','') not in ('propuesto','aprobado','en_ejecucion','implementado','verificado') then raise exception 'Medida individual incompleta'; end if;
     has_control:=true;
     if item->>'estado'='verificado' then
       if btrim(coalesce(item->>'evidencia',''))='' or btrim(coalesce(item->>'verificador',''))='' or btrim(coalesce(item->>'fecha',''))='' then raise exception 'Control sin evidencia de eficacia'; end if;
       has_verified:=true;
     end if;
   end loop;
 end if;
 if eliminated and (coalesce(d->>'estado_residual','')<>'verificado' or coalesce(d->>'estado_eliminar','')<>'implementado' or btrim(coalesce(d->>'cont_eliminar',''))='' or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Eliminación sin evidencia'; end if;
 foreach stage in array array['inicial','residual'] loop
   if stage='residual' and eliminated then nr:=0; cat:='Eliminado'; band:='eliminated';
   else
     foreach k in array array['a','b','c','d','s'] loop
       if coalesce(d->>('c4001_'||k||'_'||stage),'') !~ '^[1-3]$' then raise exception 'Índice COVENIN inválido: % %',k,stage; end if;
     end loop;
     a:=(d->>('c4001_a_'||stage))::integer; b:=(d->>('c4001_b_'||stage))::integer; c:=(d->>('c4001_c_'||stage))::integer; e:=(d->>('c4001_d_'||stage))::integer; s:=(d->>('c4001_s_'||stage))::integer;
     ip:=a+b+c+e; nr:=ip*s;
     cat:=case when nr=4 then 'Trivial' when nr<=8 then 'Tolerable' when nr<=16 then 'Moderado' when nr<=24 then 'Importante' else 'Intolerable' end;
     band:=case when nr<=8 then 'low' when nr<=16 then 'medium' when nr<=24 then 'high' else 'very' end;
     if stage='inicial' and ver>0 then
       if coalesce(d->>'trabajadores_expuestos','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Número de personas expuestas inválido'; end if;
       n:=(d->>'trabajadores_expuestos')::integer;
       if a<>(case when n<=3 then 1 when n<=12 then 2 else 3 end) then raise exception 'Índice A no coincide con personas expuestas'; end if;
     end if;
   end if;
   d:=d||jsonb_build_object('riesgo_'||stage||'_valor',nr,'riesgo_'||stage||'_texto',cat,'riesgo_'||stage||'_banda',band,'riesgo_'||stage||'_display',nr::text);
   if stage='inicial' then new.riesgo_inicial:=nr;new.categoria_inicial:=cat;new.banda_inicial:=band;
   else new.riesgo_residual:=nr;new.categoria_residual:=cat;new.banda_residual:=band; end if;
 end loop;
 if new.riesgo_residual<new.riesgo_inicial and not has_control then raise exception 'Reducción sin medidas'; end if;
 if d->>'estado_residual'='verificado' and (not has_verified or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Residual verificado sin evidencia'; end if;
 if ver>0 then
   if btrim(coalesce(d->>'razon_social',''))='' or btrim(coalesce(d->>'fecha_elaboracion',''))='' or btrim(coalesce(d->>'actividad_c7',''))='' or btrim(coalesce(d->>'requisito_legal',''))='' then raise exception 'Faltan datos C.7'; end if;
   if d->>'estado_residual'='verificado' and (btrim(coalesce(v->>'verificador',''))='' or btrim(coalesce(v->>'fecha_verificacion',''))='') then raise exception 'Falta fecha o verificador del residual'; end if;
   if not eliminated then
     foreach k in array array['a','b','c','d','s'] loop
       if d->>('c4001_'||k||'_inicial') is distinct from d->>('c4001_'||k||'_residual') then
         if not has_control or coalesce(v->>'fundamento_cambios','') !~* ('(^|[;\n])[[:space:]]*'||k||'[[:space:]]*:[[:space:]]*[^;\n]+') then raise exception 'Falta fundamento del índice %',k; end if;
       end if;
     end loop;
   end if;
 end if;
 new.data:=d; return new;
end $function$
 or (v->>'fecha_verificacion')::date>current_date) then raise exception 'Fecha de verificación inválida'; end if;
 eliminated:=coalesce(d->'peligro_eliminado'='true'::jsonb,false);
 has_control:=false; has_verified:=false;
 foreach k in array array['eliminar','sustituir','ingenieria','administrativo','epp'] loop
   if btrim(coalesce(d->>('cont_'||k),''))<>'' then
     has_control:=true;
     if d->>('estado_'||k)='implementado' then has_verified:=true; end if;
   end if;
 end loop;
 if jsonb_typeof(v->'controles')='array' then
   if jsonb_array_length(v->'controles')>60 then raise exception 'Máximo 60 controles'; end if;
   for item in select value from jsonb_array_elements(v->'controles') loop
     if coalesce(item->>'jerarquia','') !~ '^[1-5]$' or btrim(coalesce(item->>'medida',''))='' or btrim(coalesce(item->>'responsable',''))='' or btrim(coalesce(item->>'plazo',''))='' or btrim(coalesce(item->>'criterio',''))='' or coalesce(item->>'estado','') not in ('propuesto','aprobado','en_ejecucion','implementado','verificado') then raise exception 'Medida individual incompleta'; end if;
     has_control:=true;
     if item->>'estado'='verificado' then
       if btrim(coalesce(item->>'evidencia',''))='' or btrim(coalesce(item->>'verificador',''))='' or btrim(coalesce(item->>'fecha',''))='' then raise exception 'Control sin evidencia de eficacia'; end if;
       has_verified:=true;
     end if;
   end loop;
 end if;
 if eliminated and (coalesce(d->>'estado_residual','')<>'verificado' or coalesce(d->>'estado_eliminar','')<>'implementado' or btrim(coalesce(d->>'cont_eliminar',''))='' or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Eliminación sin evidencia'; end if;
 foreach stage in array array['inicial','residual'] loop
   if stage='residual' and eliminated then nr:=0; cat:='Eliminado'; band:='eliminated';
   else
     foreach k in array array['a','b','c','d','s'] loop
       if coalesce(d->>('c4001_'||k||'_'||stage),'') !~ '^[1-3]$' then raise exception 'Índice COVENIN inválido: % %',k,stage; end if;
     end loop;
     a:=(d->>('c4001_a_'||stage))::integer; b:=(d->>('c4001_b_'||stage))::integer; c:=(d->>('c4001_c_'||stage))::integer; e:=(d->>('c4001_d_'||stage))::integer; s:=(d->>('c4001_s_'||stage))::integer;
     ip:=a+b+c+e; nr:=ip*s;
     cat:=case when nr=4 then 'Trivial' when nr<=8 then 'Tolerable' when nr<=16 then 'Moderado' when nr<=24 then 'Importante' else 'Intolerable' end;
     band:=case when nr<=8 then 'low' when nr<=16 then 'medium' when nr<=24 then 'high' else 'very' end;
     if stage='inicial' and ver>0 then
       if coalesce(d->>'trabajadores_expuestos','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Número de personas expuestas inválido'; end if;
       n:=(d->>'trabajadores_expuestos')::integer;
       if a<>(case when n<=3 then 1 when n<=12 then 2 else 3 end) then raise exception 'Índice A no coincide con personas expuestas'; end if;
     end if;
   end if;
   d:=d||jsonb_build_object('riesgo_'||stage||'_valor',nr,'riesgo_'||stage||'_texto',cat,'riesgo_'||stage||'_banda',band,'riesgo_'||stage||'_display',nr::text);
   if stage='inicial' then new.riesgo_inicial:=nr;new.categoria_inicial:=cat;new.banda_inicial:=band;
   else new.riesgo_residual:=nr;new.categoria_residual:=cat;new.banda_residual:=band; end if;
 end loop;
 if new.riesgo_residual<new.riesgo_inicial and not has_control then raise exception 'Reducción sin medidas'; end if;
 if d->>'estado_residual'='verificado' and (not has_verified or btrim(coalesce(d->>'evidencia_control',''))='') then raise exception 'Residual verificado sin evidencia'; end if;
 if ver>0 then
   if btrim(coalesce(d->>'razon_social',''))='' or btrim(coalesce(d->>'fecha_elaboracion',''))='' or btrim(coalesce(d->>'actividad_c7',''))='' or btrim(coalesce(d->>'requisito_legal',''))='' then raise exception 'Faltan datos C.7'; end if;
   if d->>'estado_residual'='verificado' and (btrim(coalesce(v->>'verificador',''))='' or btrim(coalesce(v->>'fecha_verificacion',''))='') then raise exception 'Falta fecha o verificador del residual'; end if;
   if not eliminated then
     foreach k in array array['a','b','c','d','s'] loop
       if d->>('c4001_'||k||'_inicial') is distinct from d->>('c4001_'||k||'_residual') then
         if not has_control or coalesce(v->>'fundamento_cambios','') !~* ('(^|[;\n])[[:space:]]*'||k||'[[:space:]]*:[[:space:]]*[^;\n]+') then raise exception 'Falta fundamento del índice %',k; end if;
       end if;
     end loop;
   end if;
 end if;
 new.data:=d; return new;
end $function$;
revoke all on function private.pp_covenin_guard_v2() from public,anon,authenticated;
