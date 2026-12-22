# Histórico de mudanças

[English](CHANGELOG.md)

## 1.0.0 (compilação 16) — Correção da rolagem e do clique duplo

Com a rolagem suave desligada, a direção invertida e a velocidade agora valem uma vez só em todos os valores do evento. O clique duplo conta pelo segundo aperto, mesmo que a soltura venha depois; antes, um clique duplo mais lento virava dois cliques simples.

## 1.0.0 (compilação 15) — Correção do ajuste de zoom de página

A chave Zoom de página e as opções dela agora ficam ligadas. A gravação copiava só os campos antigos da rolagem, então os novos voltavam ao padrão a cada gravação e o Helper nunca via o recurso ligado.

## 1.0.0 (compilação 14) — Zoom de página com a rodinha

Nos navegadores, segure Control e gire a rodinha do mouse para aumentar (para cima) ou diminuir (para baixo) a página. Ao recarregar com ⌘R, fechar ou trocar de aba, a página volta ao tamanho normal. Em Ajustes > Rolagem, o Zoom de página vem desligado e permite escolher a tecla, inverter a direção e desligar a volta automática.

## 1.0.0 (compilação 13) — Correção do ponteiro ao reconectar

A velocidade salva volta sozinha quando o mouse reconecta. O Helper guardava um cliente HID que não recebia avisos de serviço novo e continuava vendo o mouse antigo. Agora cada aplicação usa um cliente novo, as tentativas seguem por 15 segundos e o menu da barra ganhou Reaplicar velocidade do ponteiro.

## 1.0.0 (compilação 12) — Permissões do Helper

O botão Autorizar Helper abre o painel correto do macOS e mostra o Helper atual no Finder. O app tenta remover autorizações antigas do próprio Helper quando o acesso está pendente. No macOS 27.3, a checagem de remapeamento usa PostEvent e fica separada da Monitoração de Entrada.

## 1.0.0 (compilação 11) — Teclas especiais do teclado

Dez ícones de ação do Pebble K380s, gravação do sinal real, leitura HID Consumer e Consumer do fabricante, captura global e perfis por app. Nomes salvos com as regras, compatibilidade com configurações existentes e recuperação de teclas ao pausar ou desconectar. A versão permanece 1.0.0; Easy-Switch e sinais proprietários sem equivalente Quartz mantêm as limitações descritas nos READMEs.

## 1.0 — Interface nativa e controles de entrada

Permissões acessíveis após autorização, janela nativa com os dois acessos, teclado visual clicável, teclas mapeadas destacadas e controles de DPI mais claros. A confirmação de sensibilidade depende da leitura do driver. O valor de referência fica separado do valor que altera a velocidade.

Percentual de bateria Bluetooth quando informado pelo macOS, com cache e atualização sob demanda. Setas decorativas removidas dos mapeamentos.

## 1.0.0 — Atualização de sensibilidade

Predefinições e valor personalizado de DPI equivalente, referência informada pelo usuário, aviso de ponteiro pausado, reaplicação manual e confirmação da aceleração no driver. A escala de velocidade continua de 0,25× a 4×.

## 1.0.0-rc.1 — Candidata a lançamento

Nova identidade Mac Input Mapper, comunicação local autenticada, gravação de preferências com controle de concorrência, recuperação de teclas sintéticas, atalho de emergência independente e uso prioritário de APIs públicas para o ponteiro. A versão estável depende dos testes de lançamento.
