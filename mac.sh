#!/bin/bash
# Início do Kingdom Premium no Mac. Público e sem segredo.
# Cole no Terminal:  curl -fsSL https://kingdom-premium.github.io/instalar/mac.sh | bash
# Faz: Homebrew e GitHub CLI (se faltarem), login no GitHub pelo navegador,
# baixa o instalador da versão publicada, confere a soma SHA-256 e roda.
# Perguntas vão para o Terminal (/dev/tty), porque este script chega por um pipe.
set -eu

REPO="kingdom-premium/premium-core"
BIN="$HOME/.local/bin"

say() { printf '\n== %s\n' "$1"; }
falha() { printf '\n✗ %s\n' "$1" >&2; exit 1; }
tem() { command -v "$1" >/dev/null 2>&1; }
carrega_brew() {
  if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)"; fi
  if [ -x /usr/local/bin/brew ]; then eval "$(/usr/local/bin/brew shellenv)"; fi
}

[ "$(uname -s)" = "Darwin" ] || falha "Este início é para Mac. No Windows use o win.ps1."
( : </dev/tty ) 2>/dev/null || falha "Abra o Terminal e cole a linha de novo (precisa de um Terminal aberto)."

carrega_brew

# ---- 1. ferramentas ----
if ! tem gh; then
  if ! tem brew; then
    say "Instalando o Homebrew (pode pedir a senha do Mac; pode demorar)"
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/tty \
      || falha "Não consegui instalar o Homebrew. Nada foi instalado do Kingdom Premium."
    carrega_brew
  fi
  say "Instalando o GitHub CLI"
  brew install gh </dev/tty || falha "Não consegui instalar o GitHub CLI."
fi

# ---- 2. login no GitHub (abre o navegador) ----
if ! gh auth status >/dev/null 2>&1; then
  say "Vai abrir o navegador: entre no GitHub e copie o código de 8 letras"
  gh auth login --web --git-protocol https --hostname github.com </dev/tty \
    || falha "Não consegui entrar no GitHub. Rode a linha de novo."
fi
gh auth setup-git

# ---- 3. versão publicada e acesso ----
say "Procurando a versão mais nova do Kingdom Premium"
TAG="$(gh release view --repo "$REPO" --json tagName --jq .tagName 2>/dev/null)" \
  || falha "Sua conta do GitHub ainda não tem acesso ao Kingdom Premium. Veja o e-mail de convite (botão Join) e rode a linha de novo."
printf '%s\n' "$TAG" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$' || falha "Versão inesperada no GitHub. Avise o suporte."

# ---- 4. baixar e conferir ----
PASTA="$(mktemp -d "${TMPDIR:-/tmp}/kingdom-premium.XXXXXX")"
trap 'rm -rf "$PASTA"' EXIT
say "Baixando o instalador $TAG"
gh release download "$TAG" --repo "$REPO" --pattern instalar.sh --pattern SHA256SUMS --dir "$PASTA" --clobber \
  || falha "Não consegui baixar o instalador. Nada foi instalado."

ESPERADO="$(awk '$2 == "instalar.sh" {print $1}' "$PASTA/SHA256SUMS")"
REAL="$(shasum -a 256 "$PASTA/instalar.sh" | awk '{print $1}')"
if [ -z "$ESPERADO" ] || [ "$ESPERADO" != "$REAL" ]; then
  falha "A soma do instalador não confere. Nada foi instalado; avise o suporte."
fi
echo "✓ Instalador conferido (SHA-256)"

# ---- 5. instalar ----
say "Instalando o Kingdom Premium (pode pedir a senha do Mac)"
bash "$PASTA/instalar.sh" --completo </dev/tty || falha "A instalação parou. Veja a mensagem acima."

# ---- 6. comando premium no PATH ----
LINHA='export PATH="$HOME/.local/bin:$PATH"'
case ":$PATH:" in
  *":$BIN:"*) ;;
  *)
    touch "$HOME/.zshrc"
    grep -qsF "$LINHA" "$HOME/.zshrc" || printf '\n%s\n' "$LINHA" >> "$HOME/.zshrc"
    ;;
esac

say "Pronto"
echo "Feche o Terminal, abra de novo e digite: premium painel"
