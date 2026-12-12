-- =============================================
-- MIGRATION: tira o acesso do papel anon às tabelas
-- O Data API (PostgREST) continua ligado porque o backend depende dele,
-- mas ninguém sem login precisa tocar em tabela nenhuma.
-- =============================================

-- Quem acessa as tabelas hoje:
--   * authenticated: o backend consulta com um JWT do próprio usuário
--     (createSupabaseClientForUser), e o RLS de cada tabela filtra por
--     auth.uid() = user_id;
--   * service_role: o backend, para o fluxo de redefinição de senha.
-- A chave anon vai como `apikey` nessas chamadas, mas o papel no Postgres sai
-- do JWT do header Authorization; sozinha, ela só serve ao Auth (login,
-- refresh), que não passa por aqui.
--
-- O RLS já impedia o anon de ler linhas; revogar o privilégio fecha a porta
-- um passo antes: com a URL do projeto e a chave anon (que o Supabase trata
-- como pública), uma chamada ao /rest/v1 nem chega a avaliar política.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon;

-- Tabelas criadas por migrations futuras: o Supabase concede tudo ao anon
-- por padrão em cada tabela nova do schema public. Sem isto, a próxima
-- tabela voltaria aberta e ninguém perceberia.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON TABLES FROM anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON SEQUENCES FROM anon;

-- Funções: hoje só existem as de trigger, que o /rpc nem expõe. Mas uma RPC
-- criada no futuro nasceria executável sem login, porque o Postgres dá
-- EXECUTE a PUBLIC (todo papel, anon incluído) por padrão. O authenticated
-- e o service_role continuam recebendo pela regra padrão do próprio
-- Supabase, então uma RPC nova segue funcionando para quem está logado.
-- O "FROM PUBLIC" não leva IN SCHEMA: esse padrão é global no Postgres, e
-- uma regra por schema não consegue removê-lo.
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE EXECUTE ON FUNCTIONS FROM anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres
  REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- handle_new_user roda como SECURITY DEFINER (dono da função) e só deve
-- ser disparada pelo trigger em auth.users. Trigger não exige EXECUTE de
-- quem insere, então tirar o EXECUTE não muda o cadastro; só impede que
-- alguém a chame diretamente.
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
