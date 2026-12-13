# Test rapide de SalleBook (version PowerShell pour Windows).
# Usage : .\smoke-test.ps1
# Si Windows bloque le script : powershell -ExecutionPolicy Bypass -File .\smoke-test.ps1
# Ce script ne vérifie PAS toutes les exigences : lisez le cahier des charges.

$URL = "http://localhost:8080"
$ok = 0; $ko = 0
function Pass($m) { Write-Host "  [OK]    $m" -ForegroundColor Green; $script:ok++ }
function Fail($m) { Write-Host "  [ÉCHEC] $m" -ForegroundColor Red; $script:ko++ }
function Appel($methode, $chemin, $corps) {
    try {
        $p = @{ Uri = "$URL$chemin"; Method = $methode; UseBasicParsing = $true; TimeoutSec = 5 }
        if ($corps) { $p.Body = $corps; $p.ContentType = "application/json" }
        $r = Invoke-WebRequest @p
        return @{ Code = [int]$r.StatusCode; Corps = $r.Content }
    } catch {
        $code = 0; $corps = $_.Exception.Message
        if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
        if ($_.ErrorDetails.Message) { $corps = $_.ErrorDetails.Message }
        return @{ Code = $code; Corps = $corps }
    }
}

Write-Host "== Test de SalleBook sur $URL =="

$r = Appel GET "/"
if ($r.Code -eq 200) { Pass "E1  Le site répond (HTTP 200)" } else { Fail "E1  Le site ne répond pas correctement (HTTP $($r.Code))" }

$r = Appel GET "/api/health"
if ($r.Corps -match '"db":\s*"ok"') { Pass "E2  L'API et la base répondent" } else { Fail "E2  /api/health : $($r.Corps)" }

$r = Appel GET "/api/salles"
$n = ([regex]::Matches($r.Corps, '"code"')).Count
if ($n -eq 5) { Pass "E3  Les 5 salles sont présentes" } else { Fail "E3  /api/salles : $($r.Corps)" }

$r = Appel POST "/api/reservations" '{"salle":"B204","creneau":"test","email":"smoke@ecole.fr"}'
if ($r.Code -eq 201) { Pass "E4  Une réservation peut être créée" } else { Fail "E4  Création de réservation impossible (HTTP $($r.Code))" }

$tcp = New-Object System.Net.Sockets.TcpClient
try { $tcp.Connect("127.0.0.1", 5432); $ouvert = $true } catch { $ouvert = $false } finally { $tcp.Close() }
if ($ouvert) { Fail "E9  La base de données est joignable depuis l'hôte (port 5432 ouvert)" } else { Pass "E9  La base de données n'est pas exposée sur l'hôte" }

Write-Host "== $ok OK, $ko ÉCHEC =="
Write-Host "Rappel : E5 à E8 et E10 à E14 se vérifient à la main (voir docs/CAHIER_DES_CHARGES.md)."
