# Kingdom Premium — início da instalação

Mac (Terminal):

    curl -fsSL https://kingdom-premium.github.io/instalar/mac.sh | bash

Windows (PowerShell):

    irm https://kingdom-premium.github.io/instalar/win.txt | iex

Estes scripts não têm segredo. Eles:
1. instalam o GitHub CLI;
2. pedem o login no GitHub pelo navegador;
3. baixam a versão publicada do Kingdom Premium (acesso só para clientes convidados);
4. conferem a soma SHA-256;
5. rodam o instalador.
