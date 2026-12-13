#!/usr/bin/env bash
# Test rapide de SalleBook : vérifie que le service rend ce qu'on attend de lui.
# Usage : ./smoke-test.sh      (Windows : dans Git Bash, ou utilisez smoke-test.ps1)
# Ce script ne vérifie PAS toutes les exigences : lisez le cahier des charges.

URL="http://localhost:8080"
ok=0; ko=0
pass() { echo "  [OK]   $1"; ok=$((ok+1)); }
fail() { echo "  [ÉCHEC] $1"; ko=$((ko+1)); }

echo "== Test de SalleBook sur $URL =="

code=$(curl -s -o /dev/null -w "%{http_code}" "$URL/")
[ "$code" = "200" ] && pass "E1  Le site répond (HTTP 200)" || fail "E1  Le site ne répond pas correctement (HTTP $code)"

health=$(curl -s "$URL/api/health")
echo "$health" | grep -q '"db": *"ok"' && pass "E2  L'API et la base répondent" || fail "E2  /api/health : ${health:-pas de réponse}"

salles=$(curl -s "$URL/api/salles")
n=$(echo "$salles" | grep -o '"code"' | wc -l)
[ "$n" = "5" ] && pass "E3  Les 5 salles sont présentes" || fail "E3  /api/salles : ${salles:-pas de réponse}"

post=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$URL/api/reservations" \
  -H "Content-Type: application/json" -d '{"salle":"B204","creneau":"test","email":"smoke@ecole.fr"}')
[ "$post" = "201" ] && pass "E4  Une réservation peut être créée" || fail "E4  Création de réservation impossible (HTTP $post)"

if (exec 3<>/dev/tcp/127.0.0.1/5432) 2>/dev/null; then
  fail "E9  La base de données est joignable depuis l'hôte (port 5432 ouvert)"
else
  pass "E9  La base de données n'est pas exposée sur l'hôte"
fi

echo "== $ok OK, $ko ÉCHEC =="
echo "Rappel : E5 à E8 et E10 à E14 se vérifient à la main (voir docs/CAHIER_DES_CHARGES.md)."
[ "$ko" = "0" ]
