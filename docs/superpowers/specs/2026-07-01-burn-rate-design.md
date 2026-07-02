# Burn Rate — Design

**Data**: 2026-07-01
**Status**: aprovado em brainstorm, aguardando plano de implementação

## Conceito

Simulador infinito de empresa de tecnologia/software. O jogador é fundador/CEO num mundo procedural hostil onde não existe vitória — existe sobreviver ao próximo ciclo. A empresa pode quebrar (permadeath da empresa), mas o mundo persiste: o jogador funda a próxima empresa no mesmo mundo, encontrando as cicatrizes da anterior.

**Pilares:**

1. **Decisões com trade-offs reais** — receita, fatores geopolíticos, econômicos e ambientais/regulatórios, fatores internos (satisfação dos funcionários), lucro/prejuízo. Toda escolha tem consequência em cascata e de longo prazo.
2. **Mundo procedural único por partida** — seed + geração via LLM local tornam cada mundo diferente.
3. **Sobrevivência permanente** — o mundo é cíclico e hostil; nenhuma posição é segura; quebrar faz parte do jogo.
4. **Simulação determinística, IA por cima** — o núcleo é balanceável e testável; o LLM enriquece, nunca decide mecânica sozinho nem é dependência.
5. **Comédia como identidade** — sátira da cultura tech no conteúdo do jogo, não como decoração (referências: série Two Point, tom da série *Silicon Valley*).

## Tom e comédia

Lições da série Two Point (Hospital/Campus), The Sims e Stardew Valley:

- **Os substantivos do jogo são as piadas**: segmentos de mercado satíricos ("Uber para X"), doenças corporativas como condições mecânicas visíveis ("Overdose de Reunião", "Intoxicação por Buzzword", "Síndrome do Pivô Crônico"), investidores caricatos, concorrentes com nomes ridículos. O baralho fixo e o worldgen do LLM nascem cômicos.
- **Canal de humor ambiente**: feed estilo Slack/news ticker com manchetes absurdas geradas pelo trilho de narração LLM — o jogo comenta a si mesmo enquanto o jogador decide (equivalente do tannoy/Two Point Radio).
- **Gente visível > números**: funcionários-chave são personagens nomeados com traits e quirks (gerados no worldgen), que protagonizam eventos e aparecem nas cartas. A moral agregada continua existindo por baixo, mas o jogador se apega a pessoas, não a médias.
- **Sistemas profundos sob pele leve**: dados ricos (DRE completo, históricos) disponíveis mas opcionais — a superfície é acessível e engraçada, a profundidade está a um clique.

## Plataforma e stack

- **Engine**: Godot 4 (GDScript).
- **LLM local**: Ollama no node debian (RTX 5060 Ti 16GB), via HTTP. Uso pontual.
- **Distribuição**: export desktop (Linux/Windows); export web possível no futuro.

## Loop de jogo

Híbrido turnos + eventos. Turno = 1 mês fiscal.

1. **Leitura** — briefing do mês: notícias do mundo (texto do LLM), relatórios internos, movimentos de concorrentes.
2. **Decisão** — alocação de orçamento por área (produto, marketing, infra, pessoas), contratações/demissões, preço, roadmap, dívida/captação.
3. **Resolução** — o motor simula o mês: mercado reage, concorrentes agem, DRE sai (receita, custos, lucro/prejuízo, caixa, runway).
4. **Eventos** — dilemas caem na mesa entre turnos ou interrompendo um (urgentes travam a tela). Origem: baralho fixo balanceado ou geração LLM validada por schema.

**Derrota**: caixa zerado sem crédito, ou aquisição hostil consumada. Game over da empresa; o save do mundo persiste (ex-funcionários no mercado, o concorrente que te matou agora dominante).

## Motor de simulação (determinístico, 3 camadas)

