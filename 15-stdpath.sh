#!/bin/bash

# +--------------------------------------------------------------------+
# | This Source Code Form is subject to the terms of the Mozilla       |
# | Public License, v. 2.0. If a copy of the MPL was not distributed   |
# | with this file, You can obtain one at http://mozilla.org/MPL/2.0/. |
# +--------------------------------------------------------------------+
#        email: Andrey Makarov <mka-at-mailru@mail.ru>
# Project home: https://github.com/loafer-mka/version-stamper.git
#
#               Copyright (c) Andrey Makarov 2023

. "$(dirname "$0")/lib.sh"

pushd "$(dirname "$0")/repos" >/dev/null 2>&1

source ../../stdpath


if [[ -f "/usr/bin/msys-2.0.dll" || -f "/usr/bin/msys-1.0.dll" ]]; then
	ostype="msys"
elif [[ -f "/usr/bin/cygwin1.dll" ]]; then
	ostype="cygwin"
elif [[ -n "${INTERIX_ROOT}" && -f "${INTERIX_ROOT}/bin/psxrun.exe" ]] || [[ -f "/dev/fs/C/Windows/System32/psxdll.dll" ]] || [[ -d /dev/fs ]]; then
	ostype="sua"
elif [[ ${OS} == "Windows_NT" ]]; then
	ostype="windows"
else
	ostype="unix"
fi


unxwd="${PWD}"
if [[ -n ${COMSPEC} ]]; then
	# assume presence of COMSPEC means windows system with drive letters
	sua="/dev/fs/"
	cyg="/cygdrive/"
	winwd="$(MSYS_NO_PATHCONV=1 "${COMSPEC//\\//}" /c cd)"
	CR=$'\r'
	winwd="${winwd%${CR}}"
	drv="${winwd:0:1}"
	mixwd="${winwd//\\//}"
	suawd="/dev/fs/${drv,,}${mixwd:2}"
	cygwd="/cygdrive/${drv,,}${mixwd:2}"
	gitwd="/${drv,,}${mixwd:2}"
	if type -t cygpath >/dev/null 2>&1; then
		winroot="$(cygpath -w -- /)"
		winroot="${winroot%[\\/]}"
	else
		winroot=""
	fi
	unxroot="${winroot//\\//}"
else
	# no drive letters, no special pathes like as /dev/fs/c, /cygdrive/c etc
	sua=""
	cyg=""
	drv=""
	winroot=""
	unxroot=""
	mixwd="${unxwd}"
	winwd="${unxwd//\//\\}"
	suawd="${unxwd}"
	cygwd="${unxwd}"
	gitwd="${unxwd}"
fi

function __test__
{
	for p in "${!A[@]}"; do
		case "${p:0:4}" in
		git:)	# --git, --msys
			__STDPATH_FUNCTION__ --msys -v B["${p}"] "${@}" "${p:4}"
			;;
		win:)	# --windows
			__STDPATH_FUNCTION__ --windows -v B["${p}"] "${@}" "${p:4}"
			;;
		mix:)	# --mixed
			__STDPATH_FUNCTION__ --mixed -v B["${p}"] "${@}" "${p:4}"
			;;
		unx:)	# --unix
			__STDPATH_FUNCTION__ --unix -v B["${p}"] "${@}" "${p:4}"
			;;
		sua:)	# --sfu, --sua
			__STDPATH_FUNCTION__ --sua -v B["${p}"] "${@}" "${p:4}"
			;;
		cyg:)	# --cygwin
			__STDPATH_FUNCTION__ --cygwin -v B["${p}"] "${@}" "${p:4}"
			;;
		esac
	done
}

# -------------------------------------------------------------

unset A B
declare -gA A B

# '' empty path (current workdir)
A["win:"]="${winwd}"                    # C:\this\dir
A["mix:"]="${mixwd}"                    # C:/this/dir
A["unx:"]="${unxwd}"                    # /c/this/dir
A["git:"]="${gitwd}"                    # /c/this/dir
A["sua:"]="${suawd}"                    # /dev/fs/c/this/dir
A["cyg:"]="${cygwd}"                    # /cygdrive/c/this/dir

