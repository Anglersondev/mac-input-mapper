# Auditoria do Mouse Fix Pro 1.3

Relatório da auditoria completa, das correções e das melhorias feitas sobre o commit `1b15eb3`
(versão 1.2, build 7). O código resultante é a versão **1.3 (build 8)**.

## 1. Como esta auditoria foi feita, e o que ela não cobre

| Item | Situação |
|---|---|
| Leitura do código | Todo o repositório: `MouseFixShared`, `MouseFixProHelper`, `MouseFixPro`, scripts, ferramenta HID, plists, workflow, READMEs. |
| Ambiente | Contêiner Linux x86_64, **sem Mac, sem Xcode e sem toolchain Swift** (o download do Swift estava bloqueado na rede do ambiente). |
| Compilação | **Não executada.** Os 43 arquivos `.swift` passaram por um verificador de sintaxe (tree-sitter-swift, 0 erros) e por revisão manual de tipos e APIs. Erros de tipo que só o compilador pega ainda podem existir. |
| Testes | **136 testes XCTest escritos, nenhum executado aqui.** Rode `swift test` num Mac antes de publicar. |
| Hardware | Nenhum mouse, trackpad ou Mac disponível. Nada foi medido: não há números de CPU, memória ou latência neste relatório. |
| GitHub | Nada foi publicado: sem commits, push, PR ou execução de CI. |

Por isso as correções estão separadas, na seção 9, entre o que tem teste automatizado escrito e o
que depende de validação em hardware real.

## 2. Arquitetura

A arquitetura de dois processos foi mantida: o app de ajustes em SwiftUI sai quando a janela fecha e
o **Mouse Fix Pro Helper** (AppKit, sem SwiftUI) faz o trabalho. Não foram adicionadas dependências,
serviços, daemons, XPC, timers permanentes nem conexões de rede. O alvo continua macOS 13, universal
(Apple Silicon + Intel), `-Osize`.

Mudanças de estrutura, todas para isolar lógica testável sem mudar o comportamento externo:

| Arquivo | O que é |
|---|---|
| `MouseFixShared/ConfigFile.swift` (novo) | Leitura/gravação atômica do `config.json`, resultado `missing / loaded(exact) / invalid`, cópias de segurança. |
| `MouseFixShared/ConfigStore.swift` (novo, saiu de `Config.swift`) | Store compartilhado: gravação agrupada, `flush()`, `reload()` com gravação prévia, recuperação de arquivo inválido, aviso de falha. |
| `MouseFixShared/Config.swift` | Modelo com decodificação tolerante, `sanitized()` e `ActionIndex` (índice do caminho quente, testável). |
| `Helper/Core/Scheduler.swift` (novo) | Agendamento de uma vez só, injetável; os testes usam um relógio falso. |
| `Helper/Core/ButtonEngine.swift` | Recebe tudo por `Environment` (ações, app da frente, intervalo de clique duplo, executor, relógio). |
| `Helper/Core/FrontApp.swift` (novo, saiu do ButtonEngine) | Cache do app da frente por notificação. |
| `Helper/Core/HIDCorrelation.swift` | Correlação HID × Quartz e `HostTime` (relógio comum), sem estado de sistema: testável. |
| `Helper/Core/ScrollPhysics.swift` (novo) | Contas da rolagem suave, separadas dos eventos. |
| `Helper/Core/PointerMath.swift` (novo) | Contas de velocidade/resolução/aceleração do ponteiro. |
| `Helper/Core/KeyboardLayout.swift` (novo) | Keycode de um caractere no layout atual (UCKeyTranslate), consultado só quando uma ação roda. |
| `Tests/MouseFixProTests/` (novo) | Suíte XCTest, alvo `MouseFixProTests` no `Package.swift`. |

## 3. Problemas encontrados, causas e correções

Legenda da coluna Status: **T** = corrigido, com teste automatizado escrito (não executado aqui);
**H** = corrigido, precisa de validação em hardware/macOS real; **T+H** = as contas têm teste, o
efeito final depende de hardware.

### 3.1 Configuração, persistência e IPC

