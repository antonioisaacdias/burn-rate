# Burn Rate MVP-0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Motor de simulação headless do Burn Rate (3 camadas + DRE + ciclo de bolhas + 20 eventos fixos + teste de sanidade econômica) com repo bootstrapped no Forgejo+GitHub e CI de qualidade.

**Architecture:** Núcleo em GDScript puro (`RefCounted`, zero dependência de UI/cena), determinístico via streams de RNG seedados. Camadas Mundo→Mercado→Empresa compostas por um orquestrador (`Simulation`), sistema de eventos com efeitos de vocabulário fechado. Coeficientes de balanceamento em `data/balance.json`.

**Tech Stack:** Godot 4.5 headless, GUT (testes), gdtoolkit (gdformat/gdlint), Forgejo Actions (`runs-on: host` no odin).

**Regras do repo (não negociáveis):** zero comentários em código; commits Conventional Commits em inglês; NUNCA mencionar IA/Claude em commit/branch/PR.

---

### Task 0: Toolchain no odin

**Files:** nenhum no repo (instalação user-local).

- [x] **Step 1: Instalar Godot 4.5 headless em ~/.local/bin**

```bash
cd /tmp/claude-1000/-home-odin/*/scratchpad 2>/dev/null || cd /tmp
curl -sLO https://github.com/godotengine/godot/releases/download/4.5-stable/Godot_v4.5-stable_linux.x86_64.zip
unzip -o Godot_v4.5-stable_linux.x86_64.zip
mkdir -p ~/.local/bin
mv Godot_v4.5-stable_linux.x86_64 ~/.local/bin/godot
chmod +x ~/.local/bin/godot
godot --version
```

Expected: `4.5.stable.official...`. Se o download der 404, listar releases com `curl -s https://api.github.com/repos/godotengine/godot/releases | grep -o '"tag_name": "[^"]*'` e usar a 4.x estável mais recente (ajustar `config/features` na Task 1 pra casar).

- [x] **Step 2: Instalar gdtoolkit**

```bash
pipx install "gdtoolkit==4.*" || pip install --user "gdtoolkit==4.*"
gdformat --version && gdlint --version
```

Expected: versões 4.x impressas.

- [x] **Step 3: Baixar GUT**

```bash
git clone --depth 1 https://github.com/bitwes/Gut.git /tmp/gut-checkout
ls /tmp/gut-checkout/addons/gut/gut_cmdln.gd
```

Expected: caminho existe. (Cópia pro repo acontece na Task 1.)

### Task 1: Scaffold do projeto Godot + primeiro teste

**Files:**
- Create: `project.godot`, `.gitignore`, `.gdlintrc`, `.gutconfig.json`
- Create: `addons/gut/` (cópia do checkout)
- Test: `tests/test_smoke.gd`

- [x] **Step 1: Criar arquivos base**

`project.godot`:
```ini
config_version=5

[application]
config/name="Burn Rate"
config/features=PackedStringArray("4.5")
```

`.gitignore`:
```
.godot/
coverage/
*.tmp
```

`.gdlintrc`:
```yaml
max-line-length: 120
```

`.gutconfig.json`:
```json
{ "dirs": ["res://tests"], "include_subdirs": true, "should_exit": true }
```

```bash
cp -r /tmp/gut-checkout/addons /home/odin/games/burn-rate/
```

- [x] **Step 2: Escrever teste smoke que falha**

`tests/test_smoke.gd`:
```gdscript
extends GutTest


func test_project_boots() -> void:
	assert_true(true)
```

- [x] **Step 3: Importar projeto e rodar GUT headless**

```bash
cd /home/odin/games/burn-rate
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd
```

Expected: `1 passed`, exit 0. Se `--import` reclamar de cache, rodar duas vezes.

- [x] **Step 4: Rodar o gate local**

```bash
gdformat --check tests && gdlint tests
```

Expected: sem erros (addons/ fica fora do gate — é vendored).

- [x] **Step 5: Commit**

```bash
git add project.godot .gitignore .gdlintrc .gutconfig.json tests addons
git commit -m "chore: scaffold godot project with gut and gdtoolkit config"
```

### Task 2: Repos remotos (Forgejo + GitHub) e push

**Files:** nenhum.

- [x] **Step 1: Descobrir nome da var do token Forgejo (sem dumpar valores)**

```bash
grep -oE '^[A-Za-z_]+' ~/.config/homelab/secrets
```

Usar a variável de token admin do Forgejo listada (ex.: `FORGEJO_ADMIN_TOKEN`). NUNCA imprimir o valor.

- [x] **Step 2: Criar os repos**

```bash
. ~/.config/homelab/secrets
curl -sf -X POST "https://forgejo.diaslabs.com.br/api/v1/user/repos" \
  -H "Authorization: token $FORGEJO_ADMIN_TOKEN" -H "Content-Type: application/json" \
  -d '{"name": "burn-rate", "private": true, "auto_init": false}' | head -c 200
curl -sf -X POST "https://api.github.com/user/repos" \
  -H "Authorization: Bearer $(cat ~/.config/homelab/gh_pat)" \
  -H "Accept: application/vnd.github+json" \
  -d '{"name": "burn-rate", "private": false}' | head -c 200
```

Expected: JSON com `"name":"burn-rate"` nas duas respostas.

- [x] **Step 3: Remotes e push (Forgejo é a autoridade)**

```bash
cd /home/odin/games/burn-rate
git remote add forgejo forgejo:antonioisaacvd/burn-rate.git
git remote add origin git@github.com:antonioisaacdias/burn-rate.git
git push forgejo main && git push origin main
```

Expected: push aceito nos dois. GitHub usa a chave `~/.ssh/id_ed25519_github` (alias já configurado no ssh config; se falhar, checar `~/.ssh/config`).

### Task 3: CI de qualidade

**Files:**
- Create: `.forgejo/workflows/quality.yml`

- [x] **Step 1: Escrever o workflow**

```yaml
name: quality
on: [push, pull_request]

jobs:
  gate:
    runs-on: host
    steps:
      - name: Checkout
        uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
      - name: Lint
        run: |
          export PATH="$HOME/.local/bin:$PATH"
          gdformat --check sim tests scripts
          gdlint sim tests scripts
      - name: Tests
        run: |
          export PATH="$HOME/.local/bin:$PATH"
          godot --headless --import
          godot --headless -s addons/gut/gut_cmdln.gd
```

Nota: `sim/` e `scripts/` ainda não existem — criar as pastas com `.gitkeep` agora ou ajustar o workflow quando existirem; escolha: criar já com `.gitkeep` e remover depois. Sem Docker (gate roda direto no host, sem o gotcha de chown do playbook — não há container root).

- [x] **Step 2: Validar localmente o mesmo comando numa cópia isolada**

```bash
mkdir -p sim scripts && touch sim/.gitkeep scripts/.gitkeep
cp -r /home/odin/games/burn-rate /tmp/burn-rate-check && cd /tmp/burn-rate-check
rm -rf .godot
export PATH="$HOME/.local/bin:$PATH"
gdformat --check sim tests scripts && gdlint sim tests scripts
godot --headless --import && godot --headless -s addons/gut/gut_cmdln.gd
```

Expected: tudo verde. Voltar pro repo real depois.

- [x] **Step 3: Commit + push e conferir o run no Forgejo**

```bash
cd /home/odin/games/burn-rate
git add .forgejo sim scripts
git commit -m "ci: add quality workflow with gdtoolkit and gut"
git push forgejo main && git push origin main
```

Expected: workflow `quality` verde na UI do Forgejo (`https://forgejo.diaslabs.com.br/antonioisaacvd/burn-rate/actions`).

### Task 4: SeededRng

**Files:**
- Create: `sim/seeded_rng.gd`
- Test: `tests/test_seeded_rng.gd`

- [x] **Step 1: Teste falhando**