# '\' := 'windows root' i.e. root of default (current) drive
A["win:\\"]="${drv:+${drv}:}\\"         # C:\ root folder
A["mix:\\"]="${drv:+${drv}:}/"          # C:/
case ${ostype} in
cygwin)	A["unx:\\"]="${cyg:-/}${drv,,}"; ;;     # /cygdrive/c
sua)	A["unx:\\"]="${sua:-/}${drv,,}"; ;;     # /dev/fs/c
*)	A["unx:\\"]="/${drv,,}"; ;;     	# /c
esac
A["git:\\"]="/${drv,,}"                 # /c
A["sua:\\"]="${sua:-/}${drv,,}"         # /dev/fs/c
A["cyg:\\"]="${cyg:-/}${drv,,}"         # /cygdrive/c

# '/' posix root i.e. root of posix subsystem on windows ${root}
A["win:/"]="${winroot:-\\}"             # C:\Program Files\Git
A["mix:/"]="${unxroot:-/}"              # C:/Program Files/Git
A["unx:/"]="/"                          # /
A["git:/"]="/"                          # /
A["sua:/"]="/"                          # /
A["cyg:/"]="/"                          # /

# '\temp' := 'windows root' i.e. root of default (current) drive
A["win:\\temp"]="${drv:+${drv}:}\\temp" # C:\temp
A["mix:\\temp"]="${drv:+${drv}:}/temp"  # C:/temp
case ${ostype} in
cygwin)	A["unx:\\temp"]="${cyg:-/}${drv,,}/temp"; ;;     # /cygdrive/c/temp
sua)	A["unx:\\temp"]="${sua:-/}${drv,,}/temp"; ;;     # /dev/fs/c/temp
*)	A["unx:\\temp"]="${drv:+/${drv,,}}/temp"; ;;     # /c/temp
esac
A["git:\\temp"]="${drv:+/${drv,,}}/temp" # /c/temp
A["sua:\\temp"]="${sua}${drv,,}/temp"   # /dev/fs/c/temp
A["cyg:\\temp"]="${cyg}${drv,,}/temp"   # /cygdrive/c/temp

# '/temp' posix root i.e. root of posix subsystem on windows ${root}
A["win:/temp"]="${winroot}\\temp"       # C:\Program Files\Git\temp
A["mix:/temp"]="${unxroot}/temp"        # C:/Program Files/Git/temp
A["unx:/temp"]="/temp"                  # /temp
A["git:/temp"]="/temp"                  # /temp
A["sua:/temp"]="/temp"                  # /temp
A["cyg:/temp"]="/temp"                  # /temp

__test__

#echo "default is ${PWD}"
#PRINT_A_B_CMP

ok="true"
for f in "${!A[@]}"; do
	[[ "${A[${f}]}" != "${B[${f}]}" ]] && ok=""
done
[[ -n ${ok} ]] || DIE 1 "[FAIL]  $0  WRONG ABSOLUTE PATHES"

# -------------------------------------------------------------


unset A B
declare -gA A B

# 'temp' folder under current workdir
A["win:temp"]="${winwd}\\temp"          # C:\this\dir\temp
A["mix:temp"]="${mixwd}/temp"           # C:/this/dir/temp
A["unx:temp"]="${unxwd}/temp"           # /c/this/dir/temp
A["git:temp"]="${gitwd}/temp"           # /c/this/dir/temp
A["sua:temp"]="${suawd}/temp"           # /dev/fs/c/this/dir/temp
A["cyg:temp"]="${cygwd}/temp"           # /cygdrive/c/this/dir/temp

# './temp' folder under current workdir
A["win:./temp"]="${winwd}\\temp"        # C:\this\dir\temp
A["mix:./temp"]="${mixwd}/temp"         # C:/this/dir/temp
A["unx:./temp"]="${unxwd}/temp"         # /c/this/dir/temp
A["git:./temp"]="${gitwd}/temp"         # /c/this/dir/temp
A["sua:./temp"]="${suawd}/temp"         # /dev/fs/c/this/dir/temp
A["cyg:./temp"]="${cygwd}/temp"         # /cygdrive/c/this/dir/temp

