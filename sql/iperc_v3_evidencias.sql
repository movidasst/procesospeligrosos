create table if not exists private.pp_evidencias_v3 (
 id uuid primary key default gen_random_uuid(), integrante_id bigint not null, record_id text not null, nombre text not null, mime text not null check(mime in ('application/pdf','image/jpeg','image/png')), descripcion text not null default '', contenido bytea not null check(octet_length(contenido) between 1 and 1048576), fecha timestamptz not null default now(),
 foreign key(integrante_id,record_id) references public.pp_evaluaciones(integrante_id,record_id) on delete cascade
);
create index if not exists pp_evidencias_v3_owner_record on private.pp_evidencias_v3(integrante_id,record_id);
alter table private.pp_evidencias_v3 enable row level security;
revoke all on private.pp_evidencias_v3 from public,anon,authenticated;
create or replace function public.pp_evidencias_v3(p_token uuid,p_action text,p_record_id text,p_id uuid default null,p_nombre text default null,p_mime text default null,p_descripcion text default null,p_base64 text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare member_id bigint; items jsonb; payload bytea; doc private.pp_evidencias_v3%rowtype; new_id uuid;
begin
 member_id:=private.pp_sesion_integrante(p_token);
 if member_id is null then return jsonb_build_object('ok',false,'message','Sesión vencida');end if;
 if not exists(select 1 from public.pp_evaluaciones where integrante_id=member_id and record_id=p_record_id and metodo='covenin_4001') then return jsonb_build_object('ok',false,'message','Guarda primero la evaluación COVENIN');end if;
 if p_action='list' then
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'mime',mime,'descripcion',descripcion,'fecha',fecha,'bytes',octet_length(contenido)) order by fecha desc),'[]'::jsonb) into items from private.pp_evidencias_v3 where integrante_id=member_id and record_id=p_record_id;
 return jsonb_build_object('ok',true,'items',items);
 elsif p_action='upload' then
 if length(coalesce(p_base64,'')) not between 1 and 1398104 or length(btrim(coalesce(p_nombre,''))) not between 1 and 180 or length(coalesce(p_descripcion,''))>500 or coalesce(p_mime,'') not in ('application/pdf','image/jpeg','image/png') then return jsonb_build_object('ok',false,'message','Archivo inválido o mayor a 1 MB');end if;
 payload:=decode(p_base64,'base64');
 if octet_length(payload) not between 1 and 1048576 or (p_mime='application/pdf' and substring(payload from 1 for 5)<>decode('255044462d','hex')) or (p_mime='image/png' and substring(payload from 1 for 8)<>decode('89504e470d0a1a0a','hex')) or (p_mime='image/jpeg' and substring(payload from 1 for 3)<>decode('ffd8ff','hex')) then return jsonb_build_object('ok',false,'message','El contenido no corresponde al formato declarado');end if;
 perform pg_advisory_xact_lock(member_id);
 if (select count(*) from private.pp_evidencias_v3 where integrante_id=member_id and record_id=p_record_id)>=20 or (select coalesce(sum(octet_length(contenido)),0) from private.pp_evidencias_v3 where integrante_id=member_id)+octet_length(payload)>20971520 then return jsonb_build_object('ok',false,'message','Límite de 20 evidencias por evaluación o 20 MB por integrante');end if;
 insert into private.pp_evidencias_v3(integrante_id,record_id,nombre,mime,descripcion,contenido) values(member_id,p_record_id,p_nombre,p_mime,coalesce(p_descripcion,''),payload) returning id into new_id;
 return jsonb_build_object('ok',true,'id',new_id);
 elsif p_action='download' then
 select * into doc from private.pp_evidencias_v3 where integrante_id=member_id and record_id=p_record_id and id=p_id;
 if not found then return jsonb_build_object('ok',false,'message','Evidencia no disponible');end if;
 return jsonb_build_object('ok',true,'nombre',doc.nombre,'mime',doc.mime,'base64',encode(doc.contenido,'base64'));
 elsif p_action='delete' then
 delete from private.pp_evidencias_v3 where integrante_id=member_id and record_id=p_record_id and id=p_id;
 return jsonb_build_object('ok',true);
 end if;
 return jsonb_build_object('ok',false,'message','Acción inválida');
end $$;
revoke all on function public.pp_evidencias_v3(uuid,text,text,uuid,text,text,text,text) from public;
grant execute on function public.pp_evidencias_v3(uuid,text,text,uuid,text,text,text,text) to anon,authenticated;