| # | Problema | Causa | Correção | Status |
|---|---|---|---|---|
| C1 | Uma entrada inválida no `config.json` (ação de versão futura, campo com tipo errado) zerava **toda** a configuração, e a próxima gravação apagava os ajustes do usuário. | `Codable` sintetizado: um erro em qualquer item derrubava a decodificação inteira. | Decodificação tolerante por campo (`try?` com padrão) e por item de lista (`lossyArray`), saneamento, e cópia `config.backup-<data>.json` antes da primeira regravação de um arquivo que não sobrevive intacto. | T |
| C2 | Arquivo corrompido: app e Helper caíam no padrão em memória, mas o arquivo continuava inválido; as duas cópias podiam divergir. | Falha de leitura tratada só localmente. | `ConfigStore` copia o arquivo inválido, grava o padrão e avisa o outro processo logo na abertura. | T |
| C3 | Arrastar um controle deslizante gravava o arquivo e mandava `configChanged` a cada valor; o Helper relia e reaplicava tudo dezenas de vezes por segundo. | Gravação a cada `didSet`. | No app, gravações agrupadas em 0,15 s; `flush()` ao sair, antes de trocar o idioma e antes de reler. O Helper grava na hora (só muda pelo menu). | T |
| C4 | Corrida: uma mudança local ainda não gravada era perdida quando chegava o aviso do outro processo. | `reload()` lia o disco por cima da memória. | `reload()` grava o pendente primeiro e só então lê; os dois terminam com o conteúdo do disco. | T |
| C5 | Botões com ação que não estavam em `triggers` executavam ações mas não apareciam na tela (impossível ver ou remover). | Listas independentes no arquivo. | `sanitized()` acrescenta todo gatilho mapeado (geral e perfis). | T |
| C6 | Atalhos repetidos para o mesmo uso e perfis repetidos do mesmo app, com resultados diferentes entre índice e tela. | Sem deduplicação. | Atalho: vale o último; perfil: vale o primeiro (mesma regra do índice). Identificadores com espaços são limpos; vazios, descartados. | T |
| C7 | Velocidades fora da faixa, NaN ou infinito vindos do arquivo. | Sem validação. | `clamp` com padrão para não finitos. | T |
| C8 | Idioma inválido no arquivo. | Sem validação. | Volta a `auto`. | T |
| C9 | Atalho com keycode ≥ 128 ou bits de modificador desconhecidos (ex.: Caps Lock) vindos do arquivo eram enviados como estavam. | Sem validação. | Ação descartada ou modificadores limitados a ⇧⌃⌥⌘fn, também no `ActionRunner`. | T |
| C10 | "Abrir app" abria qualquer caminho do arquivo: um script `.command` ou documento seria "aberto". O arquivo pode ser editado por qualquer processo do usuário. | Sem validação. | Só caminhos absolutos no saneamento; no Helper, só pacotes `.app` com identificador e tipo `APPL`. | T |
| C11 | Qualquer processo da sessão podia mandar comandos ao Helper (ligar diagnóstico e ler sinais HID com a permissão de Monitoração de Entrada dele, iniciar detecção, fechá-lo). | Notificações distribuídas não identificam o remetente. | O Helper confere o PID declarado: tem de ser o app de ajustes com o identificador certo **e** no caminho do pacote que contém o Helper. Limite documentado na seção 8. | H |
| C12 | O status (com nomes dos dispositivos) era espalhado pela sessão mesmo com a janela fechada. | `postStatus` incondicional. | Só envia com o app de ajustes aberto. | H |
| C13 | Comentário do IPC dizia `line`, o código usa `lines`. | Documentação desatualizada. | Corrigido. | — |

### 3.2 Botões (ButtonEngine, ActionRunner, MouseCore)

