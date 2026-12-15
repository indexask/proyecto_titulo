-- ============================================================================
-- GyGTrack — El disparador del push usa un token propio (RF-19).
--
-- El proyecto Supabase migró a las claves nuevas (publishable/secret) y la
-- clave service_role heredada (JWT) ya no está disponible en el panel. Por eso
-- enviar-alertas pasa a autenticarse con un token compartido
-- (GYGTRACK_CRON_TOKEN en la función; gygtrack_cron_token en Vault) y corre con
-- verify_jwt=false (ver supabase/config.toml). La service_role sigue
-- inyectada y se usa solo para el acceso a la base dentro de la función.
-- ============================================================================

create or replace function public.disparar_envio_push()
returns boolean
language plpgsql
security definer set search_path = public
as $$
declare
  v_url text;
  v_token text;
begin
  select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'gygtrack_url_proyecto';
  select decrypted_secret into v_token
    from vault.decrypted_secrets where name = 'gygtrack_cron_token';

  if v_url is null or v_token is null then
    return false;  -- sin configurar: las alertas igual quedan registradas
  end if;

  perform net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/enviar-alertas',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_token
    ),
    body := '{}'::jsonb
  );
  return true;
end;
$$;
