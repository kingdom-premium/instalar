# Início do Kingdom Premium no Windows. Público e sem segredo.
# Faz: GitHub CLI (se faltar, pelo winget), login no GitHub pelo navegador,
# baixa o instalador da versão publicada, confere a soma SHA-256 e roda.
# Cole no PowerShell:  irm https://kingdom-premium.github.io/instalar/win.txt | iex
# 'Continue' de propósito: no Windows PowerShell 5.1, com 'Stop', qualquer texto que o gh escreve no stderr
# (ex.: "You are not logged into any GitHub hosts") vira erro fatal. Cada passo confere $LASTEXITCODE e para com throw.
$ErrorActionPreference = 'Continue'
$Repo = 'kingdom-premium/premium-core'

function Atualiza-Caminho {
    $maquina = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $usuario = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = (@($maquina, $usuario) | Where-Object { $_ }) -join ';'
}

function Tem($nome) { return [bool](Get-Command $nome -ErrorAction SilentlyContinue) }

Write-Host ''
Write-Host '== Conferindo o GitHub CLI'
if (-not (Tem 'gh')) {
    if (-not (Tem 'winget')) {
        throw 'Falta o winget (App Installer, da Microsoft Store). Instale-o e rode a linha de novo.'
    }
    Write-Host 'Instalando o GitHub CLI (pode demorar)'
    winget install --id GitHub.cli -e --accept-package-agreements --accept-source-agreements
    Atualiza-Caminho
    if (-not (Tem 'gh')) {
        throw 'Não consegui instalar o GitHub CLI. Feche o PowerShell, abra de novo e rode a linha outra vez.'
    }
}

Write-Host ''
Write-Host '== Entrando no GitHub (vai abrir o navegador)'
gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
    gh auth login --web --git-protocol https --hostname github.com
    if ($LASTEXITCODE -ne 0) { throw 'Não consegui entrar no GitHub. Rode a linha de novo.' }
}
gh auth setup-git

Write-Host ''
Write-Host '== Procurando a versão mais nova do Kingdom Premium'
$tag = gh release view --repo $Repo --json tagName --jq .tagName 2>$null
if ($LASTEXITCODE -ne 0) {
    throw 'Sua conta do GitHub ainda não tem acesso ao Kingdom Premium. Veja o e-mail de convite (botão Join) e rode a linha de novo.'
}
if ($tag -notmatch '^v\d+\.\d+\.\d+$') { throw 'Versão inesperada no GitHub. Avise o suporte.' }

$pasta = Join-Path $env:TEMP ('kingdom-premium-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $pasta | Out-Null
try {
    Write-Host "Baixando o instalador $tag"
    gh release download $tag --repo $Repo --pattern instalar.ps1 --pattern SHA256SUMS --dir $pasta --clobber
    if ($LASTEXITCODE -ne 0) { throw 'Não consegui baixar o instalador. Nada foi instalado.' }

    $linha = Get-Content (Join-Path $pasta 'SHA256SUMS') | Where-Object { $_ -match '\s\*?instalar\.ps1$' } | Select-Object -First 1
    if (-not $linha) { throw 'A lista de somas não traz o instalador. Nada foi instalado; avise o suporte.' }
    $esperado = ($linha -split '\s+')[0]
    $real = (Get-FileHash -Algorithm SHA256 -Path (Join-Path $pasta 'instalar.ps1')).Hash
    if ($esperado -ne $real) { throw 'A soma do instalador não confere. Nada foi instalado; avise o suporte.' }
    Write-Host 'OK  instalador conferido (SHA-256)'

    Write-Host ''
    Write-Host '== Instalando o Kingdom Premium (pode pedir confirmações)'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pasta 'instalar.ps1') -Completo
    if ($LASTEXITCODE -ne 0) { throw 'A instalação parou. Veja a mensagem acima.' }
}
finally {
    Remove-Item -Recurse -Force $pasta -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host '== Caminho do comando premium'
$bin = Join-Path $env:LOCALAPPDATA 'Premium\bin'
$partes = @([Environment]::GetEnvironmentVariable('Path', 'User') -split ';' | Where-Object { $_ })
if (-not ($partes -contains $bin)) {
    $partes += $bin
    [Environment]::SetEnvironmentVariable('Path', ($partes -join ';'), 'User')
    Write-Host 'OK  pasta do premium adicionada ao seu PATH'
}

Write-Host ''
Write-Host 'Pronto.'
Write-Host 'Feche o PowerShell, abra de novo e digite: premium painel'
