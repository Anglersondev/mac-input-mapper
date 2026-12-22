<img src="Resources/AppIcon.png" alt="Ícone do Mac Input Mapper com símbolos de teclado e mouse" width="88" height="88">

# Mac Input Mapper – Remapeador grátis de mouse e teclado para Mac

Remapeie botões do mouse e teclas especiais no macOS. Crie atalhos globais, configure perfis por aplicativo e ajuste a rolagem e o ponteiro em um app nativo, grátis e de código aberto.

[![Compilação e testes no macOS](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml/badge.svg)](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml) [![Licença MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) [![macOS 13 ou posterior](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#requisitos-do-sistema)

**[Baixar para macOS](https://github.com/Anglersondev/mac-input-mapper/releases/latest)** · [Site](https://anglersondev.github.io/mac-input-mapper/pt-br/) · [English](README.md) · [Português (Brasil)](README.pt-BR.md) · [Apoiar o desenvolvimento](https://pixgg.com/Anglerson)

**Versão atual — 1.0.0 (compilação 16).** Esta versão usa assinatura ad hoc e ainda não foi notarizada. A validação de hardware, a assinatura Developer ID e a notarização estão na [lista de verificação do lançamento](docs/RELEASE.md).

![Ajustes nativos do Mac Input Mapper com mapeamento de botões e um mouse Bluetooth conectado](docs/media/mouse.png)

## O que é o Mac Input Mapper?

O Mac Input Mapper faz qualquer mouse e teclado parecerem feitos para o seu Mac. É um app nativo, grátis e de código aberto que reúne todos os botões do mouse, teclas especiais, rodinha e ajustes do ponteiro em uma só janela — sem software do fabricante, sem conta e sem telemetria.

- **Todo botão vira algo útil.** Botões laterais voltam e avançam, o clique da rodinha abre o Mission Control, e segurar ou arrastar pode organizar janelas, tirar capturas ou rodar qualquer atalho.
- **Atalhos que mudam com o app.** O mesmo botão pode copiar no editor, fechar a aba no Safari e tocar/pausar no Música.
- **Teclas especiais de verdade.** Câmera, emoji, ditado e mídia de teclados como o Logitech Pebble K380s são capturadas pelo sinal real e mapeadas no sistema todo.
- **Rolagem e zoom do seu jeito.** Rolagem suave, invertida e com velocidade ajustável, e Control + rodinha para dar zoom nas páginas, que voltam ao normal ao recarregar.
- **Velocidade do ponteiro precisa.** Defina a velocidade por DPI equivalente e desligue a aceleração do mouse.
- **Leve e privado.** Um Helper nativo pequeno roda em segundo plano; tudo fica no seu Mac.

Veja o [guia de uso](docs/GUIDE.pt-BR.md) para gestos do mouse, teclas especiais, velocidade do ponteiro e compatibilidade.

## Recursos

| Recurso | Controles disponíveis |
| --- | --- |
| Remapeamento de botões do mouse | Atribua atalhos, ações do sistema e navegação aos botões extras |
| Remapeamento de teclado | Detecte uma tecla física, especial ou combinação e atribua uma ação global ou por aplicativo |
| Atalhos personalizados | Configure combinações de teclado para entradas compatíveis de mouse e teclado |
| Gestos do mouse | Configure clique duplo, pressão longa e gestos de arrastar |
| Rolagem suave | Ajuste a fluidez, a velocidade e a direção da rodinha |
| Zoom de página com Control + rodinha | Segure Control, Option ou Command e gire a rodinha para dar zoom nas páginas em Safari, Chrome, Edge, Firefox, Arc e Brave |
| Aceleração do mouse | Personalize a velocidade e use rastreamento linear em drivers compatíveis |
| Perfis por aplicativo | Aplique mapeamentos diferentes quando um app específico estiver ativo |
| Ações do sistema e de janelas | Capturas de tela, mídia, volume, navegação entre mesas e organização de janelas |
| Uso em segundo plano | Inicie o Helper no login e escolha se o ícone aparece na barra de menus |
| Idiomas | English e Português (Brasil) |
| Bateria dos dispositivos | Percentuais Bluetooth informados pelo macOS, com cache e atualização sob demanda |

## Download e instalação

1. Baixe **[MacInputMapper-1.0.0.dmg](https://github.com/Anglersondev/mac-input-mapper/releases/latest/download/MacInputMapper-1.0.0.dmg)** (ou o [ZIP](https://github.com/Anglersondev/mac-input-mapper/releases/latest/download/MacInputMapper-1.0.0.zip)) pela [versão mais recente](https://github.com/Anglersondev/mac-input-mapper/releases/latest).
2. Abra o DMG, arraste o **Mac Input Mapper.app** para **Aplicativos** e abra-o.
3. Em **Permissões**, use **Autorizar Helper** ao lado do acesso necessário e autorize o **Mac Input Mapper Helper** nos Ajustes do Sistema.
4. Crie um mapeamento em **Mouse** ou **Teclado**. Uma configuração nova começa pausada. Use o botão de reprodução da barra lateral para ativar.
5. Ative **Geral › Abrir ao ligar o Mac** para iniciar o Helper automaticamente. Autorize em Itens de Início do macOS se o sistema solicitar.

A versão usa assinatura ad hoc e ainda não passou por notarização. Confira as notas da versão e os avisos de segurança do macOS antes de instalar. Um arquivo SHA-256 acompanha o download. Coloque os dois arquivos na mesma pasta e execute nela o comando abaixo para verificar o ZIP.

```sh
shasum -a 256 -c MacInputMapper-1.0.0.zip.sha256
```

## Permissões do macOS

| Permissão | Finalidade |
| --- | --- |
| Remapeamento | Permite ao Helper modificar entradas e executar atalhos. O nome do painel depende da versão do macOS. |
| Monitoração de Entrada | Permite ler teclas especiais e botões compatíveis que enviam sinais de teclado, mídia ou HID. |
| Itens de Início | Inicia o Helper no login quando você ativa a inicialização automática |

**Autorizar Helper** abre o painel certo nos Ajustes do Sistema. O [guia de uso](docs/GUIDE.pt-BR.md#permissões-do-macos) explica o macOS 27.3 e o que fazer se o acesso ainda faltar.

## Requisitos do sistema

| Componente | Requisito |
| --- | --- |
| Sistema operacional | macOS 13 Ventura ou posterior |
| Processador | Apple silicon ou Intel, com as duas arquiteturas no arquivo Universal |
| Dispositivos | Entradas compatíveis de mouse e teclado USB ou Bluetooth disponíveis no macOS |
| Ferramentas de compilação | Swift 5.9 ou posterior e SDK do macOS. Xcode com XCTest para os testes |

O alvo mínimo de compilação é macOS 13. A CI compila e testa no macOS 15 em Apple silicon e Intel. Os testes físicos e a execução em macOS 13 fazem parte dos critérios para o lançamento estável.

## Perguntas frequentes

### O Mac Input Mapper é gratuito e de código aberto?

Sim. O código está disponível sob a [licença MIT](LICENSE). As doações são opcionais.

### Posso usar um botão do mouse como atalho do teclado?

Sim. Selecione uma entrada compatível em **Mouse**, abra a ação e configure um atalho. Use um perfil por aplicativo para mudar o comportamento naquele programa.

### Como desligar a aceleração do mouse no macOS?

Abra **Ponteiro** e ative os controles personalizados. O rastreamento linear depende do driver. Teste o resultado com seu dispositivo e versão do macOS.

### Funciona com qualquer mouse e teclado?

O suporte depende dos sinais que o dispositivo disponibiliza ao macOS. A [seção de compatibilidade](docs/GUIDE.pt-BR.md#dispositivos-e-compatibilidade) apresenta o escopo e os testes físicos pendentes.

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

O resultado fica em `build/Mac Input Mapper.app`. Use os comandos abaixo para compilar o app Universal, rodar os testes ou gerar os arquivos da versão.

```sh
UNIVERSAL=1 ./scripts/build-app.sh
swift test
./scripts/package.sh 1.0.0
./scripts/dmg.sh
```

Builds locais usam assinatura ad hoc. Defina `SIGN_IDENTITY` com um certificado válido para manter uma identidade consistente. As instruções de Developer ID e notarização estão no [guia de distribuição](docs/RELEASE.md). Guarde as credenciais fora do repositório.

## Contribuir

Relatos de bugs, resultados com dispositivos, correções de tradução e contribuições focadas são bem-vindos. Comece pelo [guia de contribuição](CONTRIBUTING.md), [código de conduta](CODE_OF_CONDUCT.md) e [histórico de mudanças](CHANGELOG.pt-BR.md). Use a [política de segurança](SECURITY.md) para comunicar vulnerabilidades.

## Licença e créditos

O Mac Input Mapper usa a [licença MIT](LICENSE). O motor de mouse vem do [Mouse Mapper Mac](https://github.com/Anglersondev/mac-input-mapper/tree/3827497ac287d4b9efab3d2e608b7a089a20d595). A geometria de organização de janelas foi adaptada do [Rebind](https://github.com/Blinks44/rebind), com o aviso MIT preservado em [REBIND-LICENSE.txt](REBIND-LICENSE.txt). O [REA](https://github.com/morluto/rea) foi usado para análise estática do Logi Options+ durante o desenvolvimento.

## Desenvolvedor e doações

Desenvolvido por **Anglerson**. As doações opcionais apoiam o desenvolvimento, a documentação e os testes com dispositivos.

[Site do desenvolvedor](https://anglerson.com.br/) · [GitHub](https://github.com/Anglersondev) · [Doar via Pix](https://pixgg.com/Anglerson)