# '.\temp' folder under current workdir
A["win:.\\temp"]="${winwd}\\temp"       # C:\this\dir\temp
A["mix:.\\temp"]="${mixwd}/temp"        # C:/this/dir/temp
A["unx:.\\temp"]="${unxwd}/temp"        # /c/this/dir/temp
A["git:.\\temp"]="${gitwd}/temp"        # /c/this/dir/temp
A["sua:.\\temp"]="${suawd}/temp"        # /dev/fs/c/this/dir/temp
A["cyg:.\\temp"]="${cygwd}/temp"        # /cygdrive/c/this/dir/temp

# '../temp' folder under current workdir
A["win:../temp"]="${winwd%\\*}\\temp"   # C:\this\temp
A["mix:../temp"]="${mixwd%/*}/temp"     # C:/this/temp
A["unx:../temp"]="${unxwd%/*}/temp"     # /c/this/temp
A["git:../temp"]="${gitwd%/*}/temp"     # /c/this/temp
A["sua:../temp"]="${suawd%/*}/temp"     # /dev/fs/c/this/temp
A["cyg:../temp"]="${cygwd%/*}/temp"     # /cygdrive/c/this/temp

# '..\temp' folder under current workdir
A["win:..\\temp"]="${winwd%\\*}\\temp"  # C:\this\temp
A["mix:..\\temp"]="${mixwd%/*}/temp"    # C:/this/temp
A["unx:..\\temp"]="${unxwd%/*}/temp"    # /c/this/temp
A["git:..\\temp"]="${gitwd%/*}/temp"    # /c/this/temp
A["sua:..\\temp"]="${suawd%/*}/temp"    # /dev/fs/c/this/temp
A["cyg:..\\temp"]="${cygwd%/*}/temp"    # /cygdrive/c/this/

# '../../temp' folder under current workdir
A["win:../../temp"]="${winwd%\\*\\*}\\temp"     # C:\temp
A["mix:../../temp"]="${mixwd%/*/*}/temp"        # C:/temp
A["unx:../../temp"]="${unxwd%/*/*}/temp"        # /c/temp
A["git:../../temp"]="${gitwd%/*/*}/temp"        # /c/temp
A["sua:../../temp"]="${suawd%/*/*}/temp"        # /dev/fs/c/temp
A["cyg:../../temp"]="${cygwd%/*/*}/temp"        # /cygdrive/c/temp

# '..\temp' folder under current workdir
A["win:..\\..\\temp"]="${winwd%\\*\\*}\\temp"   # C:\temp
A["mix:..\\..\\temp"]="${mixwd%/*/*}/temp"      # C:/temp
A["unx:..\\..\\temp"]="${unxwd%/*/*}/temp"      # /c/temp
A["git:..\\..\\temp"]="${gitwd%/*/*}/temp"      # /c/temp
A["sua:..\\..\\temp"]="${suawd%/*/*}/temp"      # /dev/fs/c/temp
A["cyg:..\\..\\temp"]="${cygwd%/*/*}/temp"      # /cygdrive/c/temp

__test__

#echo "default is ${PWD}"
#PRINT_A_B_CMP

ok="true"
for f in "${!A[@]}"; do
	[[ "${A[${f}]}" != "${B[${f}]}" ]] && ok=""
done
[[ -n ${ok} ]] || DIE 1 "[FAIL]  $0  WRONG UPWARD PATHES"


# -------------------------------------------------------------

unset A B
declare -gA A B

case "${ostype}" in
sua)     spec="/dev/fs"; ;;
cygwin)  spec="/cygdrive"; ;;
*)       spec=""; ;;
esac

# 'temp' folder under current workdir
A["win:temp"]="C:\\foo\\bar\\temp"              # C:\foo\bar\temp
A["mix:temp"]="C:/foo/bar/temp"                 # C:/foo/bar/temp
A["unx:temp"]="${spec}/c/foo/bar/temp"          # /c/foo/bar/temp
A["git:temp"]="/c/foo/bar/temp"                 # /c/foo/bar/temp
A["sua:temp"]="/dev/fs/c/foo/bar/temp"          # /dev/fs/c/foo/bar/temp
A["cyg:temp"]="/cygdrive/c/foo/bar/temp"        # /cygdrive/c/foo/bar/temp

