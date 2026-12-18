# 8. Plocha uživatele: lišta a snímek

SSH běží mimo plochu přihlášeného uživatele: nevidí ji a nic na ní nezobrazí. Tyhle dvě operace
proto spouštějí krátkou úlohu přímo v jeho relaci. Na ploše musí být někdo přihlášený.

Před prvním použitím nahrát skripty:

```bash
bin/windiag push
```

## Lišta „co se právě děje"

Úzký pruh nahoře uprostřed obrazovky. Je vždy navrchu, nejde na něj kliknout a nepřebírá
klávesnici ani myš. Zelená znamená „servis nic nedělá, počítač je volný", červená „běží test,
nesahat", oranžová „test už měl skončit, stav neznám" (obsluha zapomněla lištu vrátit nebo spadlo spojení).

Zapnout. Lišta se pak spouští při každém přihlášení, takže přežije restart:

```bash
bin/windiag banner on
```

Před testem napsat, co poběží a jak dlouho nejdéle (minuty). Po uplynutí lišta zoranžoví:

```bash
bin/windiag banner set "Servis: test disku, notebook teď bude pomalý" 30
```

Po testu vrátit na zelenou:

```bash
bin/windiag banner clear
```

## Měření odezvy plochy

Zapnutá lišta zároveň každou sekundu měří, za jak dlouho odpoví plocha, hlavní panel a okno
v popředí. Je to číslo k pocitu „kliknu a nic se neděje": zdravý počítač odpovídá do několika
milisekund, zaseknutý za stovky milisekund až sekundy. Zapisuje se jen čas, tři hodnoty a jméno
programu v popředí, žádné názvy oken ani obsah.

Stáhnout záznam a vyhodnotit, volitelně jen za období testu:

```bash
bin/windiag banner get '2026-01-31 22:00' '2026-02-01 06:00'
```

Mezera v záznamu delší než minuta je restart, odhlášení nebo zásek. Hodnota `-1` znamená, že
okno v tu chvíli neexistovalo (typicky zamčená obrazovka).

## Snímek plochy

Uloží obrázek toho, co uživatel právě vidí, do `hosts/<host>/screenshot-<čas>.png`. Hodí se
k ověření, že po restartu nezůstalo na ploše cizí okno nebo chybová hláška. Na snímku může být
cokoli soukromého, co má uživatel otevřené – pořizovat jen s jeho vědomím a nikam ho neposílat.

```bash
bin/windiag screenshot
```

## Vypnutí

Lištu vypnout a úlohu odstranit. Udělá to i úklid (`bin/windiag cleanup`), protože úloha se
jmenuje `Diag-Banner`. Záznam odezvy zůstává v `C:\Diag\banner`.

```bash
bin/windiag banner off
```
