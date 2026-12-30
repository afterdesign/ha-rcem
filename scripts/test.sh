#!/usr/bin/env bash
# Uruchamia testy na wybranej wersji Home Assistant, z bibliotekami z czasu jej wydania.
#   ./scripts/test.sh            najnowszy HA
#   ./scripts/test.sh 2026.1.3   konkretna wersja
#   ./scripts/test.sh --list     sprawdzane wersje (JSON): minimum z hacs.json
#                                i ostatnia poprawka każdego kolejnego miesiąca,
#                                dla której jest pakiet testowy
# Wymaga uv i jq.
set -euo pipefail
cd "$(dirname "$0")/.."

pypi() { curl -fsSL "https://pypi.org/pypi/$1/json"; }

# Wersje HA, dla których jest pakiet testowy. Od 2026.11 HA wydaje własny, z tym samym numerem.
# Poprzedni ma swoją numerację, a wersję HA podaje w zależnościach.
testable() {
  pypi pytest-homeassistant | jq -r '.releases | to_entries[] | select(.value | length > 0) | .key'
  local old=pytest-homeassistant-custom-component since
  since=$(pypi "homeassistant/$1" | jq -er '.urls[0].upload_time')
  pypi "$old" | jq -r --arg since "$since" --arg old "$old" '.releases | to_entries[]
      | select(.value[0].upload_time // "" | . >= $since)
      | "url = \"https://pypi.org/pypi/\($old)/\(.key)/json\""' |
    curl -fsSL --parallel --parallel-max 10 --config - |
    jq -r '.info.requires_dist[] | select(startswith("homeassistant==")) | ltrimstr("homeassistant==")'
}

versions() {
  local min
  min=$(jq -er .homeassistant hacs.json)
  testable "$min" | jq -Rnce --arg min "$min" '
    def v: split(".") | map(tonumber);
    [inputs | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$")) | select(v[:2] > ($min | v[:2]))]
    | [$min] + (group_by(v[:2]) | map(max_by(v)))'
}

case "${1:-}" in
  --list) versions; exit ;;
  "") ha=$(versions | jq -r 'last') ;;
  *) ha=$1 ;;
esac

if pypi pytest-homeassistant | jq -e --arg ha "$ha" '.releases[$ha] // [] | length > 0' >/dev/null; then
  package="pytest-homeassistant==$ha"
else
  package="pytest-homeassistant-custom-component>=0.13"
fi

core="https://raw.githubusercontent.com/home-assistant/core/$ha"
python=$(curl -fsSL "$core/.python-version" | tr -d '[:space:]')
# HA nie przypina wszystkich bibliotek pośrednich, a nowsze potrafią popsuć testy, zanim
# dojdą do integracji. Tydzień zapasu, bo pakiet testowy wychodzi po wydaniu HA.
until=$(pypi "homeassistant/$ha" |
  jq -er '.urls[0].upload_time_iso_8601 | sub("\\.[0-9]+"; "") | fromdate + 7 * 86400 | todate')
echo "Home Assistant $ha, Python $python, $package, biblioteki do $until"

venv=".venv-$ha"
uv venv --quiet --clear --python "$python" "$venv"
uv pip install --quiet --python "$venv/bin/python" --exclude-newer "$until" \
  --constraint "$core/homeassistant/package_constraints.txt" "homeassistant==$ha" "$package"
"$venv/bin/python" -m pytest tests