# '..\..\temp' folder under current workdir
A["win:..\\..\\temp"]="C:\\temp"                # C:\temp
A["mix:..\\..\\temp"]="C:/temp"                 # C:/temp
A["unx:..\\..\\temp"]="${spec}/c/temp"          # /c/temp
A["git:..\\..\\temp"]="/c/temp"                 # /c/temp
A["sua:..\\..\\temp"]="/dev/fs/c/temp"          # /dev/fs/c/temp
A["cyg:..\\..\\temp"]="/cygdrive/c/temp"        # /cygdrive/c/temp

# '../../temp' folder under current workdir
A["win:../../temp"]="C:\\temp"                  # C:\temp
A["mix:../../temp"]="C:/temp"                   # C:/temp
A["unx:../../temp"]="${spec}/c/temp"            # /c/temp
A["git:../../temp"]="/c/temp"                   # /c/temp
A["sua:../../temp"]="/dev/fs/c/temp"            # /dev/fs/c/temp
A["cyg:../../temp"]="/cygdrive/c/temp"          # /cygdrive/c/temp

# '..\..\..\temp' folder under current workdir
A["win:..\\..\\..\\temp"]="C:\\temp"            # C:\temp (cannot change drive)
A["win:..\\..\\..\\..\\temp"]="C:\\temp"        # C:\temp (cannot change drive)
A["mix:..\\..\\..\\temp"]="C:/temp"             # C:/temp
A["mix:..\\..\\..\\..\\temp"]="C:/temp"         # C:/temp
A["unx:..\\..\\..\\temp"]="${spec}/temp"        # /temp
A["unx:..\\..\\..\\..\\temp"]="/temp"           # /temp
A["git:..\\..\\..\\temp"]="/temp"               # /temp
A["git:..\\..\\..\\..\\temp"]="/temp"           # /temp
A["sua:..\\..\\..\\temp"]="/dev/fs/temp"        # /dev/fs/temp
A["sua:..\\..\\..\\..\\temp"]="/dev/temp"       # /dev/temp
A["sua:..\\..\\..\\..\\..\\temp"]="/temp"       # /temp
A["sua:..\\..\\..\\..\\..\\..\\temp"]="/temp"   # /temp
A["cyg:..\\..\\..\\temp"]="/cygdrive/temp"      # /cygdrive/temp
A["cyg:..\\..\\..\\..\\temp"]="/temp"           # /temp
A["cyg:..\\..\\..\\..\\..\\temp"]="/temp"       # /temp

# '../../../d:/temp' folder under current workdir
A["win:..\\..\\..\\d:\\temp"]="D:\\temp"        # D:\temp
A["win:..\\..\\..\\..\\d:\\temp"]="D:\\temp"    # D:\temp
A["mix:..\\..\\..\\d:\\temp"]="D:/temp"         # D:/temp
A["mix:..\\..\\..\\..\\d:\\temp"]="D:/temp"     # D:/temp
A["unx:..\\..\\..\\d:\\temp"]="${spec}/d/temp"          # /d/temp
A["unx:..\\..\\..\\..\\d:\\temp"]="${spec}/d/temp"      # /d/temp
A["git:..\\..\\..\\d:\\temp"]="/d/temp"         # /d/temp
A["git:..\\..\\..\\..\\d:\\temp"]="/d/temp"     # /d/temp
A["sua:..\\..\\..\\d:\\temp"]="/dev/fs/d/temp"  # /dev/fs/d/temp
A["sua:..\\..\\..\\..\\d:\\temp"]="/dev/fs/d/temp"      # /dev/fs/d/temp
A["sua:..\\..\\..\\..\\..\\d:\\temp"]="/dev/fs/d/temp"  # /dev/fs/d/temp
A["cyg:..\\..\\..\\d:\\temp"]="/cygdrive/d/temp"        # /cygdrive/d/temp
A["cyg:..\\..\\..\\..\\d:\\temp"]="/cygdrive/d/temp"    # /cygdrive/d/temp

