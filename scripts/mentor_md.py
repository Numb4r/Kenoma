#!/usr/bin/env python3
"""Gera docs/textos-mentor.md a partir de app/assets/data/mentor.json e forum.json.

O JSON é a fonte: o app lê dele. O .md existe para revisão. Depois de mudar um texto no JSON, rode
`python3 scripts/mentor_md.py` e o teste `test/story/story_texts_test.dart` confere que os dois batem.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
mentor = json.loads((ROOT / "app/assets/data/mentor.json").read_text())
forum = json.loads((ROOT / "app/assets/data/forum.json").read_text())

out = []
out.append("# Textos do mentor e do fórum\n")
out.append("Para revisão. **A fonte é o JSON** (`app/assets/data/mentor.json` e `forum.json`): o app lê de lá. Este arquivo é gerado por "
           "`python3 scripts/mentor_md.py`; mude o texto no JSON, rode o script e o teste confere que os dois batem. "
           "Se preferir, edite aqui e me diga o que mudou que eu passo para o JSON.\n")
out.append("## Tom do mentor\n")
out.append("Um dos Que Escutam, o único que ficou em silêncio, falando pelo celular como se fosse um ocultista humano. Parece "
           "benevolente e pronto para ajudar, e nunca deixa de parecer suspeito. Responde perguntas com outras perguntas, faz "
           "pedidos que não fazem sentido na hora e sabe coisas que não deveria saber. Recusa dar um nome (nomes fazem barulho). "
           "Frases curtas, sem pressa, sem exclamação. No celular aparece como **Número desconhecido**.\n")
out.append(f"## Chat: {mentor['contact']['name']}\n")
out.append("O tutorial sai uma mensagem de cada vez, depois de alguns segundos de jogo com o mapa aberto (o tempo é contado desde a "
           "mensagem anterior). Uma mensagem pode esperar um acontecimento do jogo.\n")
out.append("| # | Id | Espera | Só depois de | Texto |\n| --- | --- | --- | --- | --- |")
for i, m in enumerate(mentor["tutorial"], 1):
    req = m.get("requires")
    cond = f"{req['event']} ≥ {req['min']}" if req else "-"
    out.append(f"| {i} | `{m['id']}` | {m['after_s']:g} s | {cond} | {m['text']} |")
out.append("")
out.append("## Falas do Familiar\n")
out.append("O Familiar ainda não fala (GDD): ele se comunica por gestos, ícones e silêncios, então as falas são **gestos entre asteriscos**. Cada uma sai sozinha, uma vez, "
           "quando o acontecimento acontece, e aparece no chat com o nome FAMILIAR.\n")
out.append("| # | Id | Quando | Texto |\n| --- | --- | --- | --- |")
for i, m in enumerate(mentor.get("familiar", []), 1):
    req = m["requires"]
    out.append(f"| {i} | `{m['id']}` | {req['event']} ≥ {req['min']} | {m['text']} |")
out.append("")
out.append("## Escola no nível 3\n")
out.append("No nível 3, na primeira sessão em que os testes ainda não foram oferecidos (também em saves que já passaram do nível), o mentor manda o convite "
           "aos três testes, com um botão que abre os testes no Chat. Sai uma vez só. Depois de escolher, o mentor comenta e o Familiar reage "
           "(`school_choose_*`). O comentário do Familiar sobre o teste em que o jogador foi melhor (`school_best_*`) aparece na tela de escolha.\n")
out.append("| Id | Quando | Botão | Texto |\n| --- | --- | --- | --- |")
for m in mentor.get("school", []):
    req = m.get("requires")
    cond = f"{req['event']} ≥ {req['min']}" if req else "nível ≥ 3 e testes ainda não oferecidos"
    out.append(f"| `{m['id']}` | {cond} | {('`' + m['action'] + '`') if m.get('action') else '-'} | {m['text']} |")

out.append("## Mensagens do mentor por acontecimento (ritual)\n")
out.append("Saem sozinhas, uma vez cada, quando o acontecimento acontece, sem esperar a fila do tutorial (lista `event_messages` do JSON). `ritual_teach` sai ao chegar no nível do ritual (8); as dicas, na primeira vez que o jogador vê um Eco de ritual "
           "da família.\n")
out.append("| Id | Quando | Texto |\n| --- | --- | --- |")
for m in mentor.get("event_messages", []):
    req = m["requires"]
    who = "Familiar" if m.get("from") == "familiar" else "mentor"
    out.append(f"| `{m['id']}` ({who}) | {req['event']} ≥ {req['min']} | {m['text']} |")
out.append("")
out.append("## Falas de desbloqueio do celular\n")
out.append("Quando um app novo do celular se forma (o nível do Conjurador liberou), o Familiar comenta num balão dentro do celular. "
           "Os apps de nível 1 já vêm abertos e não têm fala.\n")
out.append("| App | Texto |\n| --- | --- |")
for k, v in mentor.get("phone_unlock", {}).items():
    out.append(f"| `{k}` | {v} |")
out.append("")
out.append("## Fusão (nível 6)\n")
out.append("O mentor ensina a fusão quando o Conjurador chega ao nível 6 (evento `level_6`): cinco Ecos da mesma família mais Essência do tipo "
           "viram o Espírito da família. O Familiar comenta a primeira fusão. Estas são as falas, também listadas nas tabelas acima.\n")
out.append("| Id | Quando | Texto |\n| --- | --- | --- |")
for m in [*mentor["tutorial"], *mentor.get("familiar", [])]:
    if m["id"].startswith("fusion_"):
        req = m.get("requires")
        out.append(f"| `{m['id']}` | {req['event'] + ' ≥ ' + str(req['min']) if req else 'depois da anterior'} | {m['text']} |")
out.append("")
out.append("## Rádio do Véu\n")
out.append("Falas curtas, em rodízio, no painel do Modo Viagem em moto, carro e ônibus, para quem vai de passageiro. Quem dirige não ouve o rádio. "
           "As falas do Familiar continuam sendo gestos.\n")
out.append("| Id | Quem | Texto |\n| --- | --- | --- |")
for m in mentor.get("radio", []):
    who = "Familiar" if m.get("from") == "familiar" else "mentor"
    out.append(f"| `{m['id']}` | {who} | {m['text']} |")
out.append("")
out.append("## Mensagens com números (Patrulha e passos)\n")
out.append("Saem pelo código, quantas vezes for preciso (lista `direct` do JSON). O resumo da Patrulha sai quando ela termina (ou quando o app "
           "abre e vê que ela acabou), com `{min}` (minutos), `{sparks}` (Fagulhas), `{materials}` (materiais) e `{marks}` (Ecos marcados). "
           "Os marcos de passos saem uma vez por dia local, ao passar de 5 mil e de 10 mil passos.\n")
out.append("| Id | Quem | Texto |\n| --- | --- | --- |")
for m in mentor.get("direct", []):
    who = "Familiar" if m.get("from") == "familiar" else "mentor"
    out.append(f"| `{m['id']}` | {who} | {m['text']} |")
out.append("")
out.append(f"## Fórum {forum['forum']}: pedidos diários\n")
out.append("Três pedidos por dia, sorteados por `hash(seed, época, data, slot)`. O texto tem `{n}` (a meta), `{tipo}` (Fogo, Planta, "
           "Água ou qualquer tipo) e `{item}` (giz, ervas, água pura). Usuários: " + ", ".join(f"`{u}`" for u in forum["users"]) + ".\n")
for t in forum["templates"]:
    out.append(f"### `{t['id']}` · {t['category']} · {t['user']}")
    out.append(f"Conta o evento `{t['kind']}`, meta de {t['target'][0]} a {t['target'][1]} (cresce com o nível). "
               f"Recompensa: {t['reward']['xp']} XP e " + ", ".join(f"{q}× `{i}`" for i, q in t["reward"]["items"].items()) + ".\n")
    for tx in t["texts"]:
        out.append(f"- {tx}")
    out.append("")
# 1.0 (M7): os quatro atos, a escolha final, o desafio da semana, a conversa do fórum e o Atlas.
items = json.loads((ROOT / "app/assets/data/items.json").read_text())["items"]
atlas = json.loads((ROOT / "app/assets/data/fase3.json").read_text())["atlas"]


def when(req):
    return "-" if not req else f"nível {req['event'][6:]}" if req["event"].startswith("level_") else f"{req['event']} ≥ {req['min']}"


out.append("## Os quatro atos (1.0)\n")
out.append("Saem no Chat uma de cada vez, com 45 s entre elas, depois do tutorial. `{aklo}` vira os glifos do alfabeto da família na tela.\n")
out.append("| Id | Quem | Quando | Texto |\n| --- | --- | --- | --- |")
for m in mentor["acts"]:
    out.append(f"| `{m['id']}` | {'Familiar' if m.get('from') == 'familiar' else 'mentor'} | {when(m.get('requires'))} | {m['text']} |")
out.append("\n### A escolha do nível 40 e a Máscara\n")
for k, c in mentor["choice"].items():
    out.append(f"- `{k}`: botão \"{c['label']}\", título \"{c['title']}\"")
out.append(f"- {mentor['mask']['name']}: {mentor['mask']['about']}\n")
out.append("## Desafio da semana (1.0)\n")
out.append("| Id | Conta | Meta | Níveis | Texto | Ao entregar |\n| --- | --- | --- | --- | --- | --- |")
for w in mentor["weekly"]:
    out.append(f"| `{w['id']}` | `{w['kind']}` | {w['target']} | {w['min_level']} a {w['max_level']} | {w['text']} | {w['done']} |")
out.append(f"\n## Fórum {forum['forum']}: a conversa (1.0)\n")
out.append("| Id | Usuário | Quando | Texto |\n| --- | --- | --- | --- |")
for t in forum["story_posts"]:
    out.append(f"| `{t['id']}` | {t['user']} | {when(t.get('requires'))} | {t['text']} |")
out.append("")
(ROOT / "docs/textos-mentor.md").write_text("\n".join(out))
print("docs/textos-mentor.md")


def section(path, title, lines):
    """Troca (ou acrescenta no fim) a seção gerada [title] de um arquivo escrito à mão."""
    f = ROOT / path
    head = f.read_text().split(f"\n## {title}\n")[0].rstrip()
    f.write_text(head + f"\n\n## {title}\n\n" + "\n".join(lines) + "\n")
    print(path)


section("docs/textos-bestiario.md", "Atlas: lugares e Soberanos (1.0, gerado por scripts/mentor_md.py)", [
    "Da lista `atlas` do `fase3.json`. O verbete se abre no nível indicado; antes dele aparece só o nome apagado.\n",
    "| Id | Nome | Nível | O que é | Dica |\n| --- | --- | --- | --- | --- |",
    *[f"| `{a['id']}` | {a['name']} | {a['level']} | {a['about']} | {a['hint']} |" for a in atlas],
])
section("docs/textos-crafting.md", "Descrição de cada item (1.0, gerado por scripts/mentor_md.py)", [
    "Do campo `desc` do `items.json`, na ordem do arquivo.\n", "| Id | Nome | Descrição |\n| --- | --- | --- |", *[f"| `{i['id']}` | {i['name']} | {i['desc']} |" for i in items],
])
