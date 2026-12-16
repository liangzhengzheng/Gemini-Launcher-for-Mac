#!/bin/zsh
cd "${0:A:h}" || exit 1
/bin/zsh build.sh
result=$?
if (( result != 0 )); then
    read -r "?Build failed. Press Return to close."
fi
exit $result
