# Guia de uso do Mac Input Mapper

[README](../README.pt-BR.md) · [English](GUIDE.md)

## Personalização do mouse

Abra **Mouse**, selecione um dispositivo conectado e use **Detectar botão** para identificar uma entrada compatível. Selecione a ação atual para abrir o catálogo com busca.

Você pode configurar um botão lateral para Voltar ou Avançar, usar o botão do meio para Mission Control e dar outro atalho a uma pressão longa ou gesto de arrastar. As ações de clique duplo e pressão longa ficam no mesmo mapeamento. Os perfis por aplicativo permitem que um botão se comporte de maneiras diferentes no navegador, editor ou outro programa.

## Remapeamento de teclado e atalhos

Abra **Teclado** e clique em uma tecla do teclado visual para abrir o catálogo de ações. As teclas mapeadas ficam destacadas. Use **Detectar tecla** para teclas especiais, combinações ou outro layout físico, escolha a ação e teste no programa em que deseja usar o mapeamento.

O catálogo inclui captura de tela, reprodução de mídia, volume, bloqueio de tela, atalhos do navegador, organização de janelas, abertura de app ou URL e inserção de textos cadastrados por você. A busca permite encontrar uma ação pelo nome.

As regras globais seguem o sinal de entrada. Teclados que enviam o mesmo sinal compartilham esse mapeamento. O remapeamento de modificadores isolados não é compatível. Confira a [compatibilidade](#dispositivos-e-compatibilidade) antes de escolher um uso dependente de hardware específico.

![Ajustes nativos de teclado do Mac Input Mapper com teclas clicáveis e mapeamentos destacados](media/keyboard.png)

### Teclas especiais Logitech e captura global

Em **Teclado › Teclas especiais**, clique no ícone (mostrar mesa, buscar, voltar, ditado, emoji, câmera, reprodução ou volume), pressione essa tecla no teclado **sem Fn** e escolha a ação. O app grava o sinal recebido, sem presumir que a câmera seja F9. O nome do ícone fica salvo com a regra e o sinal real aparece como **Detectado**. **Detectar tecla** aceita qualquer tecla ou combinação compatível, sem filtro por marca.

Volume, reprodução e brilho usam uma identidade de mídia única do macOS, para não disparar duas vezes por HID e Quartz. Códigos estendidos de teclas do macOS também são aceitos na detecção, sem exigir que estejam na tabela ANSI/F1–F12.

O Helper lê as páginas HID Consumer e Consumer do fabricante (`0xFF0C`, anunciada pelo K380s), além de eventos de teclado e mídia do macOS. Letras e números não são lidos pelo novo monitor HID. A gravação pode continuar em outro aplicativo; mude o foco com o mouse para não gravar o atalho usado para trocar de janela.

As regras criadas na aba Teclado são globais, funcionam com os ajustes fechados e podem receber exceções em **Por app**. Teclados que enviam o mesmo sinal compartilham a regra. As entradas HID de mouse continuam independentes das teclas especiais.

No [Pebble Keys 2 K380s](https://support.logi.com/hc/en-us/articles/16170851777047-Getting-Started-Pebble-Keys-2-K380s), **Fn + Esc** alterna entre os ícones e F1–F12. **1/2/3 (Easy-Switch)** trocam o dispositivo Bluetooth; não fazem parte das dez teclas de ação personalizáveis. O app não altera esse comportamento do firmware.

As ações de captura enviam o atalho nativo do macOS e respeitam o destino configurado no sistema. Os sinais proprietários sem equivalente Quartz conhecido podem ser detectados sem que seja possível bloquear a função original. Confira o Diagnóstico e teste a tecla física, repetição, reconexão e perfis antes de depender do mapeamento.

## Rolagem suave e aceleração do mouse

Em **Ponteiro**, preencha **DPI físico de referência** e escolha uma predefinição de DPI equivalente ou informe um valor personalizado e clique em **Aplicar**. Os botões de velocidade e o controle deslizante permitem ajuste direto de 0,25× a 4×. A mensagem **Aplicado ao mouse** aparece após o Helper conferir as propriedades do driver para a velocidade selecionada. **Reaplicar** tenta aplicar os ajustes atuais novamente.

A referência descreve o DPI já selecionado fisicamente no mouse. Editá-la atualiza os valores de DPI equivalente exibidos, mantendo a velocidade atual. Escolha uma predefinição ou aplique um valor desejado para mudar a velocidade. A sensibilidade constante em DPI equivalente usa aceleração desligada.

![Ajustes de ponteiro do Mac Input Mapper com predefinições de DPI por software, valor personalizado e confirmação do driver](media/pointer.png)

Em **Rolagem**, ajuste a velocidade, a direção e a suavização da rodinha. Ative **Zoom de página** para dar zoom com Control + rodinha: para cima aumenta, para baixo diminui. A página volta ao tamanho normal ao recarregar (⌘R), fechar ou trocar de aba. Em **Ponteiro**, configure a velocidade e a aceleração. O rastreamento linear depende de o driver aceitar os controles necessários.

O Helper reaplica os ajustes salvos durante sua inicialização, ao retomar a sessão e ao reconectar o mouse. Ative **Geral › Abrir ao ligar o Mac** para iniciar sem abrir os ajustes. A velocidade após sair e entrar na sessão continua sendo um item de validação física.

## Permissões do macOS

**Autorizar Helper** abre o painel correspondente e mostra a cópia atual no Finder. Se o Helper informou que o acesso falta, o app tenta limpar os registros antigos desse acesso para o próprio Helper. Nos Ajustes do Sistema, use **Adicionar (+)** e confirme com Touch ID ou senha se solicitado. Use **Copiar caminho** e **⇧⌘G** no seletor de arquivos para localizar a cópia atual.

No macOS 27.3, o acesso de remapeamento de apps comuns fica em **Ignorar Proteção do Sistema e dos Apps**. A Monitoração de Entrada continua separada. Limitar o controle a apps específicos pode restringir o remapeamento global. [Mudanças da Apple no macOS 27.3](https://developer.apple.com/news/?id=oqng0zjk)

## Atualização do Pulso ou Mouse Mapper Mac

O Mac Input Mapper mantém os identificadores de bundle e o diretório de configuração do Pulso para reaproveitar os perfis existentes. Em uma configuração nova, importa os ajustes do Mouse Mapper Mac quando disponíveis. Uma mudança da identidade de assinatura pode exigir nova autorização de permissões.

Deixe um remapeador ativo durante os testes para evitar ações duplicadas. A [política de privacidade](../PRIVACY.md) explica onde ficam as configurações e os textos cadastrados para uso em ações.

## Dispositivos e compatibilidade

O resumo do dispositivo mostra a bateria Bluetooth quando o macOS informa o percentual. A leitura fica em cache por cinco minutos e pode ser atualizada manualmente com os ajustes abertos. A consulta roda fora da thread da interface. O Helper não monitora a bateria continuamente. A verificação local retornou 100% para o Pebble K380s e nenhum valor para o UGREEN BLE Mouse. Quando o sistema não informa o valor, o app mostra **Bateria indisponível**.

O Mac Input Mapper trata cliques comuns, sinais de teclado e entradas HID compatíveis pelas interfaces do macOS. Durante a auditoria local, a detecção reconheceu um Logitech Pebble K380s e um UGREEN BLE Mouse.

A disponibilidade dos botões depende do que o macOS e o driver expõem. Controles de firmware, recursos proprietários, iluminação e gestos multitouch exigem suporte específico. Teclados físicos ANSI, ISO e ABNT2, reconexão Bluetooth e desconexão durante um remapeamento estão na [matriz de validação](RELEASE.md).

## Desempenho, privacidade e segurança

A interface e o motor de entrada são processos nativos separados. Fechar os ajustes libera a interface e deixa o Helper tratando as entradas configuradas. O pacote Swift não declara dependências externas de execução.

As entradas são processadas localmente. A digitação comum não é registrada e o app não tem serviço de telemetria. Mapeamentos, textos cadastrados e preferências ficam no Mac. O diagnóstico opcional funciona sob demanda e usa o canal local autenticado entre a interface e o Helper.

O app usa autenticação do código no IPC, transações serializadas de configuração, backup obrigatório antes de recuperar arquivos inválidos e controle compartilhado de teclas sintéticas. Consulte a [auditoria técnica](AUDIT.md), a [política de privacidade](../PRIVACY.md) e a [política de segurança](../SECURITY.md) para conhecer as evidências e limitações.

## Estado da validação

A suíte atual cobre entradas, recuperação de configurações, gravações concorrentes, conversão de DPI equivalente, confirmação do ponteiro e leitura de bateria. O GitHub Actions executa XCTest, compilação Universal e empacotamento em Intel e Apple silicon. [Consulte os resultados do código atual](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46704078312).

A interface nativa foi conferida em um Mac Apple silicon. Selecionar 3200 DPI equivalente com referência de 1600 aplicou velocidade 2× e a resolução esperada no driver. Selecionar 1600 restaurou 1×. Atalhos físicos, medições durante entrada ativa, logout/login e a matriz completa de dispositivos ainda estão pendentes nos [critérios de lançamento](RELEASE.md).

## Comparação de ferramentas de mouse e teclado para Mac

O Mac Input Mapper reúne botões do mouse, regras de teclado, rolagem e controle de ponteiro. Ao compará-lo com Logi Options+, Karabiner-Elements, Mac Mouse Fix, LinearMouse, BetterMouse ou SteerMouse, confira as entradas e funções do seu dispositivo, as permissões necessárias e o estado atual da versão de cada app.

No Mac Input Mapper, a [tabela de recursos](../README.pt-BR.md#recursos) descreve os controles implementados. A seção de compatibilidade e a auditoria documentam os limites do app.