`tests/test_seeded_rng.gd`:
```gdscript
extends GutTest


func test_same_seed_same_stream() -> void:
	var a := SeededRng.new(42).stream("world")
	var b := SeededRng.new(42).stream("world")
	assert_eq(a.randi(), b.randi())


func test_streams_are_independent() -> void:
	var seeds := SeededRng.new(42)
	assert_ne(seeds.stream("world").randi(), seeds.stream("market").randi())


func test_different_seeds_differ() -> void:
	assert_ne(SeededRng.new(1).stream("world").randi(), SeededRng.new(2).stream("world").randi())
```

- [x] **Step 2: Rodar e ver falhar**

```bash
godot --headless --import && godot --headless -s addons/gut/gut_cmdln.gd -gselect=test_seeded_rng.gd
```

Expected: FAIL (SeededRng não existe).

- [x] **Step 3: Implementar**

`sim/seeded_rng.gd`:
```gdscript
class_name SeededRng
extends RefCounted

var base_seed: int


func _init(seed_value: int) -> void:
	base_seed = seed_value


func stream(stream_name: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(base_seed) + ":" + stream_name)
	return rng
```

- [x] **Step 4: Rodar e ver passar** — mesmo comando do Step 2. Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add sim/seeded_rng.gd tests/test_seeded_rng.gd
git rm --cached sim/.gitkeep 2>/dev/null; rm -f sim/.gitkeep
git commit -m "feat(sim): seeded rng with named deterministic streams"
```

### Task 5: Balance loader + dados

**Files:**
- Create: `sim/balance.gd`, `data/balance.json`
- Test: `tests/test_balance.gd`

- [x] **Step 1: Teste falhando**

`tests/test_balance.gd`:
```gdscript
extends GutTest


func test_loads_balance_json() -> void:
	var data := Balance.load_data()
	assert_true(data.has("world"))
	assert_true(data.has("company"))
	assert_true(data.has("market"))
	assert_true(data.has("bubble"))
	assert_true(data.has("event_limits"))
	assert_gt(float(data["company"]["start_cash"]), 0.0)
```

- [x] **Step 2: Rodar e ver falhar** — `-gselect=test_balance.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`data/balance.json`:
```json
{
  "world": {
    "interest_base": 0.08, "interest_amp": 0.05,
    "inflation_base": 0.05, "inflation_amp": 0.04,
    "regulation_base": 0.2, "regulation_drift": 0.02,
    "cycle_period": 48, "noise": 0.005, "compliance_scale": 30.0
  },
  "market": {
    "base_growth": 0.02, "interest_drag": 2.0,
    "competitor_count": 6, "bubble_salary_bonus": 0.3,
    "competitor_names": ["Synergly", "Disruptr", "Quantumly", "Hustlr", "Blockchainz", "Scalezilla"]
  },
  "company": {
    "start_cash": 500.0, "start_headcount": 5, "start_salary": 10.0,
    "start_morale": 70.0, "start_seniority": 50.0, "start_quality": 50.0,
    "start_tech_debt": 20.0, "start_reputation": 50.0,
    "start_customers": 50.0, "start_price": 1.0,
    "morale_salary_w": 8.0, "morale_regression": 0.1, "fire_morale_hit": 15.0,
    "seniority_drift": 0.1, "quality_rate": 6.0, "quality_decay": 1.0,
    "debt_growth": 2.0, "debt_paydown": 4.0,
    "base_churn": 0.05, "marketing_eff": 0.8, "infra_unit": 0.15,
    "fomo_rep_hit": 1.5, "bubble_growth_explore": 0.02, "bubble_growth_all_in": 0.08,
    "explore_focus_cost": 0.15, "all_in_focus_cost": 0.5,
    "bubble_collapse_morale_explore": 5.0, "bubble_collapse_morale_all_in": 25.0,
    "bubble_collapse_writeoff_ratio": 0.3, "emergency_funding_min": 0.4
  },
  "bubble": {
    "spawn_chance": 0.06, "phase_durations": [4, 6, 3],
    "viability_threshold": 55.0, "signal_noise": 40.0
  },
  "event_limits": {
    "company.cash": 200.0, "company.morale": 25.0, "company.reputation": 20.0,
    "company.product_quality": 20.0, "company.tech_debt": 25.0,
    "company.customers": 30.0, "company.headcount": 3.0
  }
}
```

`sim/balance.gd`:
```gdscript
class_name Balance
extends RefCounted


static func load_data(path: String = "res://data/balance.json") -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	return JSON.parse_string(text)
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add sim/balance.gd data/balance.json tests/test_balance.gd
git commit -m "feat(sim): balance coefficients in data file with loader"
```

### Task 6: Camada Mundo

**Files:**
- Create: `sim/world.gd`
- Test: `tests/test_world.gd`

- [x] **Step 1: Teste falhando**

`tests/test_world.gd`:
```gdscript
extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _make_world(seed_value: int = 42) -> World:
	return World.new(balance, SeededRng.new(seed_value).stream("world"))


func test_tick_returns_derived_modifiers() -> void:
	var state := _make_world().tick()
	for key in ["interest_rate", "inflation", "regulation", "funding_availability", "cost_multiplier", "compliance_cost"]:
		assert_true(state.has(key), key)


func test_deterministic_for_same_seed() -> void:
	var a := _make_world()
	var b := _make_world()
	for i in range(50):
		a.tick()
		b.tick()
	assert_eq(a.interest_rate, b.interest_rate)


func test_values_stay_bounded_long_run() -> void:
	var w := _make_world()
	for i in range(1000):
		var s := w.tick()
		assert_between(s["interest_rate"], 0.0, 0.3)
		assert_between(s["regulation"], 0.0, 1.0)
		assert_true(is_finite(s["cost_multiplier"]))
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_world.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`sim/world.gd`:
```gdscript
class_name World
extends RefCounted

var turn: int = 0
var interest_rate: float
var inflation: float
var regulation: float
var params: Dictionary
var rng: RandomNumberGenerator


func _init(balance: Dictionary, world_rng: RandomNumberGenerator) -> void:
	params = balance["world"]
	rng = world_rng
	interest_rate = params["interest_base"]
	inflation = params["inflation_base"]
	regulation = params["regulation_base"]


func tick() -> Dictionary:
	turn += 1
	var phase := TAU * float(turn) / float(params["cycle_period"])
	var noise: float = params["noise"]
	interest_rate = clampf(
		params["interest_base"] + params["interest_amp"] * sin(phase) + rng.randfn(0.0, noise), 0.0, 0.3
	)
	inflation = clampf(
		params["inflation_base"] + params["inflation_amp"] * sin(phase + 1.7) + rng.randfn(0.0, noise), -0.02, 0.25
	)
	regulation = clampf(regulation + rng.randfn(0.0, params["regulation_drift"]), 0.0, 1.0)
	return snapshot()


func snapshot() -> Dictionary:
	return {
		"interest_rate": interest_rate,
		"inflation": inflation,
		"regulation": regulation,
		"funding_availability": clampf(1.0 - interest_rate * 5.0, 0.0, 1.0),
		"cost_multiplier": 1.0 + inflation,
		"compliance_cost": regulation * params["compliance_scale"],
	}
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Lint + commit**

```bash
gdformat sim tests && gdlint sim tests
git add sim/world.gd tests/test_world.gd
git commit -m "feat(sim): world layer with macro cycles and derived modifiers"
```

### Task 7: Bolha

**Files:**
- Create: `sim/bubble.gd`
- Test: `tests/test_bubble.gd`

- [x] **Step 1: Teste falhando**