| # | Problema | Causa | Correção | Status |
|---|---|---|---|---|
| B1 | Configurar qualquer ação sem gesto de arrastar num botão (ex.: só o clique duplo do botão do meio) quebrava o arraste com ele (pan em apps de desenho, CAD, navegadores). | Todo `otherMouseDragged` de um botão apertado era engolido. | Sem gesto de arrastar, ao passar de 10 px o aperto é devolvido ao app no ponto original (evento marcado), o clique pendente sai antes, o segurar é cancelado, e o resto do arraste e a soltura passam. | T+H |
| B2 | Tecla de mídia vinda do mouse (tocar/pausar, volume) mapeada só em outro app: no app sem ação, o original sumia. | O repasse só tratava Voltar/Avançar. | Repassa como tecla de mídia (NX_KEYTYPE). | T+H |
| B3 | Teclas do mouse fora da tabela (teclado numérico, F13–F20, §, ¥, "/?" do ABNT2) apareciam como "tecla 0x…" e, sem keycode, o repasse não mandava nada. | Tabela incompleta. | Tabela ampliada (110 usos, sem chaves repetidas, todos com keycode < 128). | T |
| B4 | Apertos ficavam "presos" depois de dormir (a soltura não chega durante o repouso). | Sem tratamento de repouso. | `forgetAll()` e reset da rolagem em `willSleep`. | T+H |
| B5 | O leitor de botões ficava sempre ligado, mesmo sem nenhuma ação em botões de mouse. | Tap habilitado incondicionalmente. | Só habilitado com ação em botão (geral ou perfil), detecção, diagnóstico ou um aperto engolido esperando a soltura. | T+H |
| B6 | Cliques sintéticos sem contagem de clique eram ignorados por alguns apps. | `clickState` 0. | `clickState` 1. | H |
| B7 | Lógica de cliques impossível de testar. | Dependia de `NSEvent`, `DispatchQueue` e `ActionRunner` globais. | `Environment` injetado + `Scheduler`. 28 testes de clique, duplo, segurar, arrastar, perfis, detecção e recuperação. | T |

### 3.3 Teclado, HID e correlação

| # | Problema | Causa | Correção | Status |
|---|---|---|---|---|
| H1 | Fechar aba, nova aba, reabrir aba, zoom e bloquear tela mandavam a posição do QWERTY americano. Num AZERTY, "Fechar aba" virava ⌘Z (Desfazer); no Dvorak, ⌘W virava ⌘,. | Keycodes fixos para atalhos que os apps reconhecem pelo caractere. | `KeyboardLayout` procura a tecla que digita o caractere no layout atual (UCKeyTranslate), com o keycode antigo como reserva. Captura de tela e Consultar continuam por posição, como o macOS define. | T+H |
| H2 | Segurar um botão do mouse que envia uma tecla fazia a repetição automática do macOS vazar para o app (caracteres repetidos). | Repetições não têm relatório HID próprio, então nunca casavam. | Contagem dos sinais segurados por gatilho; repetições (`keyboardEventAutorepeat`, bit de repetição da mídia) são bloqueadas só enquanto o mouse segura. Um teclado comum nunca é bloqueado. | T+H |
| H3 | O horário do evento Quartz era comparado como nanossegundos com o horário HID, mas em Macs Apple Silicon o timestamp pode vir em ticks (41,67 ns): a janela de 12 ms falhava e o original vazava. A conversão HID usava `Double`. | Unidade ambígua. | `HostTime`: ticks → ns em 128 bits (sem estouro), e para o evento escolhe a unidade mais próxima do "agora". | T+H |
| H4 | O IOKit entregava ao Helper todo valor HID dos mouses, inclusive movimento e rodinha (centenas por segundo num mouse de 1000 Hz), só para serem descartados. | Sem filtro de valores. | `IOHIDManagerSetInputValueMatchingMultiple` com páginas de teclado e Consumer fora do diagnóstico; no diagnóstico o gerenciador é recriado sem filtro. | H |
| H5 | Identidade do dispositivo por `CFHash`: reconexão nem sempre era percebida. | Hash do objeto, não do dispositivo. | ID de registro do IOKit (`IORegistryEntryGetRegistryEntryID`). | H |
| H6 | Mouse removido com tecla apertada deixava o estado de "segurando" na correlação. | Sem limpeza. | `forget` na remoção, e cancelamento do aperto no motor de botões. | T |
| H7 | O diagnóstico registrava toda tecla de dispositivos que se declaram mouse, inclusive receptores combinados teclado+mouse (digitação ia para o log que o usuário cola em issues). | Sem filtro de privacidade. | Letras, números e pontuação sem ⌘⌃⌥ aparecem como "tecla de texto"; a detecção de botão continua reconhecendo essas teclas. | T+H |
| H8 | Ligar/desligar o diagnóstico republicava uma lista vazia de mouses, o que parecia reconexão e reaplicava o ponteiro. | Reinício do gerenciador. | Lista vazia não é publicada num reinício. | H |