# '../../../d:/temp' folder under current workdir
A["win:..\\..\\..\\cygdrive\\d\\temp"]="D:\\temp"       # D:\temp
A["win:..\\..\\..\\..\\cygdrive\d\\temp"]="D:\\temp"    # D:\temp
A["mix:..\\..\\..\\cygdrive\d\\temp"]="D:/temp"         # D:/temp
A["mix:..\\..\\..\\..\\cygdrive\d\\temp"]="D:/temp"     # D:/temp
A["unx:..\\..\\..\\cygdrive\d\\temp"]="${spec}/d/temp"          # /d/temp
A["unx:..\\..\\..\\..\\cygdrive\d\\temp"]="${spec}/d/temp"      # /d/temp
A["git:..\\..\\..\\cygdrive\d\\temp"]="/d/temp"         # /d/temp
A["git:..\\..\\..\\..\\cygdrive\d\\temp"]="/d/temp"     # /d/temp
A["sua:..\\..\\..\\cygdrive\d\\temp"]="/dev/fs/d/temp"  # /dev/fs/d/temp
A["sua:..\\..\\..\\..\\cygdrive\d\\temp"]="/dev/fs/d/temp"      # /dev/fs/d/temp
A["sua:..\\..\\..\\..\\..\\cygdrive\d\\temp"]="/dev/fs/d/temp"  # /dev/fs/d/temp
A["cyg:..\\..\\..\\cygdrive\d\\temp"]="/cygdrive/d/temp"        # /cygdrive/d/temp
A["cyg:..\\..\\..\\..\\cygdrive\d\\temp"]="/cygdrive/d/temp"    # /cygdrive/d/temp

# '../../../d:/temp' folder under current workdir
A["win:..\\..\\..\\cygdrive\\d\\temp"]="D:\\temp"       # D:\temp
A["win:..\\..\\..\\..\\dev\fs\d\\temp"]="D:\\temp"      # D:\temp
A["mix:..\\..\\..\\dev\fs\d\\temp"]="D:/temp"           # D:/temp
A["mix:..\\..\\..\\..\\dev\fs\d\\temp"]="D:/temp"       # D:/temp
A["unx:..\\..\\..\\dev\fs\d\\temp"]="${spec}/d/temp"            # /d/temp
A["unx:..\\..\\..\\..\\dev\fs\d\\temp"]="${spec}/d/temp"        # /d/temp
A["git:..\\..\\..\\dev\fs\d\\temp"]="/d/temp"           # /d/temp
A["git:..\\..\\..\\..\\dev\fs\d\\temp"]="/d/temp"       # /d/temp
A["sua:..\\..\\..\\dev\fs\d\\temp"]="/dev/fs/d/temp"    # /dev/fs/d/temp
A["sua:..\\..\\..\\..\\dev\fs\d\\temp"]="/dev/fs/d/temp"        # /dev/fs/d/temp
A["sua:..\\..\\..\\..\\..\\dev\fs\d\\temp"]="/dev/fs/d/temp"    # /dev/fs/d/temp
A["cyg:..\\..\\..\\dev\fs\d\\temp"]="/cygdrive/d/temp"          # /cygdrive/d/temp
A["cyg:..\\..\\..\\..\\dev\fs\d\\temp"]="/cygdrive/d/temp"      # /cygdrive/d/temp

# '../../../temp' folder under current workdir
A["win:../../../temp"]="C:\\temp"                       # C:\temp (cannot change drive)
A["win:../../../../temp"]="C:\\temp"                    # C:\temp (cannot change drive)
A["mix:../../../temp"]="C:/temp"                        # C:/temp
A["mix:../../../../temp"]="C:/temp"                     # C:/temp
A["unx:../../../temp"]="${spec}/temp"                   # /temp
A["unx:../../../../temp"]="/temp"                       # /temp
A["git:../../../temp"]="/temp"                          # /temp
A["git:../../../../temp"]="/temp"                       # /temp
A["sua:../../../temp"]="/dev/fs/temp"                   # /dev/fs/temp
A["sua:../../../../temp"]="/dev/temp"                   # /dev/temp
A["sua:../../../../../temp"]="/temp"                    # /temp
A["sua:../../../../../../temp"]="/temp"                 # /temp
A["cyg:../../../temp"]="/cygdrive/temp"                 # /cygdrive/temp
A["cyg:../../../../temp"]="/temp"                       # /temp
A["cyg:../../../../../temp"]="/temp"                    # /temp