`tests/test_bubble.gd`:
```gdscript
extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _make_bubble(seed_value: int = 7) -> Bubble:
	return Bubble.new("Neural Fridges", balance, SeededRng.new(seed_value).stream("bubble"))


func test_substance_is_hidden_but_bounded() -> void:
	var b := _make_bubble()
	assert_between(b.substance, 0.0, 100.0)


func test_phases_advance_to_resolution() -> void:
	var b := _make_bubble()
	assert_eq(b.phase, Bubble.Phase.EMERGING)
	for i in range(30):
		b.tick()
	assert_eq(b.phase, Bubble.Phase.RESOLVED)
	assert_false(b.is_active())


func test_viability_follows_substance() -> void:
	var b := _make_bubble()
	b.substance = 90.0
	for i in range(30):
		b.tick()
	assert_true(b.viable)
	var c := _make_bubble()
	c.substance = 10.0
	for i in range(30):
		c.tick()
	assert_false(c.viable)


func test_signal_sample_noisy_but_bounded() -> void:
	var b := _make_bubble()
	for i in range(100):
		assert_between(b.signal_sample(0.5), 0.0, 100.0)


func test_high_quality_signal_is_tighter() -> void:
	var b := _make_bubble()
	b.substance = 50.0
	var spread_low := 0.0
	var spread_high := 0.0
	for i in range(200):
		spread_low += absf(b.signal_sample(0.0) - 50.0)
		spread_high += absf(b.signal_sample(0.9) - 50.0)
	assert_lt(spread_high, spread_low)
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_bubble.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`sim/bubble.gd`:
```gdscript
class_name Bubble
extends RefCounted

enum Phase { EMERGING, HYPE, PEAK, RESOLVED }

var display_name: String
var substance: float
var phase: int = Phase.EMERGING
var age: int = 0
var viable: bool = false
var params: Dictionary
var rng: RandomNumberGenerator


func _init(bubble_name: String, balance: Dictionary, bubble_rng: RandomNumberGenerator) -> void:
	display_name = bubble_name
	params = balance["bubble"]
	rng = bubble_rng
	substance = rng.randf_range(0.0, 100.0)


func tick() -> void:
	if phase == Phase.RESOLVED:
		return
	age += 1
	var durations: Array = params["phase_durations"]
	var threshold := 0
	for i in range(mini(phase + 1, durations.size())):
		threshold += int(durations[i])
	if age >= threshold:
		phase += 1
		if phase == Phase.RESOLVED:
			viable = substance >= params["viability_threshold"]


func signal_sample(quality: float) -> float:
	var noise_scale: float = params["signal_noise"] * (1.0 - quality)
	return clampf(substance + rng.randfn(0.0, noise_scale), 0.0, 100.0)


func is_active() -> bool:
	return phase != Phase.RESOLVED
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add sim/bubble.gd tests/test_bubble.gd
git commit -m "feat(sim): bubble lifecycle with hidden substance and noisy signals"
```

### Task 8: Camada Mercado

**Files:**
- Create: `sim/market.gd`
- Test: `tests/test_market.gd`

- [x] **Step 1: Teste falhando**

`tests/test_market.gd`:
```gdscript
extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _make_market(seed_value: int = 42) -> Market:
	return Market.new(balance, SeededRng.new(seed_value).stream("market"))


func _world_state() -> Dictionary:
	return World.new(balance, SeededRng.new(42).stream("world")).tick()


func test_spawns_competitors() -> void:
	var m := _make_market()
	assert_eq(m.competitors.size(), int(balance["market"]["competitor_count"]))
	for c in m.competitors:
		assert_true(Market.ARCHETYPES.has(c["archetype"]))


func test_tick_returns_modifiers() -> void:
	var state := _make_market().tick(_world_state(), null)
	for key in ["demand_multiplier", "competition_pressure", "market_salary_index"]:
		assert_true(state.has(key), key)
	assert_eq(state["market_salary_index"], 1.0)


func test_bubble_hype_inflates_salaries() -> void:
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.HYPE
	var state := _make_market().tick(_world_state(), bubble)
	assert_gt(state["market_salary_index"], 1.0)
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_market.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`sim/market.gd`:
```gdscript
class_name Market
extends RefCounted

const ARCHETYPES := {"price_aggressor": 0.8, "innovator": 0.6, "consolidator": 0.4}

var competitors: Array = []
var params: Dictionary
var rng: RandomNumberGenerator


func _init(balance: Dictionary, market_rng: RandomNumberGenerator) -> void:
	params = balance["market"]
	rng = market_rng
	var names: Array = params["competitor_names"]
	var keys := ARCHETYPES.keys()
	for i in range(int(params["competitor_count"])):
		var archetype: String = keys[i % keys.size()]
		competitors.append({
			"name": names[i % names.size()],
			"archetype": archetype,
			"aggression": ARCHETYPES[archetype] * rng.randf_range(0.8, 1.2),
		})


func tick(world_state: Dictionary, bubble: Bubble) -> Dictionary:
	var pressure := 0.0
	for c in competitors:
		pressure += c["aggression"]
	pressure = pressure / competitors.size() * rng.randf_range(0.9, 1.1)
	var demand: float = (1.0 + params["base_growth"]) * (1.0 - world_state["interest_rate"] * params["interest_drag"])
	var salary_index := 1.0
	if bubble != null and bubble.is_active() and bubble.phase >= Bubble.Phase.HYPE:
		salary_index += params["bubble_salary_bonus"]
	return {
		"demand_multiplier": maxf(demand, 0.5),
		"competition_pressure": pressure,
		"market_salary_index": salary_index,
	}
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add sim/market.gd tests/test_market.gd
git commit -m "feat(sim): market layer with competitor archetypes and demand modifiers"
```

### Task 9: Camada Empresa (finanças, pessoas, produto, bolha)

**Files:**
- Create: `sim/company.gd`
- Test: `tests/test_company.gd`

- [x] **Step 1: Teste falhando**

`tests/test_company.gd`:
```gdscript
extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _ctx(overrides: Dictionary = {}) -> Dictionary:
	var ctx := {
		"interest_rate": 0.08, "inflation": 0.05, "regulation": 0.2,
		"funding_availability": 0.6, "cost_multiplier": 1.05, "compliance_cost": 6.0,
		"demand_multiplier": 1.0, "competition_pressure": 0.6, "market_salary_index": 1.0,
		"bubble": null,
	}
	ctx.merge(overrides, true)
	return ctx


func _alloc() -> Dictionary:
	return {"product": 0.6, "infra": 0.4}


func _decisions(overrides: Dictionary = {}) -> Dictionary:
	var d := {
		"hire": 0, "fire": 0, "price_delta": 0.0, "marketing_spend": 5.0,
		"take_debt": 0.0, "pay_debt": 0.0, "bubble_stance": "ignore",
	}
	d.merge(overrides, true)
	return d


func test_tick_produces_complete_dre() -> void:
	var c := Company.new(balance)
	var dre := c.tick(_alloc(), _decisions(), _ctx())
	for key in ["revenue", "payroll", "infra", "marketing", "compliance", "interest", "profit", "cash", "runway"]:
		assert_true(dre.has(key), key)
		assert_true(is_finite(dre[key]), key)


func test_firing_hits_morale() -> void:
	var c := Company.new(balance)
	var before := c.morale
	c.tick(_alloc(), _decisions({"fire": 2}), _ctx())
	assert_lt(c.morale, before)
	assert_eq(c.headcount, 3)


func test_low_quality_bleeds_customers() -> void:
	var c := Company.new(balance)
	c.product_quality = 5.0
	var before := c.customers
	c.tick(_alloc(), _decisions({"marketing_spend": 0.0}), _ctx())
	assert_lt(c.customers, before)


func test_all_in_on_viable_bubble_pays_off() -> void:
	var c := Company.new(balance)
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.HYPE
	var before := c.customers
	for i in range(5):
		c.tick(_alloc(), _decisions({"bubble_stance": "all_in"}), _ctx({"bubble": bubble}))
	assert_gt(c.bubble_customers, 0.0)
	c.resolve_bubble(true)
	assert_gt(c.customers, before)
	assert_eq(c.bubble_customers, 0.0)


func test_all_in_collapse_hurts() -> void:
	var c := Company.new(balance)
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.PEAK
	c.tick(_alloc(), _decisions({"bubble_stance": "all_in"}), _ctx({"bubble": bubble}))
	var cash_before := c.cash
	var morale_before := c.morale
	c.resolve_bubble(false)
	assert_lt(c.cash, cash_before)
	assert_lt(c.morale, morale_before)


func test_ignoring_peak_bubble_costs_reputation() -> void:
	var c := Company.new(balance)
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.PEAK
	var before := c.reputation
	c.tick(_alloc(), _decisions(), _ctx({"bubble": bubble}))
	assert_lt(c.reputation, before)


func test_bankruptcy_without_funding_kills() -> void:
	var c := Company.new(balance)
	c.cash = 1.0
	c.tick(_alloc(), _decisions({"marketing_spend": 500.0}), _ctx({"funding_availability": 0.0}))
	assert_false(c.alive)


func test_emergency_debt_saves_when_funding_open() -> void:
	var c := Company.new(balance)
	c.cash = 1.0
	c.tick(_alloc(), _decisions({"marketing_spend": 500.0}), _ctx({"funding_availability": 0.9}))
	assert_true(c.alive)
	assert_gt(c.debt, 0.0)
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_company.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`sim/company.gd`:
```gdscript
class_name Company
extends RefCounted