### 3.4 Ponteiro (PointerManager)

| # | Problema | Causa | Correção | Status |
|---|---|---|---|---|
| P1 | Desligar o ajuste devolvia todo mouse a 400 dpi, e não à resolução que ele tinha. | Valor padrão fixo. | Resolução original guardada por ID de registro antes da primeira mudança (não registrada se já estiver no valor do app, ex. após queda do Helper). | H |
| P2 | Valores eram regravados no driver mesmo iguais. | Sem comparação. | Só grava o que mudou. | H |
| P3 | Sem Monitoração de Entrada, o monitor HID não roda e a reconexão de um mouse Bluetooth não reaplicava a velocidade. | Detecção dependia do monitor HID. | Aviso `kIOFirstMatchNotification` do IOKit (não exige permissão), ligado só enquanto o ajuste do ponteiro está ativo. | H |
| P4 | `com.apple.mouse.scaling` gravado como texto (`defaults write` sem tipo) era ignorado. | Leitura só como `Double`. | `PointerMath.systemAcceleration` aceita número ou texto. | T |
| P5 | SIGTERM (`pkill`, saída da sessão, instaladores) matava o Helper sem devolver o ponteiro ao macOS. | Sinal sem tratamento. | `DispatchSourceSignal` → `NSApp.terminate` → `restore()`. | H |

### 3.5 Rolagem (ScrollEngine, ScrollPhysics)

| # | Problema | Causa | Correção | Status |
|---|---|---|---|---|
| S1 | Rodinhas de alta resolução mandam frações de linha com o campo inteiro em 0: esses eventos passavam sem suavização e **sem inversão**, misturados aos invertidos ("direção tremendo"). | Só o campo inteiro era lido. | Lê o delta fracionário quando o inteiro é 0. | T+H |
| S2 | Com S1, cada fração contaria como um giro rápido e a aceleração chegaria a 5× num giro lento. | Aceleração por evento. | A aceleração cresce na proporção do pedaço. | T |
| S3 | Pixels perdidos: as frações que sobravam no fim eram descartadas (3 cliques = 119 px). | Truncamento no último quadro. | O último pedaço arredonda o acumulado. | T |
| S4 | Qualquer bit diferente nas flags (não só modificadores) reiniciava a animação. | Comparação das flags inteiras. | Só ⇧⌃⌥⌘fn contam. | H |
| S5 | Valores absurdos de um dispositivo com defeito podiam derrubar o Helper na conversão para `Int32`. | `Int32(_:)` de um `Double` fora da faixa encerra o processo. | Conversão saturada e à prova de NaN. | T |
| S6 | O primeiro giro depois de um reset podia contar como giro rápido. | `lastTick = 0`. | `lastTick` opcional. | T |

### 3.6 Ciclo de vida do Helper e do app

| # | Problema | Causa | Correção | Status |
|---|---|---|---|---|
| L1 | Duas cópias do Helper abertas juntas (login + app) viam uma à outra e **as duas** saíam, deixando o mouse sem Helper. | Regra "se existe outra, saio". | Sai só a mais nova (data de abertura, PID como desempate). A cópia que sai nem lê a configuração. | H |
| L2 | Trocar o idioma reabria a janela após um atraso fixo: se o Helper demorasse mais para sair, a janela nova o encontrava, não abria outro, e ficava sem Helper. | Atraso fixo. | Espera o Helper sair de verdade (com limite de 3 s) antes de reabrir; grava a configuração antes. | H |
| L3 | Religar/reiniciar o Helper durante uma reabertura criava corridas. | Sem guarda. | `launchHelper`/`restartHelper` ignoram chamadas durante a reabertura. | H |
| L4 | Helper fechado pelo menu ou caído com a janela aberta: a janela continuava como se estivesse tudo bem. | Estado não exposto. | Cartão "O Mouse Fix Pro Helper não está rodando" com botão para religar. | H |
| L5 | Permissão de Acessibilidade revogada com a janela fechada só era percebida no próximo repouso. | Sem observador. | Observa `com.apple.accessibility.api` e reavalia as permissões. | H |
| L6 | App de ajustes encerrado por SIGTERM perdia a última gravação agrupada. | Sem tratamento. | SIGTERM → saída normal → `flush()`. | H |

