-- ATENÇÃO: executar apenas se TODOS os movimentos e lotes atuais forem de teste.
-- Preserva catálogo de artigos, limites mínimos/máximos, estados, configurações e contas.
-- Elimina todos os lotes, movimentos, correções e quantidades de teste.
-- Exportar o histórico, caso pretendam conservá-lo, antes de executar.
-- Executar uma vez, sem outros utilizadores a registar movimentos.
BEGIN;
WITH cleaned AS (
 UPDATE public.aj_state
 SET payload=jsonb_set(
      jsonb_set(
        payload,
        '{articles}',
        COALESCE(
          (SELECT jsonb_agg(artigo || '{"lots":[]}'::jsonb ORDER BY pos)
           FROM jsonb_array_elements(payload->'articles') WITH ORDINALITY AS a(artigo,pos)),
           '[]'::jsonb
        )
      ),
      '{moves}', '[]'::jsonb
    ),
    revision=revision+1,
    updated_at=now(),
    updated_by=NULL
 WHERE id=1
 RETURNING revision
)
INSERT INTO public.aj_audit(revision, changed_by)
SELECT revision,NULL FROM cleaned;
COMMIT;
-- Verificação: ambos os totais devem apresentar 0.
SELECT
 jsonb_array_length(payload->'moves') AS movimentos,
 COALESCE((SELECT sum(jsonb_array_length(a->'lots'))
           FROM jsonb_array_elements(payload->'articles') a),0) AS lotes
FROM public.aj_state WHERE id=1;
