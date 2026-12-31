create table public.profiles(id uuid primary key references auth.users on delete cascade, nome text, papel text check (papel in ('adm','dona','ajudante')));
create table public.clientes(id bigint generated always as identity primary key, nome text not null, whatsapp text, email text, endereco text, emergencia text, obs text);
create table public.pets(id bigint generated always as identity primary key, cliente_id bigint not null references public.clientes on delete cascade, nome text not null, raca_porte text, idade text, vacinas text, alertas text);
create table public.agendamentos(id bigint generated always as identity primary key, pet_id bigint not null references public.pets on delete cascade, inicio timestamptz not null, servico text not null, status text not null default 'aguardando', responsavel uuid references public.profiles on delete set null);
create unique index sem_choque on public.agendamentos(responsavel, inicio);

create function public.meu_papel() returns text language sql stable security definer set search_path='' as $$ select papel from public.profiles where id = auth.uid() $$;
create function public.novo_usuario() returns trigger language plpgsql security definer set search_path='' as $$ begin insert into public.profiles(id,nome) values(new.id,new.email); return new; end $$;
create trigger ao_criar after insert on auth.users for each row execute function public.novo_usuario();
insert into public.profiles(id,nome) select id,email from auth.users;

alter table public.profiles enable row level security;
revoke all on public.profiles, public.clientes, public.pets, public.agendamentos from anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.clientes, public.pets, public.agendamentos to authenticated;
create policy ver on public.profiles for select to authenticated using (id = auth.uid() or public.meu_papel() is not null);
create policy adm_edita on public.profiles for update to authenticated using (public.meu_papel()='adm') with check (public.meu_papel()='adm');

do $$ declare t text; begin foreach t in array array['clientes','pets','agendamentos'] loop
execute format('alter table public.%I enable row level security',t);
execute format('create policy ver on public.%I for select to authenticated using (public.meu_papel() is not null)',t);
execute format('create policy criar on public.%I for insert to authenticated with check (public.meu_papel() is not null)',t);
execute format('create policy editar on public.%I for update to authenticated using (public.meu_papel() is not null) with check (public.meu_papel() is not null)',t);
execute format('create policy apagar on public.%I for delete to authenticated using (public.meu_papel() in (''adm'',''dona''))',t);
end loop; end $$;

-- Troque pelo e-mail que você usou para criar o seu usuário
update public.profiles set papel='adm' where id=(select id from auth.users where email='SEU_EMAIL_AQUI');