### 3.7 Interface, acessibilidade e localização

| # | Problema | Correção | Status |
|---|---|---|---|
| U1 | Velocidade da rolagem 1,25 aparecia como "1.2×" (`%.2g`). | `%.3g`. | H (visual) |
| U2 | VoiceOver: interruptores com rótulo vazio, controles deslizantes sem nome/valor, lixeiras sem nome, linhas de perfil não acionáveis. | Rótulos em todos, ícones decorativos ocultos, linhas com ação e estado selecionado. | H (VoiceOver) |
| U3 | "Abrir ao ligar o Mac" falhava em silêncio quando o macOS pedia aprovação. | Aviso, mensagem de erro e botão "Abrir Itens de Início". | H |
| U4 | Falha ao gravar os ajustes era invisível. | Aviso na janela. | T (estado) + H (visual) |
| U5 | Gravador de atalhos mostrava caracteres privados do Unicode para setas e teclas F. | Nomes legíveis (`KeyNames.specialName`). | T |
| U6 | Diagnóstico não explicava o que fica oculto. | Nota de privacidade. | — |

Todos os textos novos foram escritos em português e inglês pelo mesmo mecanismo `L(pt, en)` já usado.

### 3.8 Ferramentas, build e CI

| # | Problema | Correção |
|---|---|---|
| T1 | `Tools/hidprobe.swift` registrava, por padrão, todas as teclas de todos os dispositivos (keylogger acidental em logs colados em issues). | Por padrão só mouses e texto oculto; `--all` mostra tudo. |
| T2 | `build-app.sh` não validava os plists nem a versão igual entre app e Helper (o app troca um Helper de outro build), e o `--install` copiava enquanto os apps ainda saíam. | `plutil -lint`, conferência de versão, `codesign --verify`, saída pelo caminho normal e espera antes de copiar. |
| T3 | CI sem testes. | Etapa `swift test` no job `build`. |
| T4 | Versão. | 1.3 (build 8) nos dois plists; o build novo faz o app substituir um Helper antigo. |

## 4. Segurança e privacidade

- Nenhuma telemetria, analytics, publicidade, rastreamento ou conexão de rede foi adicionada (o
  código não usa `URLSession` nem sockets; os únicos links são os que o usuário clica).
- Nenhuma permissão nova: continuam Acessibilidade e Monitoração de Entrada (ou Controle do
  Dispositivo no macOS 27). A assinatura continua igual (ad-hoc ou `SIGN_IDENTITY`, hardened runtime);
  o projeto não usa arquivo de entitlements.
- Comandos ao Helper só do app de ajustes que o contém (C11); status só com o app aberto (C12).
- Diagnóstico e `hidprobe` não registram texto digitado (H7, T1).
- "Abrir app" só abre aplicativos (C10); atalhos do arquivo limitados (C9).
- Configuração inválida nunca é sobrescrita sem cópia (C1, C2).
- O pacote final não contém credenciais, certificados, chaves nem dados pessoais (verificado no ZIP).

## 5. Desempenho e leveza

Nenhuma medição foi feita (não havia Mac). Efeitos esperados, por construção:

- **Menos trabalho por evento de entrada**: o Helper deixa de receber valores HID de movimento e
  rodinha fora do diagnóstico (H4) e o tap de botões fica desligado sem ações em botões (B5).
- **Menos gravações e releituras** durante ajustes na janela (C3).
- **Nada novo rodando parado**: os únicos agendamentos novos são de uma vez só (reaplicar o
  ponteiro após reconexão, 0,3/1,5/4 s; reavaliar permissões 0,5 s após o aviso do sistema). O
  observador de reconexão só existe com o ajuste do ponteiro ligado. A consulta de layout de
  teclado roda só quando uma ação de atalho roda.
- O caminho quente de cada clique continua consultando só dicionários (`ActionIndex`).

Para medir: Monitor de Atividade (CPU e memória do Helper parado e com um mouse de 1000 Hz em
movimento), antes e depois, e o valor de memória que a aba Geral mostra.

## 6. Testes

`swift test` (alvo `MouseFixProTests`, depende de `MouseFixShared` e `MouseFixProHelper`).
**Estado: escritos, não executados neste ambiente.**

