#!/usr/bin/env bash
# Uruchamia testy na wybranej wersji Home Assistant, z bibliotekami z czasu jej wydania.
#   ./scripts/test.sh min      najstarsza obsługiwana, z hacs.json
#   ./scripts/test.sh latest   najnowsza, dla której jest pakiet testowy
# Wymaga uv i jq.
set -euo pipefail
cd "$(dirname "$0")/.."

package=pytest-homeassistant-custom-component
case "${1:-latest}" in
  min) ha=$(jq -er .homeassistant hacs.json) ;;
  latest)
    # Każde wydanie pakietu testowego wymaga dokładnie jednej wersji HA.
    ha=$(curl -fsSL "https://pypi.org/pypi/$package/json" |
      jq -er '.info.requires_dist[] | select(startswith("homeassistant==")) | ltrimstr("homeassistant==")')
    ;;
  *) echo "użycie: $0 min|latest" >&2; exit 2 ;;
esac

core="https://raw.githubusercontent.com/home-assistant/core/$ha"
python=$(curl -fsSL "$core/.python-version" | tr -d '[:space:]')
# HA nie przypina wszystkich bibliotek pośrednich, a nowsze potrafią popsuć testy, zanim
# dojdą do integracji. Tydzień zapasu, bo pakiet testowy wychodzi po wydaniu HA.
until=$(curl -fsSL "https://pypi.org/pypi/homeassistant/$ha/json" |
  jq -er '.urls[0].upload_time_iso_8601 | sub("\\.[0-9]+"; "") | fromdate + 7 * 86400 | todate')
echo "Home Assistant $ha, Python $python, biblioteki do $until"

venv=".venv-$ha"
uv venv --quiet --clear --python "$python" "$venv"
uv pip install --quiet --python "$venv/bin/python" --exclude-newer "$until" \
  --constraint "$core/homeassistant/package_constraints.txt" "homeassistant==$ha" "$package"
"$venv/bin/python" -m pytest tests
