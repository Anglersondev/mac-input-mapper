<div align="center">

<img src="docs/icon.png" width="160" alt="Ícone do Mouse Mapper Mac, app para mouse no Mac">

# Mouse Mapper Mac

**Utilitário grátis para configurar botões, rolagem e ponteiro de mouses no macOS.**
Configure os botões laterais, ligue a rolagem suave, desative a aceleração do mouse e abra o Mission Control com um clique.

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple)](#instalar)
[![Apple Silicon e Intel](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-5145E6)](#instalar)
[![Build](https://github.com/Anglersondev/mouse-mapper-mac/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/Anglersondev/mouse-mapper-mac/actions/workflows/build.yml)
[![Swift](https://img.shields.io/badge/Swift-100%25-F05138?logo=swift&logoColor=white)](#como-funciona)
[![Grátis](https://img.shields.io/badge/pre%C3%A7o-gr%C3%A1tis-18A0FB)](#instalar)

[**⬇️ Baixar o Mouse Mapper Mac**](https://github.com/Anglersondev/mouse-mapper-mac/releases/latest) · [Recursos](#recursos) · [Perguntas frequentes](#perguntas-frequentes) · [English](README.md)

</div>

---

## O que é o Mouse Mapper Mac?

O **Mouse Mapper Mac** é um utilitário para **macOS 13 ou posterior** que configura mouses USB e Bluetooth de outras marcas. A compatibilidade depende dos sinais que cada mouse expõe ao macOS; botões proprietários podem exigir o software do fabricante.

Com ele você pode:

- **Configurar os botões laterais do mouse no Mac** para Mission Control, trocar de mesa, voltar e avançar, tocar música, abrir apps ou qualquer atalho de teclado.
- **Ter rolagem suave** na rodinha do mouse, com a mesma sensação do trackpad.
- **Desativar a aceleração do mouse no Mac** e escolher uma velocidade fixa, ideal para jogos, design e edição.
- **Manter a velocidade do mouse** depois de bloquear a tela, o Mac dormir ou o Bluetooth reconectar. O macOS costuma voltar ao padrão sozinho; o Mouse Mapper Mac reaplica o seu ajuste.
- **Usar gestos de trackpad com o mouse**: segure um botão e arraste para abrir o Mission Control, ver as janelas do app ou trocar de mesa.
- **Criar perfis por app**: o mesmo botão faz uma coisa no Safari e outra no Photoshop, no VS Code ou no Final Cut.

É grátis, de código aberto e escrito do zero em Swift. Versão **1.0** · [histórico de mudanças](CHANGELOG.md).

## Botões que chegam como tecla ou mídia

Muitos mouses Bluetooth baratos, como o **UGREEN vertical de 5 botões**, mandam os botões laterais como **tecla de mídia ou atalho de teclado**, e não como botão de mouse. Por isso, em outros apps, os laterais só fazem voltar e avançar e não aceitam Mission Control.

Quando o mouse expõe esse sinal por uma interface HID compatível, o Mouse Mapper Mac identifica sua origem, bloqueia a ação original e executa a que você escolheu. A aba **"O que o mouse envia"** mostra os sinais que o app consegue observar. Alguns botões proprietários usam outra interface ou protocolo e podem não ser detectados ou configurados nesta versão.

## Recursos

| Área | O que faz |
|---|---|
| 🖱️ **Botões** | Clique, clique duplo, segurar e segurar + arrastar (↑ ↓ ← →) em qualquer botão extra, inclusive a rodinha. Detecção automática: clique em *Detectar botão* e aperte. |
| ⚡ **Ações** | Mission Control, janelas do app, mostrar a mesa, Launchpad/Apps, mesa à esquerda e à direita, voltar, avançar, clique do meio, tocar/pausar, próxima faixa, volume, silenciar, pesquisar palavra, captura de tela, bloquear tela, nova aba, fechar aba, reabrir aba, zoom, atalho personalizado e abrir qualquer app. |
| 🎯 **Ponteiro** | Desligar a aceleração do mouse, velocidade de 0,25× a 4×, ajuste mantido após bloqueio, repouso e reconexão. |
| 📜 **Rolagem** | Rolagem suave com aceleração natural, direção invertida só no mouse (o trackpad continua igual), velocidade. |
| 🧩 **Perfis por app** | Botões diferentes para cada aplicativo. |
| 🔍 **Diagnóstico** | Mostra em tempo real o que cada botão do mouse envia. |
| ⚙️ **Geral** | Abrir ao ligar o Mac, ícone na barra de menus e no Dock opcionais, liga/desliga rápido. |
| 🌎 **Idiomas** | Português e inglês. Segue o idioma do Mac ou você escolhe na aba Geral. |

## Leve de verdade

| | Mouse Mapper Mac | Mac Mouse Fix 3 |
|---|---|---|
| Processo em segundo plano | Helper sem interface (sem SwiftUI) | Helper |
| Framework de atualização embutido | nenhum | Sparkle |
| Preço | grátis | pago após o período de teste |

Como no original, são dois processos: a **janela de ajustes fecha por completo** e só o **Mouse Mapper Mac Helper** fica rodando. O Helper fica parado até você usar o mouse:

- o leitor de botões só liga quando algum botão do mouse tem ação (ou durante a detecção e o diagnóstico);
- o leitor de teclado só liga se algum botão do mouse chega como tecla;
- o leitor de movimento só liga enquanto você segura um botão com gesto de arrastar;
- fora do diagnóstico, o Helper só recebe do macOS os sinais HID de teclado e mídia; movimento e rodinha nem chegam a ele;
- a animação da rolagem suave só existe enquanto a página está rolando;
- velocidade e aceleração são aplicadas pelas interfaces HID do macOS, sem um loop contínuo de consulta, e o aviso de mouse reconectado só existe enquanto o Mouse Mapper Mac controla o ponteiro.

## Instalar

Se você tem uma versão chamada `Mouse Fix Pro.app`, feche o app e seu Helper e mova o app para a Lixeira. O Mouse Mapper Mac reaproveita seus ajustes e perfis.

1. Baixe o **MouseMapperMac.zip** na [página de versões](https://github.com/Anglersondev/mouse-mapper-mac/releases/latest).
2. Descompacte e arraste o **Mouse Mapper Mac** para a pasta **Aplicativos**.
3. Abra o app. Se o Gatekeeper bloquear e você tiver verificado a origem do download, a Apple descreve a opção **Abrir Mesmo Assim** em **Ajustes do Sistema › Privacidade e Segurança**. [Instruções da Apple](https://support.apple.com/pt-br/102445).
4. Clique em **Abrir Ajustes** no Mouse Mapper Mac e autorize **Mouse Mapper Mac Helper**. No macOS 27.0–27.2, use **Privacidade e Segurança › Controle do Dispositivo e Acesso a Dados** para liberar os cliques e os sinais de entrada. Em versões com painéis separados, **Acessibilidade** permite interceptar cliques e executar ações, e **Monitoração de Entrada** permite ler botões que chegam como tecla.

Se o **Mouse Mapper Mac Helper** não aparecer na lista, use **Mostrar Helper** para localizá-lo no Finder e adicione essa cópia com **+** nos Ajustes do Sistema. Volte ao Mouse Mapper Mac ou clique em **Reiniciar Helper** para verificar o acesso. Uma atualização com assinatura ad-hoc pode pedir nova autorização.

Abra o app uma vez depois de instalar ou atualizar. Ative **Abrir ao ligar o Mac** em **Ponteiro** ou **Geral** para aplicar os ajustes salvos ao entrar na sua conta. O Helper inicia em segundo plano. Se houver aprovação pendente, use **Abrir Itens de Início** no app.

Requer **macOS 13 Ventura ou mais novo** (Ventura, Sonoma, Sequoia e posteriores), em Mac com **Apple Silicon (M1, M2, M3, M4...) ou Intel**.

### Compilar a partir do código

Precisa das ferramentas de linha de comando do Xcode (`xcode-select --install`).

```bash
git clone https://github.com/Anglersondev/mouse-mapper-mac.git
cd mouse-mapper-mac
./scripts/build-app.sh --install
```

Para rodar os testes automáticos (motor de botões, correlação HID, rolagem, ponteiro, configuração e recuperação):

```bash
swift test
```

Dica: a assinatura ad-hoc muda a cada build e o macOS esquece as permissões. Crie um certificado de assinatura de código no Acesso às Chaves e compile com `SIGN_IDENTITY="Nome do certificado" ./scripts/build-app.sh --install`.

## Perguntas frequentes

<details>
<summary><b>Como configurar os botões laterais do mouse no Mac?</b></summary>

Abra o Mouse Mapper Mac, vá em **Botões**, clique em **Detectar botão** e aperte o botão lateral. Depois escolha a ação em *Clique*, *Clique duplo*, *Segurar* ou *Segurar e arrastar*.
</details>

<details>
<summary><b>Como abrir o Mission Control com o botão do mouse?</b></summary>

Em **Botões**, escolha **Mission Control** no clique do botão que quiser. Para usar como no trackpad, abra *Segurar e arrastar* e toque em **Usar gestos de Mission Control e mesas**.
</details>

<details>
<summary><b>Como desativar a aceleração do mouse no Mac?</b></summary>

Na aba **Ponteiro**, ligue *Ajustar o ponteiro pelo Mouse Mapper Mac* e desligue **Aceleração do mouse**. A velocidade passa a ser fixa e você escolhe o valor no controle *Velocidade*.
</details>

<details>
<summary><b>Por que a velocidade do mouse muda sozinha depois de bloquear o Mac?</b></summary>

O macOS reaplica os valores padrão do mouse quando a tela é desbloqueada, o Mac acorda ou o mouse Bluetooth reconecta. O Mouse Mapper Mac percebe esses momentos e reaplica o seu ajuste automaticamente.
</details>

<details>
<summary><b>Meu mouse só faz voltar e avançar nos botões laterais. Tem como mudar?</b></summary>

Às vezes. Abra **O que o mouse envia** e aperte o botão. Se aparecer um sinal HID de tecla ou mídia correspondente, use **Detectar botão** e escolha uma ação. Se não aparecer sinal, esta versão pode não reconhecer o protocolo ou a interface do seu mouse.
</details>

<details>
<summary><b>Por que o app não detecta um dos botões do meu mouse?</b></summary>

Confirme o acesso do **Mouse Mapper Mac Helper** indicado pelo app e reabra o Mouse Mapper Mac. Na aba **O que o mouse envia**, veja se o botão produz clique de mouse ou sinal HID de tecla/mídia. Um evento que aparece só como evento do macOS, ou nenhum sinal, pode vir de uma interface proprietária ainda não reconhecida. Para [relatar o problema](https://github.com/Anglersondev/mouse-mapper-mac/issues), informe o modelo, a conexão USB/Bluetooth e a versão do macOS. Revise o diagnóstico antes de compartilhar, pois ele inclui os nomes dos dispositivos e os sinais HID observados.
</details>

<details>
<summary><b>Como deixar a rolagem do mouse suave no Mac?</b></summary>

Na aba **Rolagem**, ligue **Rolagem suave**. Também dá para inverter a direção só no mouse, sem mexer no trackpad.
</details>

<details>
<summary><b>O Mouse Mapper Mac pesa no Mac?</b></summary>

A janela de ajustes sai da memória quando é fechada; o Helper continua ativo para processar as ações configuradas. A aba **Geral** mostra o uso de memória. Não foi publicado um benchmark controlado de CPU e RAM contra outros utilitários.
</details>

<details>
<summary><b>É seguro? Por que pede Acessibilidade?</b></summary>

O macOS exige essa permissão para apps que interceptam cliques e executam atalhos. O Mouse Mapper Mac não possui telemetria nem faz conexões de rede; links abertos por você no app podem acessar a internet. O Helper só aceita comandos do app de ajustes que o contém, só abre pacotes de aplicativo de verdade, e o diagnóstico esconde letras e números digitados sem ⌘, ⌃ ou ⌥, porque podem vir de um teclado que divide o receptor com o mouse. O código está aberto neste repositório.
</details>

<details>
<summary><b>Qual a diferença para o Mac Mouse Fix?</b></summary>

O Mouse Mapper Mac foi inspirado no [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix), de Noah Nuebling, mas é um projeto independente, escrito do zero e sem ligação com o original. Ele oferece perfis por app, controle de aceleração e velocidade do ponteiro, e detecção HID para alguns botões que chegam como tecla. A compatibilidade depende do mouse.
</details>

## Como funciona

```
Mouse Mapper Mac.app                      janela de ajustes (SwiftUI), fecha por completo
└── Contents/Library/LoginItems/
    └── Mouse Mapper Mac Helper.app       faz o trabalho, sem interface, sempre rodando

Sources/
├── MouseMapperMacShared/
│   ├── Config.swift         modelo da configuração, leitura tolerante e saneamento
│   ├── ConfigFile.swift     leitura e gravação atômica do config.json, cópias de segurança
│   ├── ConfigStore.swift    configuração compartilhada: gravação agrupada, sincronia entre os processos
│   └── IPC.swift            notificações distribuídas entre os dois processos
├── MouseMapperMacHelper/
│   └── Core/
│       ├── MouseCore.swift      liga tudo; event taps, cada um ativo só quando precisa
│       ├── HIDMonitor.swift     lê relatórios HID crus dos mouses numa thread própria
│       ├── HIDCorrelation.swift casa o relatório HID do mouse com o evento do macOS (janela de 12 ms)
│       ├── ButtonEngine.swift   clique / duplo / segurar / arrastar, perfis por app
│       ├── PointerManager.swift velocidade e aceleração direto no driver
│       ├── PointerMath.swift    contas da velocidade do ponteiro
│       ├── ScrollEngine.swift   rolagem suave (eventos)
│       ├── ScrollPhysics.swift  rolagem suave (contas)
│       ├── ActionRunner.swift   executa as ações (eventos sintéticos, Dock)
│       ├── KeyboardLayout.swift acha ⌘W, ⌘T… no layout de teclado atual
│       └── EventTap.swift       invólucro de CGEventTap
└── MouseMapperMac/         interface
Tests/MouseMapperMacTests/  testes automáticos (swift test)
```

Os dois processos conversam por notificações distribuídas do macOS e compartilham um arquivo de ajustes em Application Support. Quando o botão lateral chega como tecla, o `HIDMonitor` vê o relatório vindo do mouse e abre uma janela curta em que o evento de teclado, mídia ou gesto gerado pelo macOS é bloqueado. O atalho real do teclado continua funcionando normalmente.

Toda gravação é atômica e seguida de um aviso, então os dois processos terminam sempre com o conteúdo do arquivo. Itens que esta versão não sabe executar são ignorados sem descartar o resto; se o arquivo não puder ser lido, ele é copiado para `config.backup-<data>.json` na mesma pasta e trocado pelo padrão.

Para investigar um mouse pelo Terminal, sem o app: `swift Tools/hidprobe.swift`. Por padrão ele lista só os mouses e esconde o texto digitado; use `--all` para incluir teclados.

---

## Apoie o projeto

O Mouse Mapper Mac é grátis e sempre vai ser. Se ele deixou seu mouse melhor, [pague um café via PIX ☕](https://pixgg.com/Anglerson).

## Autor

Desenvolvido por **Anglerson** · [anglerson.com.br](https://anglerson.com.br/) · [github.com/Anglersondev](https://github.com/Anglersondev)
