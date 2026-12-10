<img src="Resources/AppIcon.png" alt="Ícone do Mac Input Mapper com símbolos de teclado e mouse" width="88" height="88">

# Mac Input Mapper – Remapeador grátis de mouse e teclado para Mac

Remapeie os botões laterais do mouse e as teclas especiais no macOS. Crie atalhos globais e perfis por aplicativo, dê zoom nas páginas com Control + rodinha e ajuste a rolagem suave e a sensibilidade em DPI, num app nativo, grátis e de código aberto para Macs Apple silicon e Intel.

[![Compilação e testes no macOS](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml/badge.svg)](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml) [![Licença MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) [![macOS 13 ou posterior](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#requisitos-do-sistema)

**[Baixar para macOS](https://github.com/Anglersondev/mac-input-mapper/releases/latest)** · [English](README.md) · [Português (Brasil)](README.pt-BR.md) · [Apoiar o desenvolvimento](https://pixgg.com/Anglerson)

**Versão atual — 1.0.0 (compilação 15).** Esta versão usa assinatura ad hoc e ainda não foi notarizada. A validação de hardware, a assinatura Developer ID e a notarização estão na [lista de verificação do lançamento](docs/RELEASE.md).

![Ajustes nativos do Mac Input Mapper com mapeamento de botões e um mouse Bluetooth conectado](docs/media/mouse.png)

## O que é o Mac Input Mapper?

O Mac Input Mapper reúne a personalização de mouse e teclado em um aplicativo nativo para macOS. Transforme um botão extra em atalho, atribua uma tecla física a uma ação do sistema, ajuste a rolagem e configure o movimento do ponteiro na mesma janela.

O aplicativo foi escrito em Swift com interface SwiftUI. Um Helper nativo separado trata as entradas em segundo plano. Ao fechar os ajustes, a interface encerra e o Helper continua aplicando as regras. O idioma padrão é inglês, com Português (Brasil) disponível nas configurações.

Use o app para criar atalhos do dia a dia, dar ações diferentes ao mesmo botão conforme o aplicativo ativo ou personalizar dispositivos USB e Bluetooth usando os sinais que o macOS disponibiliza.

## Recursos

| Recurso | Controles disponíveis |
| --- | --- |
| Remapeamento de botões do mouse | Atribua atalhos, ações do sistema e navegação aos botões extras |
| Remapeamento de teclado | Detecte uma tecla física, especial ou combinação e atribua uma ação global ou por aplicativo |
| Atalhos personalizados | Configure combinações de teclado para entradas compatíveis de mouse e teclado |
| Gestos do mouse | Configure clique duplo, pressão longa e gestos de arrastar |
| Rolagem suave | Ajuste a fluidez, a velocidade e a direção da rodinha |
| Zoom de página com a rodinha | Segure Control, Option ou Command e gire a rodinha para dar zoom no Safari, Chrome, Firefox, Edge, Arc e Brave |
| Aceleração e DPI do mouse | Desligue a aceleração, defina a sensibilidade em DPI equivalente e reaplique sozinho quando o mouse reconecta |
| Perfis por aplicativo | Aplique mapeamentos diferentes quando um app específico estiver ativo |
| Ações do sistema e de janelas | Capturas de tela, mídia, volume, navegação entre mesas e organização de janelas |
| Uso em segundo plano | Inicie o Helper no login e escolha se o ícone aparece na barra de menus |
| Idiomas | English e Português (Brasil) |
| Bateria dos dispositivos | Percentuais Bluetooth informados pelo macOS, com cache e atualização sob demanda |

## Personalização do mouse

Abra **Mouse**, selecione um dispositivo conectado e use **Detectar botão** para identificar uma entrada compatível. Selecione a ação atual para abrir o catálogo com busca.

Você pode configurar um botão lateral para Voltar ou Avançar, usar o botão do meio para Mission Control e dar outro atalho a uma pressão longa ou gesto de arrastar. As ações de clique duplo e pressão longa ficam no mesmo mapeamento. Os perfis por aplicativo permitem que um botão se comporte de maneiras diferentes no navegador, editor ou outro programa.

## Remapeamento de teclado e atalhos

Abra **Teclado** e clique em uma tecla do teclado visual para abrir o catálogo de ações. As teclas mapeadas ficam destacadas. Use **Detectar tecla** para teclas especiais, combinações ou outro layout físico, escolha a ação e teste no programa em que deseja usar o mapeamento.

O catálogo inclui captura de tela, reprodução de mídia, volume, bloqueio de tela, atalhos do navegador, organização de janelas, abertura de app ou URL e inserção de textos cadastrados por você. A busca permite encontrar uma ação pelo nome.

As regras globais seguem o sinal de entrada. Teclados que enviam o mesmo sinal compartilham esse mapeamento. O remapeamento de modificadores isolados fica fora do conjunto de entradas compatíveis desta candidata. Confira a [compatibilidade](#dispositivos-e-compatibilidade) antes de escolher um uso dependente de hardware específico.

![Ajustes nativos de teclado do Mac Input Mapper com teclas clicáveis e mapeamentos destacados](docs/media/keyboard.png)

### Teclas especiais Logitech e captura global

Em **Teclado › Teclas especiais**, clique no ícone (mostrar mesa, buscar, voltar, ditado, emoji, câmera, reprodução ou volume), pressione essa tecla no teclado **sem Fn** e escolha a ação. O app grava o sinal recebido, sem presumir que a câmera seja F9. O nome do ícone fica salvo com a regra e o sinal real aparece como **Detectado**. **Detectar tecla** aceita qualquer tecla ou combinação compatível, sem filtro por marca.

Volume, reprodução e brilho usam uma identidade de mídia única do macOS, para não disparar duas vezes por HID e Quartz. Códigos estendidos de teclas do macOS também são aceitos na detecção, sem exigir que estejam na tabela ANSI/F1–F12.

O Helper lê as páginas HID Consumer e Consumer do fabricante (`0xFF0C`, anunciada pelo K380s), além de eventos de teclado e mídia do macOS. Letras e números não são lidos pelo novo monitor HID. A gravação pode continuar em outro aplicativo; mude o foco com o mouse para não gravar o atalho usado para trocar de janela.

As regras criadas na aba Teclado são globais, funcionam com os ajustes fechados e podem receber exceções em **Por app**. Teclados que enviam o mesmo sinal compartilham a regra. As entradas HID de mouse continuam independentes das teclas especiais.

No [Pebble Keys 2 K380s](https://support.logi.com/hc/en-us/articles/16170851777047-Getting-Started-Pebble-Keys-2-K380s), **Fn + Esc** alterna entre os ícones e F1–F12. **1/2/3 (Easy-Switch)** trocam o dispositivo Bluetooth; não fazem parte das dez teclas de ação personalizáveis. O app não altera esse comportamento do firmware.

As ações de captura enviam o atalho nativo do macOS e respeitam o destino configurado no sistema. Os sinais proprietários sem equivalente Quartz conhecido podem ser detectados sem que seja possível bloquear a função original. Confira o Diagnóstico e teste a tecla física, repetição, reconexão e perfis antes de depender do mapeamento. A compilação 15 traz o zoom de página com tecla + rodinha nos navegadores e a reaplicação da velocidade do ponteiro quando o mouse reconecta.

## Rolagem suave e aceleração do mouse

Em **Ponteiro**, preencha **DPI físico de referência** e escolha uma predefinição de DPI equivalente ou informe um valor personalizado e clique em **Aplicar**. Os botões de velocidade e o controle deslizante permitem ajuste direto de 0,25× a 4×. A mensagem **Aplicado ao mouse** aparece após o Helper conferir as propriedades do driver para a velocidade selecionada. **Reaplicar** tenta aplicar os ajustes atuais novamente.

A referência descreve o DPI já selecionado fisicamente no mouse. Editá-la atualiza os valores de DPI equivalente exibidos, mantendo a velocidade atual. Escolha uma predefinição ou aplique um valor desejado para mudar a velocidade. A sensibilidade constante em DPI equivalente usa aceleração desligada.

![Ajustes de ponteiro do Mac Input Mapper com predefinições de DPI por software, valor personalizado e confirmação do driver](docs/media/pointer.png)

Em **Rolagem**, ajuste a velocidade, a direção e a suavização da rodinha.

### Zoom nas páginas com Control + rodinha

Ative **Rolagem › Zoom de página**, segure Control e gire a rodinha no navegador: para cima aumenta, para baixo diminui. Dá para escolher Control, Option ou Command, inverter a direção e fazer a página voltar ao tamanho normal ao recarregar, fechar ou trocar de aba. Funciona só com a rodinha do mouse; o trackpad continua com o gesto de pinça. Se o Zoom de Acessibilidade do macOS também usa Control com a rodinha, desligue-o ou escolha outra tecla. Em **Ponteiro**, configure a velocidade e a aceleração. O rastreamento linear depende de o driver aceitar os controles necessários.

O Helper reaplica os ajustes salvos durante sua inicialização, ao retomar a sessão e ao reconectar o mouse. Ative **Geral › Abrir ao ligar o Mac** para iniciar sem abrir os ajustes. A velocidade após sair e entrar na sessão continua sendo um item de validação física desta candidata.

## Download e instalação

1. Baixe **MacInputMapper-1.0.0.dmg** (ou o ZIP) na [versão mais recente](https://github.com/Anglersondev/mac-input-mapper/releases/latest).
2. Abra o DMG e arraste o **Mac Input Mapper** para **Aplicativos**, depois abra o app. Com o ZIP, extraia e mova o app para Aplicativos.
3. Em **Permissões**, use **Autorizar Helper** ao lado do acesso necessário e autorize o **Mac Input Mapper Helper** nos Ajustes do Sistema.
4. Crie um mapeamento em **Mouse** ou **Teclado**. Uma configuração nova começa pausada. Use o botão de reprodução da barra lateral para ativar.
5. Ative **Geral › Abrir ao ligar o Mac** para iniciar o Helper automaticamente. Autorize em Itens de Início do macOS se o sistema solicitar.

A versão usa assinatura ad hoc e ainda não passou por notarização. Confira as notas da versão e os avisos de segurança do macOS antes de instalar. Cada download tem um arquivo SHA-256. Coloque o download e o `.sha256` na mesma pasta e execute nela o comando correspondente.

```sh
shasum -a 256 -c MacInputMapper-1.0.0.dmg.sha256
shasum -a 256 -c MacInputMapper-1.0.0.zip.sha256
```

### Atualização do Pulso ou Mouse Mapper Mac

O Mac Input Mapper mantém os identificadores de bundle e o diretório de configuração do Pulso para reaproveitar os perfis existentes. Em uma configuração nova, importa os ajustes do Mouse Mapper Mac quando disponíveis. Uma mudança da identidade de assinatura pode exigir nova autorização de permissões.

Deixe um remapeador ativo durante os testes para evitar ações duplicadas. A [política de privacidade](PRIVACY.md) explica onde ficam as configurações e os textos cadastrados para uso em ações.

## Permissões do macOS

| Permissão | Finalidade |
| --- | --- |
| Remapeamento | Permite ao Helper modificar entradas e executar atalhos. O nome do painel depende da versão do macOS. |
| Monitoração de Entrada | Permite ler teclas especiais e botões compatíveis que enviam sinais de teclado, mídia ou HID. |
| Itens de Início | Inicia o Helper no login quando você ativa a inicialização automática |

**Autorizar Helper** abre o painel correspondente e mostra a cópia atual no Finder. Se o Helper informou que o acesso falta, o app tenta limpar os registros antigos desse acesso para o próprio Helper. Nos Ajustes do Sistema, use **Adicionar (+)** e confirme com Touch ID ou senha se solicitado. Use **Copiar caminho** e **⇧⌘G** no seletor de arquivos para localizar a cópia atual.

No macOS 27.3, o acesso de remapeamento de apps comuns fica em **Ignorar Proteção do Sistema e dos Apps**. A Monitoração de Entrada continua separada. Limitar o controle a apps específicos pode restringir o remapeamento global. [Mudanças da Apple no macOS 27.3](https://developer.apple.com/news/?id=oqng0zjk)

## Requisitos do sistema

| Componente | Requisito |
| --- | --- |
| Sistema operacional | macOS 13 Ventura ou posterior |
| Processador | Apple silicon ou Intel, com as duas arquiteturas no arquivo Universal |
| Dispositivos | Entradas compatíveis de mouse e teclado USB ou Bluetooth disponíveis no macOS |
| Ferramentas de compilação | Swift 5.9 ou posterior e SDK do macOS. Xcode com XCTest para os testes |

O alvo mínimo de compilação é macOS 13. A CI compila e testa no macOS 15 em Apple silicon e Intel. Os testes físicos e a execução em macOS 13 fazem parte dos critérios para o lançamento estável.

## Dispositivos e compatibilidade

O resumo do dispositivo mostra a bateria Bluetooth quando o macOS informa o percentual. A leitura fica em cache por cinco minutos e pode ser atualizada manualmente com os ajustes abertos. A consulta roda fora da thread da interface. O Helper não monitora a bateria continuamente. A verificação local retornou 100% para o Pebble K380s e nenhum valor para o UGREEN BLE Mouse. Quando o sistema não informa o valor, o app mostra **Bateria indisponível**.

O Mac Input Mapper trata cliques comuns, sinais de teclado e entradas HID compatíveis pelas interfaces do macOS. Durante a auditoria local, a detecção reconheceu um Logitech Pebble K380s e um UGREEN BLE Mouse.

A disponibilidade dos botões depende do que o macOS e o driver expõem. Controles de firmware, recursos proprietários, iluminação e gestos multitouch exigem suporte específico. Teclados físicos ANSI, ISO e ABNT2, reconexão Bluetooth e desconexão durante um remapeamento estão na [matriz de validação](docs/RELEASE.md).

## Desempenho, privacidade e segurança

A interface e o motor de entrada são processos nativos separados. Fechar os ajustes libera a interface e deixa o Helper tratando as entradas configuradas. O pacote Swift não declara dependências externas de execução.

As entradas são processadas localmente. A digitação comum não é registrada e o app não tem serviço de telemetria. Mapeamentos, textos cadastrados e preferências ficam no Mac. O diagnóstico opcional funciona sob demanda e usa o canal local autenticado entre a interface e o Helper.

A candidata acrescenta autenticação do código no IPC, transações serializadas de configuração, backup obrigatório antes de recuperar arquivos inválidos e controle compartilhado de teclas sintéticas. Consulte a [auditoria técnica](docs/AUDIT.md), a [política de privacidade](PRIVACY.md) e a [política de segurança](SECURITY.md) para conhecer as evidências e limitações.

## Estado da validação

A suíte atual cobre entradas, recuperação de configurações, gravações concorrentes, conversão de DPI equivalente, confirmação do ponteiro e leitura de bateria. O GitHub Actions executa XCTest, compilação Universal e empacotamento em Intel e Apple silicon. [Consulte os resultados do código atual](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46704078312).

A interface nativa foi conferida em um Mac Apple silicon. Selecionar 3200 DPI equivalente com referência de 1600 aplicou velocidade 2× e a resolução esperada no driver. Selecionar 1600 restaurou 1×. A autorização da atualização e o teste físico de atalhos serão concluídos pelo usuário após a instalação manual. Medições durante entrada ativa, logout/login e a matriz completa de dispositivos continuam nos [critérios de lançamento](docs/RELEASE.md).

## Comparação de ferramentas de mouse e teclado para Mac

O Mac Input Mapper reúne botões do mouse, regras de teclado, rolagem e controle de ponteiro. Ao compará-lo com Logi Options+, Karabiner-Elements, Mac Mouse Fix, LinearMouse, BetterMouse ou SteerMouse, confira as entradas e funções do seu dispositivo, as permissões necessárias e o estado atual da versão de cada app.

No Mac Input Mapper, a tabela de recursos descreve os controles implementados. A seção de compatibilidade e a auditoria documentam os limites da candidata.

## Perguntas frequentes

### O Mac Input Mapper é gratuito e de código aberto?

Sim. O código está disponível sob a [licença MIT](LICENSE). As doações são opcionais.

### Posso usar um botão do mouse como atalho do teclado?

Sim. Selecione uma entrada compatível em **Mouse**, abra a ação e configure um atalho. Use um perfil por aplicativo para mudar o comportamento naquele programa.

### Como desligar a aceleração do mouse no macOS?

Abra **Ponteiro** e ative os controles personalizados. O rastreamento linear depende do driver. Teste o resultado com seu dispositivo e versão do macOS.

### Como usar os botões laterais do mouse no Mac?

Abra **Mouse**, use **Detectar botão**, aperte o botão lateral e escolha **Voltar**, **Avançar** ou qualquer atalho. O app também lê botões laterais que chegam como tecla de mídia ou atalho de teclado, comum em mouses Bluetooth mais simples.

### Como dar zoom nas páginas com Control + rodinha no Mac?

Ative **Rolagem › Zoom de página**. Segure Control e gire a rodinha para cima para aumentar e para baixo para diminuir, no Safari e em outros navegadores.

### Como mudar o DPI ou a sensibilidade do mouse no Mac?

O DPI é do hardware do mouse, mas dá para mudar a sensibilidade efetiva. Em **Ponteiro**, informe o DPI selecionado no mouse e escolha um DPI equivalente, como 800, 1600 ou 3200. O app desliga a aceleração e reaplica a velocidade depois do repouso ou quando o mouse reconecta.

### Funciona com qualquer mouse e teclado?

O suporte depende dos sinais que o dispositivo disponibiliza ao macOS. A seção de compatibilidade apresenta o escopo e os testes físicos pendentes.

### O aplicativo precisa ficar aberto?

O Helper precisa continuar em execução para aplicar as regras. Você pode fechar os ajustes, ativar a inicialização automática e escolher se deseja mostrar o ícone na barra de menus.

### Como pausar os mapeamentos rapidamente?

Pressione **Control + Option + Shift + Command + Esc** (**⌃⌥⇧⌘ Esc**) ou use o controle de pausa nos ajustes. Reabra os ajustes pelo Spotlight se o ícone da barra de menus estiver oculto. O teste físico do atalho de emergência está na lista de validação.

### Onde relato um problema?

Abra um [relato de bug](https://github.com/Anglersondev/mac-input-mapper/issues/new?template=bug.md) com versão do macOS, modelo do dispositivo, conexão USB ou Bluetooth, estado das permissões e passos para reproduzir. Revise os diagnósticos antes de compartilhá-los.

## Compilar a partir do código

```sh
git clone https://github.com/Anglersondev/mac-input-mapper.git
cd mac-input-mapper
./scripts/build-app.sh
```

O resultado fica em `build/Mac Input Mapper.app`. Use os comandos abaixo para compilar o app Universal, rodar os testes ou gerar o arquivo da candidata.

```sh
UNIVERSAL=1 ./scripts/build-app.sh
swift test
./scripts/package.sh 1.0.0
./scripts/dmg.sh
```

Builds locais usam assinatura ad hoc. Defina `SIGN_IDENTITY` com um certificado válido para manter uma identidade consistente. As instruções de Developer ID e notarização estão no [guia de distribuição](docs/RELEASE.md). Guarde as credenciais fora do repositório.

## Contribuir

Relatos de bugs, resultados com dispositivos, correções de tradução e contribuições focadas são bem-vindos. Comece pelo [guia de contribuição](CONTRIBUTING.md), [código de conduta](CODE_OF_CONDUCT.md) e [changelog](CHANGELOG.md). Use a [política de segurança](SECURITY.md) para comunicar vulnerabilidades.

## Licença e créditos

O Mac Input Mapper usa a [licença MIT](LICENSE). O motor de mouse vem do [Mouse Mapper Mac](https://github.com/Anglersondev/mac-input-mapper/tree/3827497ac287d4b9efab3d2e608b7a089a20d595). A geometria de organização de janelas foi adaptada do [Rebind](https://github.com/Blinks44/rebind), com o aviso MIT preservado em [REBIND-LICENSE.txt](REBIND-LICENSE.txt). O [REA](https://github.com/morluto/rea) foi usado para análise estática do Logi Options+ durante o desenvolvimento.

## Desenvolvedor e doações

Desenvolvido por **Anglerson**. As doações opcionais apoiam o desenvolvimento, a documentação e os testes com dispositivos.

[Site do desenvolvedor](https://anglerson.com.br/) · [GitHub](https://github.com/Anglersondev) · [Doar via Pix](https://pixgg.com/Anglerson)