```mermaid
graph TD
    W[MUNDO<br/>macroeconomia: juros, câmbio, inflação<br/>geopolítica: tensões, sanções, regulação<br/>tech waves: disrupções] --> M
    M[MERCADO<br/>segmentos de software com TAM próprio<br/>5-10 concorrentes com arquétipos de estratégia<br/>pool de talento e salários] --> E
    E[EMPRESA<br/>finanças: DRE, caixa, dívida, equity<br/>produto: qualidade, dívida técnica, features<br/>pessoas: headcount, moral, senioridade, turnover<br/>reputação: clientes, mercado, imprensa]
    EV[SISTEMA DE EVENTOS] -.lê e escreve.-> W
    EV -.-> M
    EV -.-> E
```

- **Mundo**: variáveis macro evoluem por ciclos com ruído procedural (seed da partida). Pressão de cima pra baixo: juros altos secam funding, câmbio mexe em custo de cloud, regulação nova cria custo de compliance.
- **Mercado**: cada concorrente tem um arquétipo (agressor de preço, inovador, consolidador...) e reage ao mundo e ao jogador. Regras simples, sem IA.
- **Empresa**: tudo conectado — moral ← salários vs. mercado + carga + demissões recentes; produtividade ← moral + senioridade − dívida técnica; qualidade do produto → churn → receita.
- **Coeficientes em arquivos de dados** (JSON/TRES), não em código.
- **Núcleo em GDScript puro (`RefCounted`), sem nós de cena e sem importar UI** — roda headless.

## Mecânica: bolhas de tecnologia

Motor de ciclo do mundo e principal decisão-sob-incerteza do jogo. Tudo determinístico/seedado; o LLM só batiza e narra.

**Ciclo de vida (camada Mundo).** Periodicamente o mundo gera uma *tech wave* com nome satírico (worldgen/LLM). Cada bolha nasce com uma variável oculta `substância` (0-100), sorteada com a seed: alta = vinga (vira segmento permanente do mercado); baixa = colapsa. O jogador nunca vê o número — só sinais ruidosos.

**Fases visíveis** (modelo: hype cycle):

1. **Emergência** — nota de rodapé no feed. Adotar é barato, risco máximo.
2. **Hype** — investidores cobram "estratégia de X", concorrentes anunciam, salário de especialista triplica no pool de talento.
3. **Pico** — FOMO mecânico: não ter X custa reputação; ter X infla receita artificialmente (receita-de-bolha contabilizada separada por baixo).
4. **Resolução** — colapsa (receita-de-bolha evapora, writeoff, demissões, moral; o mundo ganha cicatriz e fica cético com bolhas parecidas) ou vinga (segmento permanente; early adopters têm vantagem estrutural, retardatários pagam caro).

**Decisões do jogador (camada Empresa)** — dosagem, não binário:

- **Ignorar**: zero custo agora; risco de atraso estrutural + arranhão de reputação no pico.
- **Explorar** (squad pequeno): hedge — rouba produtividade do produto principal, compra opção de escalar.
- **All-in / pivotar**: aposta a empresa; liderança se vingar, provável game over se colapsar.

**Sinais ruidosos** (onde mora a skill): o que concorrentes fazem de verdade (contratam vs. só anunciam), qualidade dos clientes early (pagantes reais vs. pilotos), opinião dos funcionários-chave conforme traits (cético "alérgico a hype" vs. entusiasta), relatórios de analistas compráveis (caros, às vezes errados). Sinais são amostras enviesadas da substância; informação melhora com dinheiro e gente boa, nunca vira certeza.

**Comédia embutida**: nomes das bolhas, manchetes do feed escalando em absurdo, doença corporativa "FOMO Agudo" no pico, colapso narrado pelo LLM como necrológio de imprensa.

## Sistema de eventos

Estrutura única para os dois trilhos:

```
Evento {
  gatilho: condição sobre o estado (ex: moral < 30 && demissões recentes)
  urgência: normal (briefing) | urgente (interrompe o turno)
  texto: título + narrativa
  opções: 2-4, cada uma com efeitos mecânicos tipados
  consequências: efeitos imediatos + efeitos atrasados (agendados N turnos à frente)
}
```

- **Trilho 1 — baralho fixo**: ~80-120 eventos escritos à mão, balanceados, com gatilhos sistêmicos. Espinha dorsal de qualidade garantida.
- **Trilho 2 — LLM**: gera eventos no mesmo formato via structured output (JSON schema).

