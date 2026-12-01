<img src="Resources/AppIcon.png" alt="Ícone do Mac Input Mapper" width="88" height="88">

# Mac Input Mapper – Remapeador grátis de mouse e teclado para Mac

**Um app. Controle total.**

Personalize botões do mouse, remapeie teclas, ative a rolagem suave e controle a aceleração do ponteiro. Gratuito, leve e de código aberto para macOS.

[English](README.md) · [Licença MIT](LICENSE) · [Status da versão e download](docs/RELEASE.md)

![Ajustes reais de teclado do Mac Input Mapper com uma regra para F9](docs/media/keyboard.png)

## O que é o Mac Input Mapper?

Aplicativo nativo para configurar teclado e mouse. A janela fecha por completo e o Mac Input Mapper Helper continua em segundo plano. Compatível com macOS 13 ou posterior.

## Recursos

| Área | O que você pode ajustar |
| --- | --- |
| Mouse | Botões extras, clique duplo, pressão longa e gestos de arrastar |
| Teclado | Teclas físicas, combinações e ações do sistema |
| Rolagem suave | Fluidez, velocidade e direção da rodinha |
| Aceleração do mouse | Velocidade e rastreamento linear em drivers compatíveis |
| Perfis por app | Ações diferentes para a mesma entrada em cada aplicativo |

## Requisitos e instalação

1. Coloque **Mac Input Mapper.app** em **Aplicativos** e abra os ajustes uma vez.
2. Em **Permissões**, conceda **Acessibilidade** ao **Mac Input Mapper Helper** para executar ações. Libere **Monitoração de Entrada** se precisar de botões de mouse que enviam teclas ou sinais HID.
3. Em **Teclado**, use **Gravar tecla** ou **Escolher tecla**. Em **Mouse**, use **Detectar botão**. Clique na ação atual para abrir o catálogo com busca.
4. Em **Ponteiro**, confira a velocidade e a aceleração. Em **Geral**, ative **Abrir ao ligar o Mac**. Se o macOS pedir autorização, abra **Itens de Início**.
5. Use o botão de reprodução na barra lateral para ligar o Mac Input Mapper. **⌃⌥⇧⌘ Esc** pausa as regras ativas. Se o ícone da barra de menus estiver oculto, reabra os ajustes pelo Spotlight.

Na primeira abertura o Mac Input Mapper lê os ajustes do Mouse Mapper Mac, quando disponíveis. Ele começa pausado e salva as alterações em um arquivo próprio. Deixe apenas um dos dois apps ativo para evitar que a mesma entrada dispare duas ações.

Em **Geral › Idioma**, escolha **English** ou **Português (Brasil)**. O idioma padrão é inglês.

## Captura no Pebble K380s

Em **Teclado › Opções de captura de tela › Gravar tecla para captura de região**, pressione a tecla de câmera. Teste depois em outro aplicativo. Se a tecla física for tratada como uma ação da Logitech, use **Usar F9 para captura de região** e pressione **Fn + câmera**. As ações de captura usam o atalho nativo do macOS e respeitam as opções de salvamento configuradas nele.

## Compatibilidade

O Mac Input Mapper usa os sinais USB e Bluetooth disponíveis no macOS, com regras globais ou específicas por aplicativo. Teclados que emitem o mesmo sinal compartilham a regra global. Botões proprietários, controles de firmware, iluminação e gestos multitouch dependem de suporte específico e ficam fora desta versão.

O ajuste do ponteiro é reaplicado durante o login, ao voltar à sessão e ao reconectar o dispositivo. A aceleração e a velocidade dependem do que o driver do mouse aceita. As tentativas de reaplicação têm duração limitada.

## Desempenho e privacidade

Só o Helper nativo fica em execução com os ajustes fechados. Consulte a [política de privacidade](PRIVACY.md) e o [relatório técnico](docs/AUDIT.md) para conhecer as condições de medição e as limitações.

## Comparação e perguntas frequentes

- **Posso usar botões do mouse como atalhos?** Sim, se o macOS reconhecer o clique extra ou o sinal HID for compatível.
- **Como desligo a aceleração do mouse?** Abra **Ponteiro** e ative o ajuste personalizado em um driver compatível.
- **Substitui o Logi Options+?** Pode substituir ajustes de entradas padrão. O Logi Options+ oferece funções de hardware Logitech. Karabiner-Elements é focado em teclado. Mac Mouse Fix, LinearMouse, BetterMouse e SteerMouse oferecem abordagens diferentes para mouse e rolagem.

## Sobre e doações

Desenvolvido por **Anglerson**. A área **Sobre** inclui o [site do desenvolvedor](https://anglerson.com.br/) e a opção de [doação via Pix](https://pixgg.com/Anglerson).

## Compilar

```sh
./scripts/build-app.sh
UNIVERSAL=1 ./scripts/build-app.sh
swift test
```

O resultado fica em `build/Mac Input Mapper.app`. A build local usa assinatura ad-hoc. Para manter a mesma identidade nas atualizações, defina `SIGN_IDENTITY` com o nome do seu certificado. O alvo de testes do SwiftPM usa XCTest.

O motor de mouse vem do [Mouse Mapper Mac](https://github.com/Anglersondev/mac-input-mapper/tree/3827497ac287d4b9efab3d2e608b7a089a20d595). A geometria de organização de janelas foi adaptada do [Rebind](https://github.com/Blinks44/rebind), com sua licença MIT em `REBIND-LICENSE.txt`. O [REA](https://github.com/morluto/rea) foi utilizado para análise estática da estrutura do Logi Options+ durante o desenvolvimento.

## Contribuições e licença

Consulte [Como contribuir](CONTRIBUTING.md), [Segurança](SECURITY.md), [Histórico de mudanças](CHANGELOG.md) e a [licença MIT](LICENSE).
