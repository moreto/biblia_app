-- Traduções da dica de voz melhor no iOS/iPadOS (tela "Voz da narração"), mostrada quando o idioma escolhido não
-- tem voz de alta qualidade baixada. Idempotente: só insere chaves inexistentes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('vozMelhorTitulo', 'Quer uma voz mais natural?', '¿Quieres una voz más natural?', 'Want a more natural voice?'),
  ('vozMelhorIos',
   'Baixe uma voz Melhorada ou Premium em Ajustes > Acessibilidade > Conteúdo Falado > Vozes > Português (Brasil). Depois, volte aqui e escolha a nova voz.',
   'Descarga una voz Mejorada o Premium en Ajustes > Accesibilidad > Contenido leído > Voces > Portugués (Brasil). Después, vuelve aquí y elige la nueva voz.',
   'Download an Enhanced or Premium voice in Settings > Accessibility > Spoken Content > Voices > Portuguese (Brazil). Then come back here and choose the new voice.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
