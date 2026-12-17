# Maly HTTP server pro WebGL test: GET / vrati webgl-test.html, POST /result
# ulozi vysledek (posledni do webgl.json, vsechny do webgl.jsonl), GET /stop konci.
param([int]$Port = 8765, [string]$Root = 'C:\Diag')
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/"); $l.Start()
"posloucham na http://localhost:$Port/"
while ($l.IsListening) {
    $ctx = $l.GetContext(); $rq = $ctx.Request; $rs = $ctx.Response
    try {
        if ($rq.HttpMethod -eq 'POST') {
            $body = (New-Object System.IO.StreamReader($rq.InputStream, [Text.Encoding]::UTF8)).ReadToEnd()
            [IO.File]::WriteAllText("$Root\out\webgl.json", $body, (New-Object Text.UTF8Encoding $false))
            [IO.File]::AppendAllText("$Root\out\webgl.jsonl", $body + "`n", (New-Object Text.UTF8Encoding $false))
            $bytes = [Text.Encoding]::UTF8.GetBytes('ok')
        } elseif ($rq.Url.AbsolutePath -eq '/stop') {
            $bytes = [Text.Encoding]::UTF8.GetBytes('bye'); $rs.OutputStream.Write($bytes, 0, $bytes.Length); $rs.Close(); $l.Stop(); break
        } else {
            $bytes = [IO.File]::ReadAllBytes("$Root\scripts\webgl-test.html"); $rs.ContentType = 'text/html; charset=utf-8'
        }
        $rs.OutputStream.Write($bytes, 0, $bytes.Length)
    } catch { "chyba: $($_.Exception.Message)" }
    $rs.Close()
}