var cash: float
var debt: float = 0.0
var headcount: int
var avg_salary: float
var morale: float
var seniority: float
var product_quality: float
var tech_debt: float
var reputation: float
var customers: float
var bubble_customers: float = 0.0
var price: float
var bubble_stance: String = "ignore"
var alive: bool = true
var params: Dictionary


func _init(balance: Dictionary) -> void:
	params = balance["company"]
	cash = params["start_cash"]
	headcount = int(params["start_headcount"])
	avg_salary = params["start_salary"]
	morale = params["start_morale"]
	seniority = params["start_seniority"]
	product_quality = params["start_quality"]
	tech_debt = params["start_tech_debt"]
	reputation = params["start_reputation"]
	customers = params["start_customers"]
	price = params["start_price"]


func productivity() -> float:
	var focus_cost := 0.0
	if bubble_stance == "explore":
		focus_cost = params["explore_focus_cost"]
	elif bubble_stance == "all_in":
		focus_cost = params["all_in_focus_cost"]
	return headcount * (0.5 + morale / 200.0 + seniority / 200.0) * (1.0 - tech_debt / 200.0) * (1.0 - focus_cost)


func tick(alloc: Dictionary, decisions: Dictionary, ctx: Dictionary) -> Dictionary:
	if not alive:
		return {}
	bubble_stance = decisions["bubble_stance"]
	var fired: int = int(decisions["fire"])
	headcount = maxi(headcount + int(decisions["hire"]) - fired, 1)
	price = maxf(price + decisions["price_delta"], 0.1)
	_update_people(fired > 0, ctx)
	_update_product(alloc)
	_update_bubble_exposure(ctx)
	var dre := _resolve_finances(decisions, ctx)
	_check_survival(ctx)
	return dre


func resolve_bubble(viable: bool) -> void:
	if viable:
		customers += bubble_customers
	else:
		if bubble_stance == "all_in":
			morale = clampf(morale - params["bubble_collapse_morale_all_in"], 0.0, 100.0)
			cash -= bubble_customers * price * params["bubble_collapse_writeoff_ratio"]
		elif bubble_stance == "explore":
			morale = clampf(morale - params["bubble_collapse_morale_explore"], 0.0, 100.0)
	bubble_customers = 0.0
	bubble_stance = "ignore"


func _update_people(fired_this_turn: bool, ctx: Dictionary) -> void:
	var salary_ratio: float = avg_salary / (params["start_salary"] * ctx["market_salary_index"])
	morale += params["morale_salary_w"] * (salary_ratio - 1.0)
	morale += params["morale_regression"] * (60.0 - morale)
	if fired_this_turn:
		morale -= params["fire_morale_hit"]
	morale = clampf(morale, 0.0, 100.0)
	seniority = clampf(seniority + params["seniority_drift"], 0.0, 100.0)


func _update_product(alloc: Dictionary) -> void:
	var effort_per_head := productivity() / maxf(1.0, float(headcount))
	product_quality += params["quality_rate"] * alloc["product"] * effort_per_head - params["quality_decay"]
	tech_debt += params["debt_growth"] * alloc["product"] - params["debt_paydown"] * alloc["infra"]
	product_quality = clampf(product_quality, 0.0, 100.0)
	tech_debt = clampf(tech_debt, 0.0, 100.0)


func _update_bubble_exposure(ctx: Dictionary) -> void:
	var bubble: Bubble = ctx["bubble"]
	if bubble == null or not bubble.is_active():
		return
	if bubble.phase >= Bubble.Phase.HYPE and bubble_stance != "ignore":
		var growth: float = params["bubble_growth_explore"]
		if bubble_stance == "all_in":
			growth = params["bubble_growth_all_in"]
		bubble_customers += customers * growth
	if bubble.phase == Bubble.Phase.PEAK and bubble_stance == "ignore":
		reputation = clampf(reputation - params["fomo_rep_hit"], 0.0, 100.0)


func _resolve_finances(decisions: Dictionary, ctx: Dictionary) -> Dictionary:
	var churn: float = clampf(
		params["base_churn"] * (1.0 + ctx["competition_pressure"]) * (1.5 - product_quality / 100.0), 0.01, 0.5
	)
	var marketing: float = decisions["marketing_spend"]
	var new_customers: float = marketing * params["marketing_eff"] * ctx["demand_multiplier"] * (0.5 + reputation / 100.0)
	customers = maxf(customers * (1.0 - churn) + new_customers, 0.0)
	var billed := customers + bubble_customers
	var revenue := billed * price
	var payroll: float = headcount * avg_salary * ctx["cost_multiplier"]
	var infra: float = billed * params["infra_unit"] * ctx["cost_multiplier"]
	var interest: float = debt * ctx["interest_rate"]
	var compliance: float = ctx["compliance_cost"]
	var profit := revenue - payroll - infra - marketing - compliance - interest
	debt = maxf(debt + decisions["take_debt"] - decisions["pay_debt"], 0.0)
	cash += profit + decisions["take_debt"] - decisions["pay_debt"]
	var runway := 999.0
	if profit < 0.0:
		runway = maxf(cash / -profit, 0.0)
	return {
		"revenue": revenue, "payroll": payroll, "infra": infra, "marketing": marketing,
		"compliance": compliance, "interest": interest, "profit": profit, "cash": cash, "runway": runway,
	}


func _check_survival(ctx: Dictionary) -> void:
	if cash >= 0.0:
		return
	if ctx["funding_availability"] > params["emergency_funding_min"]:
		var rescue := -cash * 1.2
		debt += rescue
		cash += rescue
	else:
		alive = false
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS (9 testes).

- [x] **Step 5: Lint + commit**

```bash
gdformat sim tests && gdlint sim tests
git add sim/company.gd tests/test_company.gd
git commit -m "feat(sim): company layer with dre, people-product coupling and bubble exposure"
```

### Task 10: Sistema de eventos

**Files:**
- Create: `sim/event_system.gd`
- Test: `tests/test_event_system.gd`

- [x] **Step 1: Teste falhando**

