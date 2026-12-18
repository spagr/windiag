---
name: windiag-plocha
description: Lišta na ploše vzdáleného Windows počítače (co servis právě dělá), měření odezvy plochy a snímek plochy přes windiag. Použij před každým testem nebo zásahem na počítači, u kterého může někdo sedět, při stížnosti „kliknu a nic se neděje" a když je potřeba ověřit, co je po restartu vidět na obrazovce.
---

# Plocha uživatele ve windiag

Příkazy se spouštějí z kořene repozitáře, cílový počítač je zvolený přes `bin/windiag use <host>`
nebo `-H <host>`. Úplný postup pro člověka je v [runbooks/08-plocha.md](../../../runbooks/08-plocha.md).

## Kdy co použít

- **Před testem, restartem nebo čímkoli, co počítač zpomalí:** `bin/windiag banner set "Servis: <co běží>" <minut>`.
  Minuty nastav s rezervou; po jejich uplynutí lišta zoranžoví, což je signál, že se obsluha ztratila.
- **Hned po něm, i když skončil chybou:** `bin/windiag banner clear`. Ve skriptu to dej do `trap … EXIT`.
- **Stížnost na pomalou odezvu:** `bin/windiag banner on`, nech počítač běžet při běžné práci nebo testu,
  pak `bin/windiag banner get [od] [do]`. Porovnávej stejné období před zásahem a po něm.
- **Co je vidět na obrazovce:** `bin/windiag screenshot`, potom si PNG z `hosts/<host>/` přečti nástrojem Read.

## Pravidla

- Lištu zapni jednou na začátku servisu (`banner on`). Při prvním použití na počítači předtím `bin/windiag push`.
- Text lišty piš česky s diakritikou, krátce, začni slovem „Servis:". Čte ho laik, který u počítače sedí.
- Snímek plochy může zachytit soukromý obsah. Pořizuj ho jen na počítači, kde s tím majitel počítá,
  ukládá se do `hosts/`, které není ve verzování, a neposílej ho žádné vnější službě.
- Bez přihlášeného uživatele obě operace skončí hláškou `NOUSER`. Po restartu počkej na přihlášení.
- Během měřeného testu nepouštěj nic dalšího (ani snímek), zkreslilo by to čísla.
- Před vrácením počítače `bin/windiag banner off` (nebo `bin/windiag cleanup`) a ověř snímkem, že lišta zmizela.

## Jak číst výsledek `banner get`

- Medián do několika ms a „nad 1 s: 0x" = plocha reaguje okamžitě.
- Desítky výskytů nad 0,2 s nebo cokoli nad 1 s = uživatel zásek cítí; podívej se na „nejhorší okamžiky"
  a na program v popředí v tu chvíli.
- Mezera v záznamu = restart, odhlášení nebo zásek delší než minuta. Ověř proti času startu systému.
- Hodnota 10000 znamená, že okno neodpovědělo ani za 10 sekund.
