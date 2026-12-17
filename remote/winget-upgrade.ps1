# Faze 6/3: winget upgrade --all. Spoustet jako interaktivni ulohu pod
# prihlasenym uzivatelem (pod SYSTEM winget neni).
param([string]$Root = 'C:\Diag')
$o = "$Root\out\winget.txt"
"PRED:" | Out-File $o -Encoding utf8
winget upgrade --include-unknown --accept-source-agreements --disable-interactivity | Where-Object { $_ -notmatch '^\s*[-\\|/]\s*$' } | Add-Content $o -Encoding UTF8
"UPGRADE $(Get-Date -Format HH:mm:ss):" | Add-Content $o -Encoding UTF8
winget upgrade --all --accept-source-agreements --accept-package-agreements --disable-interactivity --silent | Where-Object { $_ -match 'Found|Successfully|fail|error|No ' } | Add-Content $o -Encoding UTF8
"KONEC $(Get-Date -Format HH:mm:ss) exit=$LASTEXITCODE" | Add-Content $o -Encoding UTF8
