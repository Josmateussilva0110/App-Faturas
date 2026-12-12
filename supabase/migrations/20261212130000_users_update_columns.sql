-- =============================================
-- MIGRATION: usuário só altera username e spending_limit do próprio perfil
-- =============================================

-- A política "Usuário atualiza apenas seu perfil" garante a linha (só a
-- própria), mas não as colunas. Com o próprio token e a chave anon, dava
-- para mandar um PATCH direto ao /rest/v1/users com must_change_password =
-- false e pular a troca de senha obrigatória, ou reescrever o email do
-- perfil. O RLS não filtra coluna; privilégio de coluna, sim.
--
-- O backend, agindo como o usuário (createSupabaseClientForUser), só grava:
--   * username       (UserService, atualização de perfil)
--   * spending_limit (UserService, meta de gastos)
-- must_change_password é baixada pelo service_role, que não é afetado.
--
-- Coluna nova que o usuário precise editar tem que entrar no GRANT abaixo;
-- sem isso o UPDATE dela falha com "permission denied", o que é o
-- comportamento seguro.
REVOKE UPDATE ON public.users FROM authenticated;
GRANT UPDATE (username, spending_limit) ON public.users TO authenticated;
