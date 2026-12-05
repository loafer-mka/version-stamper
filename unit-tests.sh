#!/bin/bash

# +--------------------------------------------------------------------+
# | This Source Code Form is subject to the terms of the Mozilla       |
# | Public License, v. 2.0. If a copy of the MPL was not distributed   |
# | with this file, You can obtain one at http://mozilla.org/MPL/2.0/. |
# +--------------------------------------------------------------------+
#        email: Andrey Makarov <mka-at-mailru@mail.ru>
# Project home: https://github.com/loafer-mka/version-stamper.git
#
#               Copyright (c) Andrey Makarov 2023-2026

dir="${0}"
[[ -n $(type -p cygpath 2>/dev/null) ]] && dir="$(cygpath -u -- "${dir}")"
dir="$(dirname "$0")"

ls -1 "${dir}/"[0-9][0-9]-*.sh | sort | while read T ; do
	if [[ ${T:0:2} == "./" || ${T:0:1} == "/" ]]; then
		$T
	else
		./$T
	fi
done
