#!/bin/sh
# agy hook of the Agents panel (bridge.py install-hooks puts it in ~/.gemini/config/hooks.json).
# Only the agy session the panel started reports (launch.sh sets ANSERIN_AGY_RUN); any other agy goes on at once.
# Always answers {}: the hook never allows, denies or changes anything.
if [ -n "${ANSERIN_AGY_RUN:-}" ] && [ -d "$ANSERIN_AGY_RUN" ]; then
    exec python3 -I -S "$(dirname "$0")/bridge.py" hook
fi
cat > /dev/null
echo '{}'
