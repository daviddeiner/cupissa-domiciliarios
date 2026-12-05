-- Ejecutar en SQL Editor como propietario. No modifica entregas locales existentes.
begin;
create table if not exists public.cupissa_transportadora (
  pedido_id uuid primary key references public.pedidos_web(id) on delete restrict,
  transportadora text not null default 'INTERRAPIDISIMO',
  guia_path text not null check (length(trim(guia_path))>0),
  asignado_en timestamptz not null default now(),
  entregado_en timestamptz
);
alter table public.cupissa_transportadora enable row level security;
revoke all on public.cupissa_transportadora from public, anon, authenticated;
grant select, insert, update on public.cupissa_transportadora to service_role;

create or replace function public.cupissa_transportadora_asignar(p_pedido_id text,p_guia_path text)
returns boolean language plpgsql security definer set search_path = pg_catalog,public as $$
declare o public.pedidos_web%rowtype;
begin
  select * into o from public.pedidos_web where id::text=p_pedido_id for update;
  if not found or upper(trim(o.estado::text)) <> 'EN DEPARTAMENTO DE DESPACHO' then
    raise exception 'El pedido debe estar en departamento de despacho.';
  end if;
  if exists(select 1 from public.cupissa_domicilios where pedido_id::text=p_pedido_id) then
    raise exception 'El pedido ya está asignado a un domiciliario.';
  end if;
  if p_guia_path is null or p_guia_path not like 'guias/'||p_pedido_id||'/%' then raise exception 'Guía inválida.'; end if;
  insert into public.cupissa_transportadora(pedido_id,guia_path) values(o.id,p_guia_path);
  update public.pedidos_web set estado='EN CAMINO' where id=o.id;
  return true;
end; $$;
create or replace function public.cupissa_transportadora_entregar(p_pedido_id text)
returns boolean language plpgsql security definer set search_path=pg_catalog,public as $$
declare o public.pedidos_web%rowtype;
begin
  select * into o from public.pedidos_web where id::text=p_pedido_id for update;
  if not found or upper(trim(o.estado::text))<>'EN CAMINO' then return false; end if;
  update public.cupissa_transportadora set entregado_en=now() where pedido_id=o.id and entregado_en is null;
  if not found then return false; end if;
  update public.pedidos_web set estado='ENTREGADO' where id=o.id;
  return true;
end; $$;
revoke all on function public.cupissa_transportadora_asignar(text,text) from public, anon, authenticated;
revoke all on function public.cupissa_transportadora_entregar(text) from public, anon, authenticated;
grant execute on function public.cupissa_transportadora_asignar(text,text) to service_role;
grant execute on function public.cupissa_transportadora_entregar(text) to service_role;
-- Evitar asignación local simultánea a un pedido ya asignado a transportadora.
create or replace function public.cupissa_transportadora_guard_local() returns trigger
language plpgsql security definer set search_path=pg_catalog,public as $$
begin
  perform 1 from public.pedidos_web where id::text=new.pedido_id::text for update;
  if exists(select 1 from public.cupissa_transportadora where pedido_id::text=new.pedido_id::text) then
    raise exception 'El pedido está asignado a una transportadora.';
  end if;
  return new;
end; $$;
drop trigger if exists cupissa_transportadora_guard_local on public.cupissa_domicilios;
create trigger cupissa_transportadora_guard_local before insert or update of pedido_id,domiciliario_id on public.cupissa_domicilios for each row execute function public.cupissa_transportadora_guard_local();
commit;