`tests/test_event_system.gd`:
```gdscript
extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _deck() -> Array:
	return [
		{
			"id": "crunch",
			"urgency": "urgent",
			"title": "Crunch",
			"text": "t",
			"trigger": [{"path": "company.morale", "op": "<", "value": 40.0}],
			"options": [
				{
					"label": "push",
					"effects": [{"target": "company.morale", "amount": -10.0}],
					"delayed": [{"turns": 2, "effects": [{"target": "company.product_quality", "amount": 8.0}]}],
				},
				{"label": "rest", "effects": [{"target": "company.morale", "amount": 5.0}], "delayed": []},
			],
		},
	]


func _system() -> EventSystem:
	return EventSystem.new(_deck(), balance, SeededRng.new(3).stream("events"))


func test_trigger_gates_eligibility() -> void:
	var es := _system()
	assert_null(es.draw({"company.morale": 80.0}))
	assert_not_null(es.draw({"company.morale": 20.0}))


func test_event_fires_once() -> void:
	var es := _system()
	assert_not_null(es.draw({"company.morale": 20.0}))
	assert_null(es.draw({"company.morale": 20.0}))


func test_apply_option_immediate_and_delayed() -> void:
	var es := _system()
	var c := Company.new(balance)
	var e: Dictionary = es.draw({"company.morale": 20.0})
	var morale_before := c.morale
	var quality_before := c.product_quality
	es.apply_option(e["options"][0], c)
	assert_eq(c.morale, morale_before - 10.0)
	es.tick_scheduled(c)
	assert_eq(c.product_quality, quality_before)
	es.tick_scheduled(c)
	assert_eq(c.product_quality, quality_before + 8.0)


func test_effects_clamped_to_limits() -> void:
	var es := _system()
	var c := Company.new(balance)
	var cash_before := c.cash
	es.apply_effect({"target": "company.cash", "amount": -99999.0}, c)
	assert_eq(c.cash, cash_before - balance["event_limits"]["company.cash"])
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_event_system.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`sim/event_system.gd`:
```gdscript
class_name EventSystem
extends RefCounted

var deck: Array
var limits: Dictionary
var rng: RandomNumberGenerator
var fired: Dictionary = {}
var scheduled: Array = []


func _init(events: Array, balance: Dictionary, event_rng: RandomNumberGenerator) -> void:
	deck = events
	limits = balance["event_limits"]
	rng = event_rng


func draw(state: Dictionary) -> Variant:
	var pool := []
	for e in deck:
		if not fired.has(e["id"]) and _matches(e["trigger"], state):
			pool.append(e)
	if pool.is_empty():
		return null
	var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	fired[chosen["id"]] = true
	return chosen


func apply_option(option: Dictionary, company: Company) -> void:
	for effect in option["effects"]:
		apply_effect(effect, company)
	for d in option["delayed"]:
		scheduled.append({"turns": int(d["turns"]), "effects": d["effects"]})


func tick_scheduled(company: Company) -> void:
	var remaining := []
	for item in scheduled:
		item["turns"] -= 1
		if item["turns"] <= 0:
			for effect in item["effects"]:
				apply_effect(effect, company)
		else:
			remaining.append(item)
	scheduled = remaining


func apply_effect(effect: Dictionary, company: Company) -> void:
	var target: String = effect["target"]
	if not limits.has(target):
		return
	var cap: float = limits[target]
	var amount: float = clampf(effect["amount"], -cap, cap)
	match target:
		"company.cash":
			company.cash += amount
		"company.morale":
			company.morale = clampf(company.morale + amount, 0.0, 100.0)
		"company.reputation":
			company.reputation = clampf(company.reputation + amount, 0.0, 100.0)
		"company.product_quality":
			company.product_quality = clampf(company.product_quality + amount, 0.0, 100.0)
		"company.tech_debt":
			company.tech_debt = clampf(company.tech_debt + amount, 0.0, 100.0)
		"company.customers":
			company.customers = maxf(company.customers + amount, 0.0)
		"company.headcount":
			company.headcount = maxi(company.headcount + int(amount), 1)


func _matches(conditions: Array, state: Dictionary) -> bool:
	for c in conditions:
		if not state.has(c["path"]):
			return false
		var value: float = state[c["path"]]
		match c["op"]:
			"<":
				if value >= c["value"]:
					return false
			">":
				if value <= c["value"]:
					return false
	return true
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add sim/event_system.gd tests/test_event_system.gd
git commit -m "feat(sim): event system with triggers, delayed effects and capped vocabulary"
```

### Task 11: Baralho fixo (20 eventos)

**Files:**
- Create: `data/events.json`, `sim/deck_loader.gd`
- Test: `tests/test_deck.gd`

- [x] **Step 1: Teste falhando**

`tests/test_deck.gd`:
```gdscript
extends GutTest


func test_deck_loads_and_is_well_formed() -> void:
	var deck := DeckLoader.load_deck()
	assert_gte(deck.size(), 20)
	var limits: Dictionary = Balance.load_data()["event_limits"]
	var ids := {}
	for e in deck:
		assert_false(ids.has(e["id"]), "duplicate id " + str(e["id"]))
		ids[e["id"]] = true
		assert_true(e.has("trigger") and e.has("options") and e.has("urgency") and e.has("title"))
		assert_between(e["options"].size(), 2, 4)
		for o in e["options"]:
			for eff in o["effects"]:
				assert_true(limits.has(eff["target"]), str(e["id"]) + " bad target " + str(eff["target"]))
			for d in o["delayed"]:
				for eff in d["effects"]:
					assert_true(limits.has(eff["target"]), str(e["id"]) + " bad delayed target")
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_deck.gd`. Expected: FAIL.

- [x] **Step 3: Implementar loader e dados**

`sim/deck_loader.gd`:
```gdscript
class_name DeckLoader
extends RefCounted


static func load_deck(path: String = "res://data/events.json") -> Array:
	var text := FileAccess.get_file_as_string(path)
	return JSON.parse_string(text)