| Arquivo | Testes | Cobre |
|---|---|---|
| `ButtonEngineTests.swift` | 28 | clique, duplo (janela ≤ 0,3 s e menor do sistema), segurar, arrastar (direção, limiar, direção sem ação), arraste nativo, perfis por app, "não fazer nada", HID de outro app, detecção, aperto duplicado, reset/repouso/remoção, dois botões juntos |
| `HIDCorrelationTests.swift` | 19 | teclado comum nunca bloqueado, janela de 12 ms, um bloqueio por relatório, fase/código, repetição automática, dois dispositivos, remoção, expiração, limite da fila; `HostTime` Intel/Apple Silicon, 128 bits, saturação, unidade do evento |
| `ScrollTests.swift` | 17 | 40 px por clique, nenhum pixel perdido, inversão, velocidade, frações, aceleração e teto, primeiro giro, alta resolução, troca de direção, reset, valores absurdos, desaceleração; `ScrollEngine` sem suavização (inversão, velocidade lenta, contínuo intacto) |
| `PointerMathTests.swift` | 9 | 0,25×–4×, resolução monotônica e na faixa do driver, aceleração 0–3, ponto fixo, leitura de `com.apple.mouse.scaling` |
| `ConfigTests.swift` | 26 | ida e volta, arquivo da 1.2, ação desconhecida, tipos errados, faixas, chaves novas, JSON inválido, perfis, saneamento completo e idempotente, `ActionIndex`, validade de gatilhos, formato JSON estável |
| `ConfigStoreTests.swift` | 22 | `ConfigFile` (ausente, exato, inválido, reparado, cópia de segurança), `ConfigStore` (não cria arquivo à toa, recuperação, cópia só uma vez, gravação agrupada, `flush`, `reload`, falha de gravação, índice, edição), IPC (status, PID, caminhos) |
| `KeyAndActionTests.swift` | 15 | tabela de teclas, atalhos válidos para toda tecla conhecida, modificadores, privacidade, nomes especiais, mídia, validação de pacote `.app`, layout de teclado |

Os testes de `ScrollEngine` criam `CGEvent` sem postá-los e se marcam como pulados (`XCTSkip`) se a
máquina não permitir criar eventos. Nenhum teste precisa de permissão, mouse ou rede, e nenhum teste
existente foi desativado (não havia testes antes).

## 7. Builds e compatibilidade

- **Builds: não executados aqui.** Comandos: `swift build -c release`, `UNIVERSAL=1 ./scripts/build-app.sh`, `./scripts/build-app.sh --install`.
- macOS 13+ mantido (`platforms: [.macOS(.v13)]`, `LSMinimumSystemVersion` 13.0). APIs novas usadas e
  sua disponibilidade: `IOHIDManagerSetInputValueMatchingMultiple` (10.5), `IORegistryEntryGetRegistryEntryID`
  (10.6), `kIOMainPortDefault` (12.0), `SMAppService.openSystemSettingsLoginItems()` (13.0),
  `UCKeyTranslate`/TIS (Carbon, 10.x), `DispatchSourceSignal`. `IOHIDServiceClientGetRegistryID` é
  carregada por `dlsym` e opcional, como as outras funções privadas que o app já usava.
- Apple Silicon e Intel: `HostTime` trata os dois timebases; o build universal não mudou.
- Nenhuma dependência nova; `Package.swift` só ganhou o alvo de testes.
- Workflow: o job `compatibility` usa `runs-on: xcode-27`, um rótulo que não pude verificar. Se ele não
  existir na sua conta, o job fica na fila e o `publish` (que depende dele) nunca roda.

## 8. Limitações e o que depende de hardware

- Suporte a mouses não é universal: protocolos proprietários (ex.: HID++ da Logitech, softwares de
  fabricante) e botões que não geram sinal HID padrão continuam fora de alcance.
- A autenticação dos comandos (C11) confere o PID **declarado** na notificação: um processo do mesmo
  usuário poderia declarar o PID do app de ajustes enquanto ele está aberto. Uma garantia forte
  exigiria XPC com requisito de assinatura, ou seja, um serviço novo; ficou fora por respeitar a
  restrição de não adicionar serviços.
