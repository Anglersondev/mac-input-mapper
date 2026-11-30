# Histórico de mudanças · Changelog

O primeiro lançamento neste repositório incorpora as correções preparadas no pacote de auditoria
1.3. O [relatório original](docs/AUDITORIA-1.3.md) documenta as causas, as correções e os casos que
dependem de validação com mouses reais.

## 1.0

### Build 11 — inicialização do ponteiro

- O Helper reaplica a velocidade e a aceleração salvas enquanto o macOS e o mouse terminam de iniciar.
- Na primeira abertura após atualizar o app, o início automático já autorizado é registrado para o novo build.
- A aba Ponteiro mostra o estado de **Abrir ao ligar o Mac** e oferece acesso a **Itens de Início** se o macOS pedir aprovação.

### Build 9 — Mouse Mapper Mac

- O nome Mouse Mapper Mac aparece no Finder, na janela, nos menus e nos avisos de permissão.
- O ZIP contém `Mouse Mapper Mac.app` com o `Mouse Mapper Mac Helper.app`.
- A atualização reaproveita os perfis e ajustes da versão anterior.

### Build 8 — auditoria de estabilidade, segurança e privacidade

### Configuração e sincronização entre os processos
- Uma única entrada inválida no `config.json` (ação desconhecida, campo com tipo errado) fazia a
  configuração inteira voltar ao padrão, e a próxima gravação apagava os ajustes. Agora a leitura
  é tolerante por campo e por item, e o arquivo ganha uma cópia `config.backup-<data>.json` antes
  de ser regravado.
- Arquivo ilegível: é copiado e trocado pelo padrão na abertura, avisando o outro processo. Antes o
  app e o Helper podiam ficar com configurações diferentes.
- Arrastar um controle deslizante gravava o arquivo e acordava o Helper a cada valor. As gravações do
  app agora são agrupadas (0,15 s) e gravadas na hora ao sair, ao trocar o idioma e antes de reler.
- Uma mudança local pendente é gravada antes de reler o arquivo do outro processo (não se perde mais).
- Saneamento de tudo que vem do disco: gatilhos impossíveis (botão esquerdo/direito, páginas HID
  desconhecidas), atalhos duplicados, perfis repetidos, velocidades fora da faixa ou NaN, idioma
  inválido, atalhos com keycode ≥ 128 ou modificadores desconhecidos, apps com caminho relativo.
- Botões com ação que não estavam na lista da tela agora aparecem, para poderem ser vistos e removidos.
- A interface avisa quando não consegue gravar os ajustes.

### Botões
- Arrastar com um botão configurado sem gesto de arrastar (ex.: só o clique duplo do botão do meio)
  voltou a funcionar: passando de 10 px, o aperto é devolvido ao app e o arraste segue normal.
- Teclas de mídia vindas do mouse (tocar/pausar, volume...) num app sem ação para elas voltaram a
  funcionar; antes eram engolidas e sumiam.
- Teclas que o mouse manda e que não estavam na tabela (teclado numérico, F13–F20, § do ISO, ¥ do
  JIS, "/?" do ABNT2) agora são reconhecidas e repassadas.
- Apertos esquecidos ao dormir (as solturas não chegam durante o repouso) são descartados.
- O leitor de botões só fica ligado quando algum botão tem ação, ou durante detecção e diagnóstico.
- Cliques sintéticos levam a contagem de clique, que alguns apps exigem.
- O motor de botões recebe tudo por injeção (ações, app da frente, relógio): agora tem testes.

### Teclado, HID e correlação
- Fechar aba, nova aba, reabrir aba, zoom e bloquear tela procuram a tecla no layout atual. Antes
  mandavam a posição do QWERTY americano: num AZERTY, "Fechar aba" virava ⌘Z (Desfazer).
- Segurar um botão do mouse que envia uma tecla fazia a repetição automática do macOS vazar para o
  app. As repetições são bloqueadas enquanto o mouse segura a tecla; um teclado comum não é afetado.
- O horário dos eventos do macOS é comparado na mesma unidade dos relatórios HID em Apple Silicon e
  Intel (nanossegundos ou ticks), com conta em 128 bits.