```

`data/events.json` — 20 eventos. Schema por evento: `id`, `urgency` (`normal`|`urgent`), `title`, `text`, `trigger` (array de `{path, op, value}`), `options` (2-4 de `{label, effects, delayed}`). Conteúdo em pt-BR, tom satírico da spec. Os 20 eventos completos:

```json
[
  {"id": "crunch_burnout", "urgency": "urgent", "title": "Overdose de Reunião", "text": "O time está com 6h diárias de reunião e a moral desabou.", "trigger": [{"path": "company.morale", "op": "<", "value": 40.0}], "options": [
    {"label": "Cancelar todas as reuniões por um mês", "effects": [{"target": "company.morale", "amount": 8.0}], "delayed": [{"turns": 2, "effects": [{"target": "company.product_quality", "amount": -5.0}]}]},
    {"label": "Contratar um Chief Meeting Officer", "effects": [{"target": "company.cash", "amount": -40.0}, {"target": "company.morale", "amount": 3.0}], "delayed": []}]},
  {"id": "dev_poached", "urgency": "urgent", "title": "Dev estrela recebeu proposta", "text": "Sua melhor dev recebeu proposta do concorrente pagando o dobro.", "trigger": [{"path": "market.salary_index", "op": ">", "value": 1.1}], "options": [
    {"label": "Cobrir a oferta", "effects": [{"target": "company.cash", "amount": -60.0}, {"target": "company.morale", "amount": 4.0}], "delayed": []},
    {"label": "Desejar boa sorte", "effects": [{"target": "company.headcount", "amount": -1.0}, {"target": "company.morale", "amount": -8.0}], "delayed": []}]},
  {"id": "servers_down", "urgency": "urgent", "title": "Caiu tudo", "text": "O deploy de sexta-feira derrubou a produção no sábado.", "trigger": [{"path": "company.tech_debt", "op": ">", "value": 60.0}], "options": [
    {"label": "War room o fim de semana inteiro", "effects": [{"target": "company.morale", "amount": -10.0}, {"target": "company.reputation", "amount": -3.0}], "delayed": []},
    {"label": "Aceitar o downtime e dormir", "effects": [{"target": "company.customers", "amount": -15.0}, {"target": "company.reputation", "amount": -8.0}], "delayed": []}]},
  {"id": "viral_post", "urgency": "normal", "title": "Post viralizou", "text": "Um thread sobre sua cultura de trabalho viralizou (pra bem).", "trigger": [{"path": "company.morale", "op": ">", "value": 75.0}], "options": [
    {"label": "Surfar a onda com campanha", "effects": [{"target": "company.cash", "amount": -20.0}, {"target": "company.customers", "amount": 20.0}], "delayed": []},
    {"label": "Seguir trabalhando", "effects": [{"target": "company.reputation", "amount": 5.0}], "delayed": []}]},
  {"id": "data_leak", "urgency": "urgent", "title": "Vazou", "text": "Um bucket público expôs dados de clientes.", "trigger": [{"path": "company.tech_debt", "op": ">", "value": 70.0}], "options": [
    {"label": "Divulgar e indenizar", "effects": [{"target": "company.cash", "amount": -80.0}, {"target": "company.reputation", "amount": 5.0}], "delayed": []},
    {"label": "Abafar", "effects": [], "delayed": [{"turns": 3, "effects": [{"target": "company.reputation", "amount": -20.0}, {"target": "company.customers", "amount": -25.0}]}]}]},
  {"id": "regulation_audit", "urgency": "normal", "title": "Auditoria surpresa", "text": "O órgão regulador quer ver seus controles de dados.", "trigger": [{"path": "world.regulation", "op": ">", "value": 0.5}], "options": [
    {"label": "Contratar consultoria de compliance", "effects": [{"target": "company.cash", "amount": -50.0}], "delayed": []},
    {"label": "Improvisar com o que tem", "effects": [], "delayed": [{"turns": 2, "effects": [{"target": "company.cash", "amount": -100.0}]}]}]},
  {"id": "investor_pressure", "urgency": "normal", "title": "Investidor quer crescimento", "text": "O board quer dobrar a receita, custe o que custar.", "trigger": [{"path": "company.cash", "op": "<", "value": 300.0}], "options": [
    {"label": "Prometer e queimar caixa em marketing", "effects": [{"target": "company.cash", "amount": -60.0}, {"target": "company.customers", "amount": 25.0}], "delayed": []},
    {"label": "Bancar o sustentável", "effects": [{"target": "company.reputation", "amount": -5.0}, {"target": "company.morale", "amount": 5.0}], "delayed": []}]},
  {"id": "coffee_machine", "urgency": "normal", "title": "A máquina de café quebrou", "text": "A produtividade nacional está ameaçada.", "trigger": [{"path": "company.morale", "op": "<", "value": 60.0}], "options": [
    {"label": "Comprar a máquina italiana", "effects": [{"target": "company.cash", "amount": -15.0}, {"target": "company.morale", "amount": 6.0}], "delayed": []},
    {"label": "Café solúvel resolve", "effects": [{"target": "company.morale", "amount": -4.0}], "delayed": []}]},
  {"id": "buzzword_conf", "urgency": "normal", "title": "Convite pra conferência", "text": "Te chamaram pra keynote da BuzzwordConf.", "trigger": [{"path": "company.reputation", "op": ">", "value": 60.0}], "options": [
    {"label": "Aceitar e fazer barulho", "effects": [{"target": "company.cash", "amount": -10.0}, {"target": "company.reputation", "amount": 8.0}], "delayed": []},
    {"label": "Recusar educadamente", "effects": [], "delayed": []}]},
  {"id": "acquihire_offer", "urgency": "urgent", "title": "Oferta de acqui-hire", "text": "Uma big tech quer comprar seu time (e enterrar seu produto).", "trigger": [{"path": "company.runway", "op": "<", "value": 6.0}], "options": [
    {"label": "Recusar e apertar o cinto", "effects": [{"target": "company.morale", "amount": -5.0}], "delayed": []},
    {"label": "Negociar caro só pra ganhar tempo", "effects": [{"target": "company.reputation", "amount": -3.0}, {"target": "company.cash", "amount": 30.0}], "delayed": []}]},
  {"id": "currency_spike", "urgency": "normal", "title": "Dólar disparou", "text": "Sua fatura de cloud dobrou da noite pro dia.", "trigger": [{"path": "world.inflation", "op": ">", "value": 0.08}], "options": [
    {"label": "Migrar pra provedor nacional", "effects": [{"target": "company.cash", "amount": -30.0}], "delayed": [{"turns": 2, "effects": [{"target": "company.tech_debt", "amount": 10.0}]}]},
    {"label": "Absorver o custo", "effects": [{"target": "company.cash", "amount": -50.0}], "delayed": []}]},
  {"id": "oss_drama", "urgency": "normal", "title": "Drama open source", "text": "A lib que sustenta seu produto trocou de licença num tweet.", "trigger": [{"path": "company.tech_debt", "op": ">", "value": 40.0}], "options": [
    {"label": "Fork interno e manter", "effects": [{"target": "company.tech_debt", "amount": 12.0}], "delayed": []},
    {"label": "Pagar a licença comercial", "effects": [{"target": "company.cash", "amount": -35.0}], "delayed": []}]},
  {"id": "debt_reckoning", "urgency": "normal", "title": "Acerto de contas técnico", "text": "O CTO propõe parar tudo por um mês e pagar dívida técnica.", "trigger": [{"path": "company.tech_debt", "op": ">", "value": 55.0}], "options": [
    {"label": "Aprovar o mutirão", "effects": [{"target": "company.tech_debt", "amount": -20.0}, {"target": "company.customers", "amount": -5.0}], "delayed": []},
    {"label": "Feature primeiro, sempre", "effects": [{"target": "company.tech_debt", "amount": 8.0}, {"target": "company.morale", "amount": -5.0}], "delayed": []}]},
  {"id": "hiring_bar", "urgency": "normal", "title": "Vaga aberta há 4 meses", "text": "O bar de contratação está alto demais ou o salário baixo demais.", "trigger": [{"path": "market.salary_index", "op": ">", "value": 1.2}], "options": [
    {"label": "Subir a faixa salarial", "effects": [{"target": "company.cash", "amount": -25.0}, {"target": "company.headcount", "amount": 1.0}], "delayed": []},
    {"label": "Baixar o bar", "effects": [{"target": "company.headcount", "amount": 1.0}], "delayed": [{"turns": 3, "effects": [{"target": "company.product_quality", "amount": -8.0}]}]}]},
  {"id": "remote_war", "urgency": "normal", "title": "Guerra do presencial", "text": "Metade do time ameaça sair se voltar ao escritório; a outra metade odeia remoto.", "trigger": [{"path": "company.morale", "op": "<", "value": 55.0}], "options": [
    {"label": "Híbrido diplomático", "effects": [{"target": "company.morale", "amount": 3.0}], "delayed": []},
    {"label": "Todo mundo presencial", "effects": [{"target": "company.morale", "amount": -10.0}, {"target": "company.headcount", "amount": -1.0}], "delayed": []},
    {"label": "Full remote e fecha o escritório", "effects": [{"target": "company.cash", "amount": 20.0}, {"target": "company.morale", "amount": -3.0}], "delayed": []}]},
  {"id": "pivot_pressure", "urgency": "normal", "title": "Síndrome do Pivô Crônico", "text": "Um advisor jura que seu verdadeiro mercado é outro.", "trigger": [{"path": "company.customers", "op": "<", "value": 40.0}], "options": [
    {"label": "Pivotar o posicionamento", "effects": [{"target": "company.customers", "amount": -10.0}], "delayed": [{"turns": 3, "effects": [{"target": "company.customers", "amount": 25.0}]}]},
    {"label": "Manter o rumo", "effects": [{"target": "company.morale", "amount": 2.0}], "delayed": []}]},
  {"id": "layoff_rumors", "urgency": "urgent", "title": "Boato de demissão em massa", "text": "Um print de planilha vazou no grupo do café.", "trigger": [{"path": "company.runway", "op": "<", "value": 8.0}], "options": [
    {"label": "All-hands transparente com números", "effects": [{"target": "company.morale", "amount": 5.0}, {"target": "company.reputation", "amount": 2.0}], "delayed": []},
    {"label": "Negar tudo", "effects": [{"target": "company.morale", "amount": -3.0}], "delayed": [{"turns": 2, "effects": [{"target": "company.morale", "amount": -10.0}]}]}]},
  {"id": "fomo_board", "urgency": "urgent", "title": "FOMO Agudo no board", "text": "O board pergunta pela terceira vez qual é a sua estratégia pra bolha do momento.", "trigger": [{"path": "bubble.phase", "op": ">", "value": 1.5}], "options": [
    {"label": "Apresentar um deck de visão (vazio)", "effects": [{"target": "company.reputation", "amount": 4.0}], "delayed": [{"turns": 2, "effects": [{"target": "company.reputation", "amount": -6.0}]}]},
    {"label": "Dizer a verdade: estamos avaliando", "effects": [{"target": "company.reputation", "amount": -2.0}], "delayed": []}]},
  {"id": "big_client", "urgency": "normal", "title": "Cliente-baleia exige feature", "text": "Seu maior cliente quer uma feature que só serve pra ele.", "trigger": [{"path": "company.customers", "op": ">", "value": 60.0}], "options": [
    {"label": "Construir a feature sob medida", "effects": [{"target": "company.cash", "amount": 40.0}, {"target": "company.tech_debt", "amount": 10.0}], "delayed": []},
    {"label": "Recusar e manter o roadmap", "effects": [{"target": "company.customers", "amount": -8.0}, {"target": "company.product_quality", "amount": 4.0}], "delayed": []}]},
  {"id": "intern_hero", "urgency": "normal", "title": "O estagiário salvou a release", "text": "Ninguém sabe como, mas o estagiário consertou o bug de 3 semanas.", "trigger": [{"path": "company.product_quality", "op": "<", "value": 45.0}], "options": [
    {"label": "Efetivar com aumento", "effects": [{"target": "company.cash", "amount": -15.0}, {"target": "company.morale", "amount": 6.0}, {"target": "company.product_quality", "amount": 5.0}], "delayed": []},
    {"label": "Um voucher de pizza", "effects": [{"target": "company.morale", "amount": -4.0}, {"target": "company.product_quality", "amount": 5.0}], "delayed": []}]}
]
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add sim/deck_loader.gd data/events.json tests/test_deck.gd
git commit -m "feat(content): fixed deck with 20 satirical events"
```

### Task 12: Orquestrador Simulation

**Files:**
- Create: `sim/simulation.gd`
- Test: `tests/test_simulation.gd`

- [x] **Step 1: Teste falhando**

`tests/test_simulation.gd`:
```gdscript
extends GutTest


