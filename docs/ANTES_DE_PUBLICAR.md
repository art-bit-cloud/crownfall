# Antes de deixar o projeto público ou vender

Lista feita em 29/12/2026 a partir de `assets/LICENCAS.csv`. Não é parecer jurídico.

## A confirmar

| O quê | Onde | O que falta |
|---|---|---|
| Modelos e movimentos do Tripo AI | `art/tripo/`, `art/bosses/`, boa parte de `assets/models/`, `assets/gear/`, `assets/props/` | Confirmar nos termos do Tripo que o plano pago usado permite repassar os arquivos crus, não só o jogo pronto. Uma página de ajuda do Tripo indica que planos pagos permitem uso comercial e distribuição, mas os termos completos não foram lidos |
| Imagens feitas no ChatGPT | `art/vfx/`, `assets/textures/vfx/`, céu e lua, `assets/ui/` | Conferir os termos da OpenAI |
| Efeitos do pacote Crownfall_VFX_Mocap | `assets/fx/` | Confirmar a origem das folhas |
| Coro da música | `assets/audio/music/` | Conferir a linha do MuseScore_General em `LICENCAS.csv` e manter o crédito |
| Skills `rpg-*` | `.claude/skills/rpg-*` | Feitas para este projeto; não trazem arquivo de licença |

## Pode ir, com o crédito mantido

- Sons CC0 (Kenney, OpenGameArt, VSCO 2 CE, VCSL) e Poly Haven (CC0).
- Fonte Gelasio, SIL OFL 1.1: manter `assets/fonts/gelasio_ofl.txt`.
- Demais skills, Apache 2.0: manter `LICENSE` e `NOTICE` em `.claude/skills/`.

## Decisões do dono

- **Licença do código:** ainda não escolhida. Público sem licença deixa ver, mas não dá permissão clara para usar.
- **Email nos commits:** o histórico inteiro mostra o email de quem fez os commits. Público, qualquer pessoa vê.
- **Tamanho:** são cerca de 6 GB em Git LFS com todas as branches e 3 GB por download do `main`. O plano gratuito do GitHub inclui 10 GiB de armazenamento e 10 GiB de download por mês, contados na conta do dono. Com umas três cópias baixadas no mês, os downloads param até o mês seguinte, a menos que se pague. Fonte: https://docs.github.com/en/billing/concepts/product-billing/git-lfs
- Tornar público não tem volta garantida: quem baixou continua com a cópia.