- Fora do diagnóstico o IOKit só entrega ao Helper valores das páginas de teclado e Consumer:
  movimento e rodinha não acordam mais a fila HID.
- Mouses identificados pelo ID do registro do IOKit; reconexões são detectadas de forma confiável.
- Um mouse removido com uma tecla apertada não deixa a tecla "presa" na correlação.

### Ponteiro
- Ao desligar o ajuste, cada mouse volta à resolução que tinha, e não mais a 400 dpi fixos.
- Valores só são gravados no driver quando mudam.
- Mouse reconectado é percebido por um aviso do IOKit, que não depende da Monitoração de Entrada e só
  existe enquanto o Mouse Fix Pro controla o ponteiro.
- `com.apple.mouse.scaling` gravado como texto (`defaults write` sem tipo) é lido corretamente.
- SIGTERM (`pkill`, saída da sessão, instaladores) passa pelo caminho normal de saída: o ponteiro
  volta aos ajustes do macOS.

### Rolagem
- Rodinhas de alta resolução mandavam frações de linha que passavam sem suavização e sem inversão
  ("direção tremendo" com a inversão ligada). Agora são tratadas, e aceleram só na proporção delas.
- Nenhum pixel se perde no arredondamento (três cliques davam 119 px em vez de 120).
- Só a troca de modificador reinicia a animação; outros bits das flags são ignorados.
- Valores absurdos de um dispositivo com defeito não derrubam o Helper.

### Helper e app de ajustes
- Duas cópias do Helper abertas juntas (login + app) saíam as duas. Agora só a mais nova sai.
- O Helper percebe na hora quando a permissão de Acessibilidade muda, sem esperar o próximo repouso.
- Comandos de outros processos são ignorados: só o app de ajustes que contém o Helper pode ligar o
  diagnóstico, iniciar a detecção ou fechá-lo. O status só é enviado com o app de ajustes aberto.
- "Abrir app" só abre pacotes de aplicativo de verdade.
- Trocar o idioma espera o Helper sair de verdade antes de reabrir (antes podia ficar sem Helper).
- Helper parado com a janela aberta: a janela mostra o estado e um botão para religar.

### Interface e acessibilidade
- VoiceOver: todos os interruptores, controles deslizantes e botões de remover têm nome; linhas de
  perfil são selecionáveis.
- Velocidade da rolagem 1,25 aparecia como "1.2×".
- Gravador de atalhos mostra setas, F1–F20, Esc etc. pelo nome.
- "Abrir ao ligar o Mac" explica quando o macOS pede aprovação e abre Itens de Início.
- O diagnóstico esconde letras e números digitados sem ⌘, ⌃ ou ⌥ (privacidade) e explica por quê.

### Ferramentas, build e CI
- Testes XCTest (`swift test`) para motor de botões, correlação HID, relógio, rolagem, ponteiro,
  configuração, arquivo, store, IPC, nomes de teclas e validação de apps.
- `hidprobe.swift`: por padrão lista só mouses e esconde o texto digitado; `--all` mostra tudo.
- `build-app.sh`: valida os plists e a versão igual entre app e Helper, verifica a assinatura, e no
  `--install` fecha os apps pelo caminho normal e espera eles saírem antes de copiar.
- CI: etapa `swift test` antes do build.

### English summary
Tolerant, sanitized settings decoding with automatic backups; settings sync fixes (throttled saves,
flush before reload, invalid-file recovery); native drag fallback for mapped buttons; media-key and
keypad passthrough; layout-aware shortcuts (AZERTY/QWERTZ/Dvorak); key auto-repeat no longer leaks
from mouse buttons; Apple Silicon/Intel timestamp handling; HID input filtering outside diagnostics;
per-mouse resolution restore; reconnect detection without Input Monitoring; high-resolution wheel
support and exact pixel totals; SIGTERM handling; duplicate-helper fix; authenticated commands
(PID + bundle path); app-bundle validation for "Open app"; diagnostics privacy; VoiceOver labels;
XCTest suite; safer build script and CI tests. Not compiled or tested in the audit environment.

## 1.2 (build 7)
Versão publicada anteriormente. Ver o histórico do Git.