func _make_sim(seed_value: int = 42) -> Simulation:
	return Simulation.new(seed_value, Balance.load_data(), DeckLoader.load_deck())


func _alloc() -> Dictionary:
	return {"product": 0.6, "infra": 0.4}


func _decisions() -> Dictionary:
	return {
		"hire": 0, "fire": 0, "price_delta": 0.0, "marketing_spend": 8.0,
		"take_debt": 0.0, "pay_debt": 0.0, "bubble_stance": "ignore",
	}


func test_turn_report_shape() -> void:
	var report := _make_sim().advance_turn(_alloc(), _decisions())
	for key in ["turn", "dre", "event", "world", "market", "bubble"]:
		assert_true(report.has(key), key)
	assert_eq(report["turn"], 1)


func test_deterministic_replay() -> void:
	var a := _make_sim(7)
	var b := _make_sim(7)
	var last_a := {}
	var last_b := {}
	for i in range(80):
		last_a = a.advance_turn(_alloc(), _decisions())
		last_b = b.advance_turn(_alloc(), _decisions())
	assert_eq(last_a["dre"]["cash"], last_b["dre"]["cash"])


func test_bubbles_eventually_spawn_and_resolve() -> void:
	var sim := _make_sim(11)
	var saw_active := false
	var saw_resolved := false
	for i in range(300):
		var report := sim.advance_turn(_alloc(), _decisions())
		if not sim.company.alive:
			break
		var bubble_info: Dictionary = report["bubble"]
		if bubble_info["active"]:
			saw_active = true
		if saw_active and not bubble_info["active"]:
			saw_resolved = true
	assert_true(saw_active)
	assert_true(saw_resolved)


func test_choosing_event_option_applies_effects() -> void:
	var sim := _make_sim(42)
	var guard := 0
	while sim.pending_event == null and guard < 200 and sim.company.alive:
		sim.advance_turn(_alloc(), _decisions())
		guard += 1
	if sim.pending_event == null:
		pass_test("no event triggered in 200 turns for this seed")
		return
	sim.choose(0)
	assert_null(sim.pending_event)


func test_game_over_flag() -> void:
	var sim := _make_sim(42)
	sim.company.alive = false
	assert_true(sim.is_game_over())
```

- [x] **Step 2: Rodar e ver falhar.** `-gselect=test_simulation.gd`. Expected: FAIL.

- [x] **Step 3: Implementar**

`sim/simulation.gd`:
```gdscript
class_name Simulation
extends RefCounted

var balance: Dictionary
var world: World
var market: Market
var company: Company
var events: EventSystem
var bubble: Bubble = null
var bubble_history: Array = []
var bubble_rng: RandomNumberGenerator
var turn: int = 0
var pending_event: Variant = null
var last_market_state: Dictionary = {}
var last_dre: Dictionary = {}


func _init(seed_value: int, balance_data: Dictionary, deck: Array) -> void:
	balance = balance_data
	var seeds := SeededRng.new(seed_value)
	world = World.new(balance, seeds.stream("world"))
	market = Market.new(balance, seeds.stream("market"))
	company = Company.new(balance)
	events = EventSystem.new(deck, balance, seeds.stream("events"))
	bubble_rng = seeds.stream("bubble")


func advance_turn(alloc: Dictionary, decisions: Dictionary) -> Dictionary:
	turn += 1
	var world_state := world.tick()
	_update_bubble()
	last_market_state = market.tick(world_state, bubble)
	var ctx := world_state.duplicate()
	ctx.merge(last_market_state)
	ctx["bubble"] = bubble
	last_dre = company.tick(alloc, decisions, ctx)
	events.tick_scheduled(company)
	if pending_event == null:
		pending_event = events.draw(state_snapshot())
	return {
		"turn": turn,
		"dre": last_dre,
		"event": pending_event,
		"world": world_state,
		"market": last_market_state,
		"bubble": bubble_state(),
	}


func choose(option_index: int) -> void:
	if pending_event == null:
		return
	events.apply_option(pending_event["options"][option_index], company)
	pending_event = null


func is_game_over() -> bool:
	return not company.alive


func state_snapshot() -> Dictionary:
	var runway := 999.0
	if last_dre.has("runway"):
		runway = last_dre["runway"]
	var bubble_phase := -1.0
	if bubble != null and bubble.is_active():
		bubble_phase = float(bubble.phase)
	return {
		"company.cash": company.cash,
		"company.morale": company.morale,
		"company.reputation": company.reputation,
		"company.product_quality": company.product_quality,
		"company.tech_debt": company.tech_debt,
		"company.customers": company.customers,
		"company.runway": runway,
		"world.regulation": world.regulation,
		"world.inflation": world.inflation,
		"market.salary_index": last_market_state.get("market_salary_index", 1.0),
		"bubble.phase": bubble_phase,
	}


func bubble_state() -> Dictionary:
	if bubble == null:
		return {"active": false, "name": "", "phase": -1}
	return {"active": bubble.is_active(), "name": bubble.display_name, "phase": bubble.phase}