# '../../../d:/temp' folder under current workdir
A["win:../../../d:/temp"]="D:\\temp"                    # D:\temp
A["win:../../../../d:/temp"]="D:\\temp"                 # D:\temp
A["mix:../../../d:/temp"]="D:/temp"                     # D:/temp
A["mix:../../../../d:/temp"]="D:/temp"                  # D:/temp
A["unx:../../../d:/temp"]="${spec}/d/temp"              # /d/temp
A["unx:../../../../d:/temp"]="${spec}/d/temp"           # /d/temp
A["git:../../../d:/temp"]="/d/temp"                     # /d/temp
A["git:../../../../d:/temp"]="/d/temp"                  # /d/temp
A["sua:../../../d:/temp"]="/dev/fs/d/temp"              # /dev/fs/d/temp
A["sua:../../../../d:/temp"]="/dev/fs/d/temp"           # /dev/fs/d/temp
A["sua:../../../../../d:/temp"]="/dev/fs/d/temp"        # /dev/fs/d/temp
A["cyg:../../../d:/temp"]="/cygdrive/d/temp"            # /cygdrive/d/temp
A["cyg:../../../../d:/temp"]="/cygdrive/d/temp"         # /cygdrive/d/temp

# '../../../cygdrive/d/temp' folder under current workdir
A["win:../../../cygdrive/d/temp"]="D:\\temp"            # D:\temp
A["win:../../../../cygdrive/d/temp"]="D:\\temp"         # D:\temp
A["mix:../../../cygdrive/d/temp"]="D:/temp"             # D:/temp
A["mix:../../../../cygdrive/d/temp"]="D:/temp"          # D:/temp
A["unx:../../../cygdrive/d/temp"]="${spec}/d/temp"      # /d/temp
A["unx:../../../../cygdrive/d/temp"]="${spec}/d/temp"   # /d/temp
A["git:../../../cygdrive/d/temp"]="/d/temp"             # /d/temp
A["git:../../../../cygdrive/d/temp"]="/d/temp"          # /d/temp
A["sua:../../../cygdrive/d/temp"]="/dev/fs/d/temp"      # /dev/fs/d/temp
A["sua:../../../../cygdrive/d/temp"]="/dev/fs/d/temp"   # /dev/fs/d/temp
A["sua:../../../../../cygdrive/d/temp"]="/dev/fs/d/temp" # /dev/fs/d/temp
A["cyg:../../../cygdrive/d/temp"]="/cygdrive/d/temp"    # /cygdrive/d/temp
A["cyg:../../../../cygdrive/d/temp"]="/cygdrive/d/temp" # /cygdrive/d/temp

# '../../../dev/fs/d/temp' folder under current workdir
A["win:../../../dev/fs/d/temp"]="D:\\temp"              # D:\temp
A["win:../../../../dev/fs/d/temp"]="D:\\temp"           # D:\temp
A["mix:../../../dev/fs/d/temp"]="D:/temp"               # D:/temp
A["mix:../../../../dev/fs/d/temp"]="D:/temp"            # D:/temp
A["unx:../../../dev/fs/d/temp"]="${spec}/d/temp"        # /d/temp
A["unx:../../../../dev/fs/d/temp"]="${spec}/d/temp"     # /d/temp
A["git:../../../dev/fs/d/temp"]="/d/temp"               # /d/temp
A["git:../../../../dev/fs/d/temp"]="/d/temp"            # /d/temp
A["sua:../../../dev/fs/d/temp"]="/dev/fs/d/temp"        # /dev/fs/d/temp
A["sua:../../../../dev/fs/d/temp"]="/dev/fs/d/temp"     # /dev/fs/d/temp
A["sua:../../../../../dev/fs/d/temp"]="/dev/fs/d/temp"  # /dev/fs/d/temp
A["cyg:../../../dev/fs/d/temp"]="/cygdrive/d/temp"      # /cygdrive/d/temp
A["cyg:../../../../dev/fs/d/temp"]="/cygdrive/d/temp"   # /cygdrive/d/temp


