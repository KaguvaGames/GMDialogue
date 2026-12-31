#!/bin/bash
# Builds reference.exe on Windows against Yarn Spinner's own NuGet packages, unpacked:
#   bash build.sh <folder with yarnspinner/ yarnspinner.compiler/ antlr4.runtime.standard/ google.protobuf/ csvhelper/ ...> <work folder>
set -e
D="$(cd "$(dirname "$0")" && pwd)"; N="$(cd "$1" && pwd)"; mkdir -p "$2"
find "$N" -path '*lib/netstandard2.*' -name '*.dll' | grep -v 'netstandard2.0/YarnSpinner' | while read f; do cp "$f" "$2/"; done
NS=$(ls -d "/c/Program Files/dotnet/shared/Microsoft.NETCore.App"/*/ | sort -V | tail -1)
R=(); for f in netstandard System.Runtime System.Private.CoreLib System.Collections System.Linq System.Console System.Text.RegularExpressions System.Runtime.Extensions System.Threading.Tasks System.Memory; do [ -f "$NS$f.dll" ] && R+=("-r:$(cygpath -w "$NS$f.dll")"); done
D="$(cygpath -w "$D/reference.cs")"; cd "$2"
MSYS_NO_PATHCONV=1 /c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -nostdlib -noconfig "${R[@]}" -r:YarnSpinner.dll -r:YarnSpinner.Compiler.dll -r:Google.Protobuf.dll -out:reference.exe "$D"
printf '{"runtimeOptions":{"tfm":"net10.0","rollForward":"latestPatch","framework":{"name":"Microsoft.NETCore.App","version":"10.0.0"},"configProperties":{"System.Globalization.Invariant":false}}}' > reference.runtimeconfig.json
echo 'dotnet exec --runtimeconfig reference.runtimeconfig.json reference.exe "$@"' > run.sh