**Guarda-rails do trilho LLM:**

- Efeitos restritos a um vocabulário fechado de operações (`moral -10`, `caixa -50k`, `reputação +5`...) com limites de magnitude por tier. O LLM escolhe da paleta; nunca inventa mecânica.
- JSON inválido ou fora dos limites → descarte + fallback pro baralho fixo.
- Geração em background com fila; o jogo nunca bloqueia esperando LLM.
- Sem LLM disponível, o jogo roda 100% com baralho fixo + templates de texto.

**LLM em 3 momentos:**

1. **Worldgen (uma vez, início da partida)**: cenário geopolítico inicial, nomes/personalidades dos concorrentes, "vibe" da era. Tela de loading.
2. **Narração (por turno)**: manchetes/e-mails únicos a partir do que o motor decidiu. 1-2 chamadas, pré-geradas durante a resolução.
3. **Dilemas (esporádico)**: 1 evento gerado a cada N turnos, misturado ao baralho.

## Apresentação

"Escritório vivo simples" — nem painel administrativo, nem arte pesada:

- Cena principal: o escritório como hub, com **personagens vetoriais simples circulando, balões de emoção e sight gags baratos** (dev dormindo no teclado, pilha de café crescendo com o crunch). Não é simulação espacial — é teatro do estado interno (moral, carga, caos). Elementos clicáveis levam às telas (financeiro, pessoas, produto, mercado, mundo).
- Game feel barato: tweens (números rolando, cartas com peso), som de papel/carimbo/notificação, screen shake sutil em crise. Juice amplifica, não substitui o loop — a diversão se prova no MVP-0 headless.
- Eventos como cartas físicas caindo na mesa; urgentes travam a tela com tarja vermelha.
- Gráficos de linha/barra nativos (`Line2D`/draw) para receita, caixa, moral — histórico visível.

## Persistência e testes

- **Save**: estado mundo+empresa serializado em JSON. Mundo persiste entre empresas.
- **Testes**: GUT, rodando headless (`godot --headless`).
- **Teste de sanidade econômica**: 500-1000 turnos com decisões heurísticas/aleatórias, verificando invariantes — sem NaN, economia não explode nem congela, e a sobrevivência média fica dentro de uma faixa-alvo (valor inicial: 24-60 turnos com decisões heurísticas; calibrar no MVP-0).

## Repositório e CI

Segue `homelab-docs/playbooks/app-repo-bootstrap.md` com adaptações conscientes (jogo Godot ≠ app com deploy contínuo):

| Item do playbook | Aqui |
| --- | --- |
| Forgejo fonte de verdade | Igual — repo `burn-rate` |
| Mirror GitHub | Sim, desde o início (projeto-vitrine, público) |
| `deploy.yml` (build+ship+deploy) | Não se aplica — substituído por export de builds como artefato (fase pós-MVP-1) |
| `quality.yml` (code-gates) | Adaptado: `gdformat --check` + `gdlint` (gdtoolkit) + GUT headless, incluindo o teste de sanidade econômica |
| SonarQube | Fora — não suporta GDScript; não forçar |
| Dockerização | Não se aplica ao produto; container só se necessário pro CI de teste headless |
| `actions/checkout` pinado por SHA, `runs-on: host` | Igual |

## Escopo — fases

1. **MVP-0 (headless)**: motor das 3 camadas + DRE + ciclo de bolhas (com nomes de placeholder) + ~20 eventos fixos, coberto por testes. Zero UI. É aqui que o jogo se prova divertido ou não.
2. **MVP-1 (jogável)**: UI mínima em Godot — briefing, 4-5 decisões de alocação, resolução, cartas de evento, game over. Sem LLM. Funcionários-chave já nomeados com traits (gerados por tabelas procedurais).
3. **MVP-2 (vivo)**: worldgen + narração via Ollama (incluindo o feed de humor ambiente), baralho expandido, dilemas gerados por LLM, escritório vivo com personagens e sight gags.

Fora de escopo (por ora): multiplayer, mobile, personagens conversacionais (chat com NPCs), múltiplos ramos além de tecnologia/software.