__test__ -cd c:/foo/bar

#echo "default is c:/foo/bar"
#PRINT_A_B_CMP

ok="true"
for f in "${!A[@]}"; do
	[[ "${A[${f}]}" != "${B[${f}]}" ]] && ok=""
done
[[ -n ${ok} ]] || DIE 1 "[FAIL]  $0  WRONG UPWARD PATHES WITH DRIVE CHANGE"

# -------------------------------------------------------------

unset A B
declare -gA A B

A["win:c:\\foo\\bar"]="."
A["mix:c:/foo/bar"]="."
A["sua:/dev/fs/c/foo/bar"]="."
A["cyg:/cygdrive/c/foo/bar"]="."
A["git:/c/foo/bar"]="."
A["unx:/c/foo/bar"]="."

A["unx:c:\\foo\\bar"]="."
A["git:c:/foo/bar"]="."
A["cyg:/dev/fs/c/foo/bar"]="."
A["sua:/cygdrive/c/foo/bar"]="."
A["mix:/c/foo/bar"]="."
A["win:/c/foo/bar"]="."

A["win:c:\\foo"]=".."
A["mix:c:/foo"]=".."
A["sua:/dev/fs/c/foo"]=".."
A["cyg:/cygdrive/c/foo"]=".."
A["git:/c/foo"]=".."
A["unx:/c/foo"]=".."

A["win:c:\\foo\\bar\\temp"]="temp"
A["mix:c:/foo/bar/temp"]="temp"
A["sua:/dev/fs/c/foo/bar/temp"]="temp"
A["cyg:/cygdrive/c/foo/bar/temp"]="temp"
A["git:/c/foo/bar/temp"]="temp"
A["unx:/c/foo/bar/temp"]="temp"

A["win:c:\\foo\\temp"]="..\\temp"
A["mix:c:/foo/temp"]="../temp"
A["sua:/dev/fs/c/foo/temp"]="../temp"
A["cyg:/cygdrive/c/foo/temp"]="../temp"
A["git:/c/foo/temp"]="../temp"
A["unx:/c/foo/temp"]="../temp"

for p in "${!A[@]}"; do
	case "${p:0:4}" in
	git:)	# --git, --msys
		__STDPATH_FUNCTION__ --msys -v B["${p}"] --base "c:/foo/bar" "${p:4}"
		;;
	win:)	# --windows
		__STDPATH_FUNCTION__ --windows -v B["${p}"] --base "c:/foo/bar" "${p:4}"
		;;
	mix:)	# --mixed
		__STDPATH_FUNCTION__ --mixed -v B["${p}"] --base "c:/foo/bar" "${p:4}"
		;;
	unx:)	# --unix
		__STDPATH_FUNCTION__ --unix -v B["${p}"] --base "c:/foo/bar" "${p:4}"
		;;
	sua:)	# --sfu, --sua
		__STDPATH_FUNCTION__ --sua -v B["${p}"] --base "c:/foo/bar" "${p:4}"
		;;
	cyg:)	# --cygwin
		__STDPATH_FUNCTION__ --cygwin -v B["${p}"] --base "c:/foo/bar" "${p:4}"
		;;
	esac
done

#echo "base is c:/foo/bar"
#PRINT_A_B_CMP

ok="true"
for f in "${!A[@]}"; do
	[[ "${A[${f}]}" != "${B[${f}]}" ]] && ok=""
done
[[ -n ${ok} ]] || DIE 1 "[FAIL]  $0  WRONG RELATIVE PATHES"



# -------------------------------------------------------------

echo "[ OK ]  $0"

unset A B

popd >/dev/null 2>&1

LEAVE
