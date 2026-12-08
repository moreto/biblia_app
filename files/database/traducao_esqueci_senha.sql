-- Traduções do "Esqueci a senha" na tela de login (POST /v1/acesso/esqueci-senha e /v1/acesso/esqueci-senha/confirmar).
-- Idempotente: só insere chaves inexistentes.
-- Chaves já existentes reutilizadas: email, enviarCodigo, reenviarCodigo, voltarSenha, digiteCodigoEnviado,
-- informeCodigo6Digitos, novaSenha, informeNovaSenha, confirmeNovaSenha, informeConfirmacaoSenha, senhaMinimo6,
-- senhasDiferentes, alterarSenha, exibirSenha, ocultarSenha, codigoTrocaSenhaEnviado, codigoTrocaSenhaInvalido,
-- senhaAlterada, dadosInvalidos, error, ok.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('esqueciSenha', 'Esqueci a senha', 'Olvidé mi contraseña', 'Forgot password'),
  ('trocarSenhaEsquecida', 'Trocar senha esquecida', 'Cambiar contraseña olvidada', 'Reset forgotten password'),
  ('enviaremosCodigoTrocaSenha', 'Enviaremos um código para o seu e-mail. Com ele você cadastra uma nova senha.', 'Enviaremos un código a tu correo electrónico. Con él podrás registrar una nueva contraseña.', 'We will send a code to your email. Use it to set a new password.'),
  ('codigoTrocaSenha', 'Código de troca de senha', 'Código de cambio de contraseña', 'Password reset code'),
  ('senhaAlteradaFacaLogin', 'Senha alterada! Faça o login com a nova senha', '¡Contraseña cambiada! Inicia sesión con la nueva contraseña', 'Password changed! Sign in with your new password')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