- O caminho global legado (`IOHIDSetCFTypeParameter` de `HIDPointerResolution`) foi mantido como
  estava. Em algumas versões do macOS ele pode afetar o trackpad; não deu para verificar sem hardware.
- Perfis por app seguem o app da frente, não a janela sob o ponteiro.
- Se o Helper cair com a janela fechada, ele só volta no próximo login ou ao abrir o app (não há
  serviço de vigilância, por decisão de leveza).
- Se app e Helper gravarem no mesmo instante (só o "Ativado" do menu grava no Helper), vale a última
  gravação; os dois convergem para o mesmo arquivo.

### Roteiro de validação em hardware (antes de publicar)

1. `swift test` e `UNIVERSAL=1 ./scripts/build-app.sh` sem erros, num Mac Apple Silicon e num Intel se possível.
2. Botão do meio só com clique duplo: arrastar em Figma/navegador move a tela; clique duplo executa a ação.
3. Botão lateral que envia tecla (ex.: UGREEN): mapeado → ação; segurado → sem repetição no editor de
   texto; teclado de verdade com a mesma tecla funciona normal durante o uso do mouse.
4. Tecla de mídia do mouse sem ação no app da frente: tocar/pausar continua funcionando.
5. Layout AZERTY ou Dvorak: "Fechar aba" fecha a aba no Safari.
6. Rodinha de alta resolução (ex.: Logitech MX) com inversão: direção estável, velocidade natural.
7. Ponteiro sem aceleração em 2×, desligar o ajuste: volta à velocidade original; desconectar e
   reconectar o mouse Bluetooth: o ajuste volta sozinho, com e sem Monitoração de Entrada.
8. `pkill MouseFixProHelper`: o ponteiro volta ao padrão do macOS.
9. Revogar a Acessibilidade com a janela fechada: o Helper para de interceptar logo em seguida.
10. Trocar o idioma: a janela reabre e o Helper volta.
11. VoiceOver na janela: todos os controles têm nome.
12. Corromper `~/Library/Application Support/MouseFixPro/config.json`: aparece a cópia `config.backup-…json` e os dois processos usam o padrão.
13. Activity Monitor: CPU do Helper parado e com o mouse em movimento.

## 9. Resultado por categoria

### Corrigido e testado
Nenhum item pode ser declarado "testado" em sentido estrito: os testes foram escritos, mas não
executados (seção 1). Os itens abaixo estão **corrigidos e cobertos por testes automatizados
escritos**, que precisam passar no `swift test`:
C1–C10, B3, B7, H6, P4, S2, S3, S5, S6, U5, e a lógica de B1, B2, B4, B5, H1, H2, H3, H7, S1
(itens T+H na seção 3).

### Corrigido sem validação em hardware real
C11, C12, B1, B2, B4, B5, B6, H1, H2, H3, H4, H5, H7, H8, P1, P2, P3, P5, S1, S4, L1–L6, U1–U4,
T1–T4 (o script e o workflow não foram executados).

### Analisado sem necessidade de alteração
- `EventTap.swift`: ignora eventos marcados, reativa o tap depois de timeout, retém corretamente os eventos novos.
- `Permissions.swift` e `PermissionSettings.swift`: pedidos e painéis por versão do macOS.
- `Lang.swift`: idioma lido uma vez, traduções lado a lado; mantido.
- Transporte IPC por notificações distribuídas: mantido (sem servidor e sem custo parado).
- Timer da rolagem suave: já existia só durante a animação.
- Ações de Dock/Mission Control (`CoreDockSendNotification` com reserva).
- Job `publish` do workflow: confere tag, commit e asset antes de publicar.
- `Package.swift` (`-Osize`, alvos) e `.gitignore`.

### Não resolvido (com justificativa)
- **Compilação e testes não executados**: ambiente sem Mac nem toolchain Swift.
- **Medições de desempenho**: sem hardware; nenhum número foi inventado.
- **Autenticação forte do IPC**: exigiria XPC (serviço novo), fora das restrições.
- **Caminho global de resolução e trackpad**: mantido como estava, depende de teste em hardware.
- **Rótulo `xcode-27` do CI**: não verificável daqui; conferir nas configurações de runners.
- **Mouses com protocolo proprietário**: fora do escopo do app.
- **Reinício automático do Helper caído com a janela fechada**: exigiria um serviço residente.
