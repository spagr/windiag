# Simulace bezneho prohlizeni: otevre Edge s kartami. Spoustet pres
# diag-job.ps1 -Interactive (potrebuje plochu).
param([ValidateSet('A', 'B')][string]$Set = 'A', [int]$Port = 8765)
$a = @('https://www.youtube.com/embed/aqz-KE-bpKQ?autoplay=1&mute=1&loop=1', 'https://www.novinky.cz/', 'https://mapy.com/', 'https://email.seznam.cz/', 'https://www.alza.cz/', 'https://www.idnes.cz/')
$b = @('https://cs.wikipedia.org/wiki/Hlavn%C3%AD_strana', 'https://www.seznam.cz/', 'https://www.heureka.cz/', 'https://ct24.ceskatelevize.cz/')
$urls = if ($Set -eq 'A') { $a } else { $b }
# Bez obsluhy (zhasnuty displej, zakryte okno) Chromium vykreslovani pozastavi
# a test by nic nezatizil. Tyto prepinace pozastavovani vypnou.
$flags = @('--no-first-run', '--start-maximized', '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling', '--disable-features=CalculateNativeWinOcclusion')
# kazda sada ma vlastni okno; v okne se vykresluje jen aktivni karta (jako pri beznem pouzivani)
Start-Process 'msedge.exe' -ArgumentList (@('--new-window') + $flags + $urls)
if ($Set -eq 'A') {
    # WebGL test ma vlastni okno, jinak by skoncil jako karta na pozadi a nekreslil
    Start-Sleep 20
    Start-Process 'msedge.exe' -ArgumentList (@('--new-window') + $flags + "http://localhost:$Port/")
}
"otevreno $($urls.Count) karet (sada $Set) $(Get-Date -Format HH:mm:ss)"
