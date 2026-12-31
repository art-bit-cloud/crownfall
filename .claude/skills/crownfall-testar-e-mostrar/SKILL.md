---
name: crownfall-testar-e-mostrar
description: "Use para rodar, testar, filmar, fotografar, medir FPS ou gerar o .exe do Crownfall em Godot 4.8, e sempre antes de dizer que algo está pronto ou de juntar uma branch ao main."
---

# Testar e mostrar o Crownfall

O dono aprova por imagem ou vídeo do jogo rodando. "Compila" não é pronto.

## Sem estragar o progresso de quem joga

Aponte `APPDATA` para uma pasta temporária em todo teste e filme. Cada conversa usa a sua: duas ao mesmo tempo na mesma pasta causam falhas falsas. Um Godot ou Blender pesado por vez.

```powershell
$env:APPDATA = "$env:TEMP\crownfall_teste"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
godot_console --headless --path . --import
godot_console --headless --fixed-fps 60 --path . -s res://tests/run.gd -- skills
```

- A palavra final escolhe os arquivos de teste. Sem ela roda tudo, em 10 minutos ou mais: use segundo plano.
- Sem `--fixed-fps 60`, os testes do pátio rodam em tempo real e parecem travados.
- Passou: `0 failed`, código 0 e nenhum `SCRIPT ERROR`.
- Mexeu em cena, recurso ou nome de arquivo: `python .claude/skills/godot-nodes-scenes/scripts/check_godot_project.py . --max-issues 20`.

## Filmar e fotografar

- **Janela pequena; tela cheia só se for necessário** (regra no `CLAUDE.md`). `godot --path . --windowed --resolution 960x540 -s res://tools/play.gd -- <ferramenta> <argumentos>` roda uma ferramenta de `tools/` que é um nó. O começo de cada arquivo diz como usar.
- Habilidade: `tools/skill_film.gd -- "Nome" class=N`. Classes: 0 Guerreiro; a ordem está em `Session.CLASSES`.
- `tools/film.sh` grava sem roubar o foco da janela, e `tools/to_mp4.py` converte. Vídeo para celular: menos de 30 MB. Confira o som junto da imagem.
- Veja você mesmo as imagens antes de mostrar. Compare antes e depois com a mesma câmera.
- Captura precisa de janela e placa de vídeo: com `--headless` nada é desenhado.

## Medir

Só no `.exe`: `Crownfall.exe --windowed --position 6000,200 --resolution 1920x1080 --disable-vsync -- --bench`. Com outro Godot aberto o tempo por quadro dobra. Anote a placa de vídeo.

## Juntar ao `main`

1. O dono viu e aprovou.
2. Tag `antes-de-<assunto>` no `main`.
3. Traga o `main` para a branch, resolva e rode **todos** os testes.
4. Não leve do `project.godot` da branch a pasta de save, a cena inicial nem teclas antigas.
5. Junte, gere o `.exe` com `tools/build.ps1`, atualize `docs/GDD.md` e `PASSAGEM.md`, e envie.

O `.exe` exportado ignora `-s`, `--path` e `--scene`: use as opções depois de ` -- ` (`--lab`, `--chefes`, `--group`, `--bench`).
