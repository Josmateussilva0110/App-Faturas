-- =============================================
-- MIGRATION: compra e fatura só apontam para cartão do mesmo dono
-- =============================================

-- A FK simples card_id -> cards(id) só garantia que o cartão existe. A
-- checagem de FK do Postgres ignora RLS, então um card_id de outro usuário
-- passava: a compra ficava apontando para o cartão alheio, e em
-- card_statements dava para "ocupar" o (cartão, mês) de outra pessoa e
-- fazer o upsert da fatura dela falhar.
--
-- Com a FK composta (card_id, user_id) -> cards(id, user_id), o próprio
-- banco exige que o cartão seja do mesmo dono da linha, venha a escrita do
-- backend ou de uma chamada direta ao PostgREST.

-- Primeiro as FKs (novas e antigas): a unique de cards logo abaixo é alvo
-- das novas, e o Postgres não deixa derrubá-la com elas de pé. Nesta ordem
-- a migration pode rodar de novo sem erro.
ALTER TABLE public.purchases       DROP CONSTRAINT IF EXISTS purchases_card_owner_fkey;
ALTER TABLE public.card_statements DROP CONSTRAINT IF EXISTS card_statements_card_owner_fkey;
ALTER TABLE public.purchases       DROP CONSTRAINT IF EXISTS purchases_card_id_fkey;
ALTER TABLE public.card_statements DROP CONSTRAINT IF EXISTS card_statements_card_id_fkey;

-- A FK composta precisa de uma chave única com as duas colunas do lado do
-- cartão. id já é único sozinho; o par existe só para servir de alvo.
ALTER TABLE public.cards DROP CONSTRAINT IF EXISTS cards_id_user_id_key;
ALTER TABLE public.cards ADD CONSTRAINT cards_id_user_id_key UNIQUE (id, user_id);

-- ── Dados que já violam a regra ───────────────────────────────────────
-- Sem limpar antes, o ADD CONSTRAINT falharia. O RLS obriga user_id =
-- auth.uid() na escrita, então essas linhas são de quem apontou para o
-- cartão alheio, nunca do dono do cartão. Compras mantêm a linha e só
-- perdem o vínculo (o mesmo efeito de o cartão ter sido excluído); faturas
-- no cartão de outra pessoa não têm dono legítimo e são removidas.
-- A contagem vai para o log da migration: linha aqui é sinal de tentativa.
DO $$
DECLARE
  bad_purchases  INTEGER;
  bad_statements INTEGER;
BEGIN
  UPDATE public.purchases p
     SET card_id = NULL
    FROM public.cards c
   WHERE p.card_id = c.id
     AND p.user_id <> c.user_id;
  GET DIAGNOSTICS bad_purchases = ROW_COUNT;

  DELETE FROM public.card_statements s
   USING public.cards c
   WHERE s.card_id = c.id
     AND s.user_id <> c.user_id;
  GET DIAGNOSTICS bad_statements = ROW_COUNT;

  IF bad_purchases > 0 OR bad_statements > 0 THEN
    RAISE NOTICE 'card_owner_fk: % compra(s) desvinculada(s) e % fatura(s) removida(s) por apontarem para cartão de outro usuário',
      bad_purchases, bad_statements;
  END IF;
END $$;

-- ── purchases ────────────────────────────────────────────────────────
-- SET NULL (card_id), e não SET NULL: excluir o cartão zera só o vínculo.
-- O SET NULL simples zeraria também user_id, que é NOT NULL, e a exclusão
-- do cartão falharia. card_id nulo não é checado pela FK (MATCH SIMPLE),
-- então "compra sem cartão" continua válida.
ALTER TABLE public.purchases
  ADD CONSTRAINT purchases_card_owner_fkey
  FOREIGN KEY (card_id, user_id)
  REFERENCES public.cards (id, user_id)
  ON DELETE SET NULL (card_id);

-- ── card_statements ──────────────────────────────────────────────────
-- CASCADE como antes: conferência sem o cartão não significa nada.
ALTER TABLE public.card_statements
  ADD CONSTRAINT card_statements_card_owner_fkey
  FOREIGN KEY (card_id, user_id)
  REFERENCES public.cards (id, user_id)
  ON DELETE CASCADE;

-- ── Garantia ─────────────────────────────────────────────────────────
-- Os DROP acima usam o nome que o Postgres dá à FK declarada na coluna. Se
-- algum ambiente tiver a FK simples com outro nome, ela ficaria de pé e a
-- brecha continuaria aberta sem aviso; aqui a migration falha em vez disso.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1
      FROM pg_constraint con
      JOIN pg_attribute att
        ON att.attrelid = con.conrelid
       AND att.attnum = con.conkey[1]
     WHERE con.contype = 'f'
       AND con.conrelid IN ('public.purchases'::regclass, 'public.card_statements'::regclass)
       AND array_length(con.conkey, 1) = 1
       AND att.attname = 'card_id'
  ) THEN
    RAISE EXCEPTION 'card_owner_fk: ainda existe FK simples em card_id; remova-a antes de aplicar esta migration';
  END IF;
END $$;