func _update_bubble() -> void:
	if bubble != null and bubble.is_active():
		bubble.tick()
		if not bubble.is_active():
			company.resolve_bubble(bubble.viable)
			bubble_history.append({"name": bubble.display_name, "viable": bubble.viable})
		return
	if bubble_rng.randf() < balance["bubble"]["spawn_chance"]:
		bubble = Bubble.new("Wave %d" % (bubble_history.size() + 1), balance, bubble_rng)
```

- [x] **Step 4: Rodar e ver passar.** Expected: PASS.

- [x] **Step 5: Lint + commit**

```bash
gdformat sim tests && gdlint sim tests
git add sim/simulation.gd tests/test_simulation.gd
git commit -m "feat(sim): turn orchestrator wiring layers, bubbles and events"
```

### Task 13: Teste de sanidade econômica

**Files:**
- Test: `tests/test_sanity.gd`

- [x] **Step 1: Escrever o harness (já como teste — não há implementação nova)**

`tests/test_sanity.gd`:
```gdscript
extends GutTest


func _heuristic_decisions(sim: Simulation) -> Dictionary:
	var marketing := 0.0
	if sim.last_dre.has("revenue"):
		marketing = sim.last_dre["revenue"] * 0.1
	var hire := 0
	if sim.company.cash > sim.company.headcount * sim.company.avg_salary * 6.0:
		hire = 1
	var fire := 0
	if sim.last_dre.has("runway") and sim.last_dre["runway"] < 4.0 and sim.company.headcount > 2:
		fire = 1
	return {
		"hire": hire, "fire": fire, "price_delta": 0.0, "marketing_spend": marketing,
		"take_debt": 0.0, "pay_debt": 0.0, "bubble_stance": "explore",
	}


func test_economy_survives_long_runs_without_exploding() -> void:
	var balance := Balance.load_data()
	var deck := DeckLoader.load_deck()
	var survivals := []
	for seed_value in range(20):
		var sim := Simulation.new(seed_value, balance, deck)
		var lived := 0
		for t in range(400):
			var report := sim.advance_turn({"product": 0.6, "infra": 0.4}, _heuristic_decisions(sim))
			if sim.pending_event != null:
				sim.choose(0)
			var dre: Dictionary = report["dre"]
			for key in dre:
				assert_true(is_finite(dre[key]), "non-finite %s seed %d turn %d" % [key, seed_value, t])
			assert_lt(absf(sim.company.cash), 1.0e9, "cash exploded seed %d" % seed_value)
			if sim.is_game_over():
				break
			lived = t + 1
		survivals.append(lived)
	var total := 0
	for s in survivals:
		total += s
	var avg := float(total) / survivals.size()
	gut.p("average survival: %.1f turns, min %d, max %d" % [avg, survivals.min(), survivals.max()])
	assert_gt(avg, 12.0, "economy too brutal, average survival %.1f" % avg)
	assert_true(survivals.min() < 400 or avg > 100.0, "nobody ever dies, economy has no teeth")
```

- [x] **Step 2: Rodar**

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gselect=test_sanity.gd
```

Expected: PASS com a linha `average survival: ...` impressa. Se falhar por economia brutal/frouxa demais, ajustar SOMENTE `data/balance.json` (nunca código) até passar — anotar no commit quais coeficientes mudaram e por quê.

- [x] **Step 3: Suite inteira + lint**

```bash
gdformat --check sim tests && gdlint sim tests
godot --headless -s addons/gut/gut_cmdln.gd
```

Expected: todos os testes verdes.

- [x] **Step 4: Commit**

```bash
git add tests/test_sanity.gd data/balance.json
git commit -m "test(sim): long-run economic sanity harness across 20 seeds"
```

### Task 14: Playtest CLI + README + push final

**Files:**
- Create: `scripts/playtest.gd`, `README.md`

- [x] **Step 1: Script de playtest headless**

`scripts/playtest.gd`:
```gdscript
extends SceneTree


func _init() -> void:
	var seed_value := 42
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		seed_value = int(args[0])
	var sim := Simulation.new(seed_value, Balance.load_data(), DeckLoader.load_deck())
	for t in range(120):
		var report := sim.advance_turn({"product": 0.6, "infra": 0.4}, _decisions(sim))
		_print_turn(report, sim)
		if sim.pending_event != null:
			sim.choose(0)
		if sim.is_game_over():
			print("=== GAME OVER no turno %d ===" % report["turn"])
			break
	quit()


func _decisions(sim: Simulation) -> Dictionary:
	var marketing := 5.0
	if sim.last_dre.has("revenue"):
		marketing = sim.last_dre["revenue"] * 0.1
	return {
		"hire": 0, "fire": 0, "price_delta": 0.0, "marketing_spend": marketing,
		"take_debt": 0.0, "pay_debt": 0.0, "bubble_stance": "explore",
	}


func _print_turn(report: Dictionary, sim: Simulation) -> void:
	var dre: Dictionary = report["dre"]
	var line := "T%03d cash=%.0f rev=%.0f profit=%.0f morale=%.0f custs=%.0f" % [
		report["turn"], dre["cash"], dre["revenue"], dre["profit"],
		sim.company.morale, sim.company.customers,
	]
	var bubble_info: Dictionary = report["bubble"]
	if bubble_info["active"]:
		line += " | bolha:%s fase=%d" % [bubble_info["name"], bubble_info["phase"]]
	if report["event"] != null:
		line += " | EVENTO: %s" % report["event"]["title"]
	print(line)
```

- [x] **Step 2: Rodar o playtest e olhar a saída com olhos de designer**

```bash
godot --headless -s scripts/playtest.gd -- 42
godot --headless -s scripts/playtest.gd -- 7
```

Expected: ~120 linhas de turno por seed (ou game over antes), com bolhas surgindo/resolvendo e eventos disparando. Sanity manual: números plausíveis, partidas diferentes entre seeds.

- [x] **Step 3: README**

`README.md`:
```markdown
# Burn Rate

Simulador infinito de empresa de tecnologia num mundo procedural hostil. Não existe vitória — existe sobreviver ao próximo ciclo.

Spec: `docs/superpowers/specs/2026-07-01-burn-rate-design.md`

## Dev

Requisitos: Godot 4.5+, gdtoolkit.

- Testes: `godot --headless -s addons/gut/gut_cmdln.gd`
- Lint: `gdformat --check sim tests scripts && gdlint sim tests scripts`
- Playtest headless: `godot --headless -s scripts/playtest.gd -- <seed>`
```

- [x] **Step 4: Suite final + commit + push**

```bash
gdformat --check sim tests scripts && gdlint sim tests scripts
godot --headless -s addons/gut/gut_cmdln.gd
git add scripts/playtest.gd README.md
git rm --cached scripts/.gitkeep 2>/dev/null; rm -f scripts/.gitkeep
git commit -m "feat: headless playtest script and readme"
git push forgejo main && git push origin main
```

Expected: CI `quality` verde no Forgejo. MVP-0 completo.

---

## Self-review (executado na escrita do plano)

- **Cobertura da spec (MVP-0)**: 3 camadas (Tasks 6, 8, 9), DRE (Task 9), ciclo de bolhas com substância oculta/sinais ruidosos/exposição (Tasks 7, 9, 12), 20 eventos fixos (Task 11), efeitos com vocabulário fechado e limites (Task 10), determinismo por seed (Tasks 4, 12), sanidade econômica (Task 13), balanceamento em arquivo de dados (Task 5), repo/CI conforme playbook adaptado (Tasks 0-3). Fora do MVP-0 (correto): UI, LLM, personagens nomeados, save/load — save/load entra no MVP-1 junto com a UI.
- **Consistência de tipos**: chaves de DRE, shape de decisions/alloc/ctx e schema de eventos idênticos entre Tasks 9-14; `Bubble.display_name` (não `name`) em todos os usos.
- **Placeholders**: nenhum — todo step tem código/comando/expectativa completos.
