# Kingdom Premium — início da instalação

Mac (Terminal):

    curl -fsSL https://raw.githubusercontent.com/kingdom-premium/instalar/main/mac.sh | bash

Windows (PowerShell):

    irm https://raw.githubusercontent.com/kingdom-premium/instalar/main/win.ps1 | iex

Estes scripts não têm segredo. Eles:
1. instalam o GitHub CLI;
2. pedem o login no GitHub pelo navegador;
3. baixam a versão publicada do Kingdom Premium (acesso só para clientes convidados);
4. conferem a soma SHA-256;
5. rodam o instalador.
