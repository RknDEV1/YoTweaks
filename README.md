<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/YoTweaksIcon.png" alt="Ícone do YoTweaks" width="112" height="112">
</p>

<h1 align="center">YoTweaks</h1>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-26.0%2B-black?logo=apple" alt="iOS 26.0 ou superior">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift" alt="SwiftUI">
  <img src="https://img.shields.io/badge/license-GPLv3-blue" alt="Licença GPLv3">
</p>

O YoTweaks é uma central de personalização para iOS 26.0 ou superior. O app reúne ferramentas de aparência, acesso, sistema, arquivos e ajustes avançados em uma interface própria, com temas de cores, animações, onboarding e acompanhamento das operações.

> Este projeto é um fork independente com identidade visual própria. Créditos promocionais, doações e verificação automática de atualizações do projeto original não fazem parte do YoTweaks.

## Interface

A tela principal separa as funções por categoria para facilitar a navegação:

- **Início:** painel com atalhos, estado do app, tema ativo e acesso rápido às funções.
- **Acesso:** configuração de acesso a pastas, recursos protegidos e diagnóstico de comunicação.
- **Visual:** ícones, temas do teclado da tela bloqueada, wallpapers, PosterBoard e outros elementos de aparência.
- **Sistema:** resolução, status bar, preferências, badges, limpeza, ajustes experimentais e ferramentas do sistema.
- **Mais:** backups, transferência de configurações, logs, informações do app e recursos auxiliares.

![Painel inicial do YoTweaks](README-assets/home-dashboard.png)

![Ferramentas da aba Acesso](README-assets/access-tools.png)

![Temas e ferramentas visuais](README-assets/visual-themes.png)

![Ferramentas da aba Sistema](README-assets/system-tools.png)

![Recursos adicionais](README-assets/more-tools.png)

## Temas e experiência visual

O YoTweaks oferece os modos **Sistema**, **Claro** e **Escuro**. A paleta escolhida é persistida e influencia o app inteiro, incluindo cartões, superfícies, hero da tela inicial, botões, indicadores, gradientes e animações de fundo.

O modo escuro usa superfícies neutras e metálicas. O modo claro usa gradientes e iluminação mais suaves. Cada paleta possui animações próprias sempre que o componente permite. A tela de onboarding apresenta os principais recursos na primeira execução e inclui avisos sobre backup, compatibilidade e riscos de alterações no sistema.

As operações que podem alterar arquivos ou componentes do sistema exibem estados de carregamento, mensagens de resultado e logs no fluxo correspondente. Isso ajuda a acompanhar o que foi lido, aplicado, ignorado ou revertido.

## Recursos disponíveis

- Temas de ícones e aplicação de ícones personalizados.
- Presets para a tela inicial e organização visual.
- Wallpapers animados e pacotes PosterBoard.
- Temas da tela bloqueada com imagens dos dígitos de 0 a 9.
- Ferramentas de status bar, badges e preferências ocultas.
- Ajustes de resolução com detecção moderna, aplicação e restauração completa.
- Ferramentas de Wallet, chamadas e componentes do sistema quando compatíveis com o dispositivo.
- Limpeza de caches, backups e restauração de configurações.
- Integração com Siri Shortcuts, Control Center e atualização do SpringBoard.
- Interface em português do Brasil, inglês, árabe, chinês e japonês.

A disponibilidade de cada recurso depende da versão do iOS, do modelo do dispositivo e do método de assinatura usado para instalar o app.

## Formatos de arquivo suportados

| Recurso | Formato | Uso |
| --- | --- | --- |
| Wallpapers PosterBoard | `.tendies` | Importar e aplicar pacotes de wallpaper. O arquivo é validado como ZIP antes da cópia. |
| Temas da tela bloqueada | `.passthm` ou `.zip` | Arquivo com as dez imagens dos dígitos, de `0` a `9`. A validação é feita pelo conteúdo do arquivo. |
| Ícones | `.png` | Arquivos PNG individuais ou pastas de temas organizadas por Bundle ID. |
| Configurações | `.json` | Importar ou exportar configurações do YoTweaks. |
| Arquivos e patches | formatos aceitos pela ferramenta | Gerenciar arquivos e patches compatíveis com o app. |

### Importação pelo Files

Os seletores de arquivos aceitam itens genéricos quando o iOS ou o provider do Files não anuncia uma extensão customizada. Depois da seleção, o YoTweaks coordena a leitura do arquivo, verifica se ele é regular, valida o conteúdo e copia uma versão local para o armazenamento do app.

Se um arquivo não puder ser lido, não for um pacote válido ou não puder ser copiado, o app exibe o motivo da falha. Para `.tendies`, os arquivos importados aparecem na seção **Pronto para aplicar** antes da execução.

## Instalação

Baixe uma IPA nas releases do repositório e instale-a com SideStore, AltStore, LiveContainer ou outro método de assinatura compatível.

Na primeira execução:

1. Abra **Acesso**.
2. Toque em **Configurar acesso**.
3. Escolha uma pasta em **No meu iPhone** no app Files.
4. Conceda o acesso solicitado pelo sistema.
5. Faça um backup antes de aplicar qualquer alteração.

O YoTweaks armazena o token de acesso concedido pelo Files. O app não usa essa autorização para ler automaticamente todo o conteúdo da pasta.

As alterações são não oficiais e podem afetar o SpringBoard, a Wallet, chamadas ou outros componentes do sistema. Use o app somente em um dispositivo que você possui e mantenha uma forma de restauração disponível.

## Desenvolvimento local

O projeto usa XcodeGen e Swift Package Manager. Em um Mac com Xcode instalado:

```bash
xcodegen generate
open YoTweaks.xcodeproj
```

A dependência principal do projeto é o ZIPFoundation, usada para ler e extrair pacotes ZIP compatíveis.

Antes de abrir um pull request, verifique as alterações com:

```bash
git diff --check
```

## Build no Codemagic

O workflow está em [`codemagic.yaml`](codemagic.yaml) e se chama `yotweaks-ipa`.

O processo:

1. instala o XcodeGen;
2. gera o projeto Xcode a partir de `project.yml`;
3. resolve o ZIPFoundation;
4. compila o app Release para `iphoneos` e arquitetura `arm64`;
5. publica a IPA sem assinatura como artefato do build.

O workflow usa `mac_mini_m2` e a versão mais recente do Xcode disponível no Codemagic. A IPA gerada é **unsigned**. Ela precisa ser assinada ou instalada por um método compatível antes de ser usada no dispositivo.

Se o build falhar, consulte o log de `xcodebuild` no Codemagic. Erros de assinatura, permissões, versão do Xcode e APIs privadas podem exigir ajustes específicos no ambiente de build.

## Estrutura do projeto

- `Sources/App`: telas SwiftUI, navegação, onboarding e integração com os seletores do Files.
- `Sources/Core`: armazenamento, importação, validação, aplicação e restauração das funções.
- `Sources/Resources`: localizações e recursos usados pelo app.
- `Sources/Assets.xcassets`: ícone e identidade visual do YoTweaks.
- `project.yml`: configuração usada pelo XcodeGen.
- `codemagic.yaml`: workflow de build unsigned.
- `README-assets`: screenshots usados nesta documentação.

## Licença

O YoTweaks é distribuído sob a GNU GPL v3. Consulte [`LICENSE`](LICENSE) para o texto completo da licença. Os avisos de terceiros estão em [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
