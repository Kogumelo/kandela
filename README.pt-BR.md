# Kandela

[English](README.md) · **Português**

Escurecedor de distrações local e minimalista para Mac (alternativa livre ao
[HazeOver](https://hazeover.com)): escurece todas as janelas exceto a que está
em foco. Feito em Swift/AppKit puro, ~250 linhas, sem dependências, sem
permissões especiais (não pede Acessibilidade nem Gravação de Tela).

![Kandela em ação: a janela em foco fica acesa, o resto escurece, e o menu da barra está aberto](Assets/screenshot-pt-BR.png)

Parte da família de ferramentas da Kogumelo, que têm nome próprio começando
por K (ver também o [Konfig](https://github.com/Kogumelo/konfig)). Chamava-se
`km-dimmer` até 11/10/2026.

## Como funciona

Uma janela preta translúcida por monitor é mantida sempre **logo abaixo** da
janela em foco na pilha global de janelas do macOS (números de janela são
globais, então dá para ordenar relativo a janelas de outros apps). Cliques
atravessam o overlay, e ele não aparece em capturas de tela. No monitor em que o
app em foco está em tela cheia não há nada atrás para escurecer, e o overlay sai.

## Compilar e rodar

Precisa do Swift das Xcode Command Line Tools (`xcode-select --install`) e do
macOS 11 ou mais novo.

```sh
./build.sh
open Kandela.app
```

`./build.sh --install` também troca o `/Applications/Kandela.app` (a cópia de
uso diário, independente dos builds de desenvolvimento desta pasta) e, se o
Kandela estiver aberto, fecha o velho e abre o novo. O build carimba o commit no
`Info.plist`, em `KandelaCommit` (`-dirty` quando havia arquivo versionado com
mudança não commitada). No Kommand, o botão de deploy roda `/km-instalar`
(`.claude/commands/km-instalar.md`): confere o checkout principal, instala e
confere o que foi instalado.

Aparece a marca do Kandela na barra de menus com (os nomes seguem o idioma do
sistema; em português):

- **Ativado** — liga/desliga o escurecimento
- **Intensidade** — 20% a 80%
- **Destacar todas as janelas do app** — em vez de só a janela frontal,
  todas as janelas do app em foco ficam claras
- **Sair do Kandela**

As preferências ficam salvas em `defaults` (`br.com.kogut.kandela`). Na
primeira abertura, o Kandela copia as que o `km-dimmer` tinha guardado em
`br.com.kogut.km-dimmer`.

## Testes

As regras que não precisam de tela (que janela fica acesa, que monitor está em tela
cheia, a recuperação quando um overlay cai acima da janela em foco) ficam em
`Sources/KandelaCore` e são testadas com `swift test`. No Kommand, todo merge no main
precisa passar no `./build.sh` sem aviso do compilador e depois no `swift test`.

## Ícone

A marca são dois retângulos arredondados lado a lado: à esquerda uma janela de
fundo, um pouco mais larga, em contorno e com os três pontos do macOS; à direita
um bloco cheio cuja ponta entra na janela, com uma pequena margem em volta. Ela
está em `Assets/kandela-mark.svg` (escura em fundo claro, clara em fundo
escuro). O ícone da barra de menus é o mesmo desenho ajustado a 18 pontos
(`Assets/kandela-menubar.svg`, com toda borda num pixel inteiro do Retina),
desenhado em código por `kandelaMark()` em `Sources/main.swift`; o do app fica
em `Resources/AppIcon.icns`, gerado por:

```sh
swift Tools/make-icon.swift
```

O ícone colorido do app também existe em SVG, em `Assets/kandela.svg`
(para usar como logo do projeto em outros lugares).

As versões grandes (marca, ícone do app, SVGs) usam a mesma geometria, e a da
barra de menus tem a sua, em `kandelaMark()`, `Assets/kandela-menubar.svg` e
`Tools/make-screenshot.swift`: mudou uma, mude as outras do mesmo grupo.

## Imagem do README

O overlay não aparece em capturas de tela (de propósito), então a imagem do
topo é uma cena desenhada, com a marca e os textos reais do menu, por:

```sh
swift Tools/make-screenshot.swift
```

Ela gera `Assets/screenshot-en.png` e `Assets/screenshot-pt-BR.png`. Se o menu
ou a marca mudarem, rode de novo.

## Traduções

O código está em inglês. Os textos do menu usam o próprio texto em inglês como
chave, e cada idioma tem a sua tradução em
`Resources/<idioma>.lproj/Localizable.strings` (hoje `en` e `pt-BR`). Para
acrescentar um idioma, copie `Resources/en.lproj` para
`Resources/<código>.lproj` e traduza o lado direito de cada linha. O
`./build.sh` recusa compilar se alguma chave do código faltar em algum idioma.

## Iniciar junto com o sistema

Ajustes do Sistema → Geral → Itens de Início e Extensões → "+" → `/Applications/Kandela.app`
(o `/km-instalar` muda para lá um item de início que já exista).

## Limitações conhecidas (vs. HazeOver pago)

- A troca do escurecimento entre janelas é instantânea (sem fade gradual
  entre janelas — o fade existe só ao ligar/desligar/mudar intensidade).
- Sem intensidade por monitor independente.
- Trocas de foco dentro do mesmo app são detectadas por polling (0,2 s),
  não por evento — imperceptível na prática, CPU ~0%.

## Licença

[MIT](LICENSE) © 2026 Kogumelo Informática Ltda
