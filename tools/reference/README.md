# Comparing with Yarn Spinner

`reference.cs` compiles and runs stories with Yarn Spinner's own C# library (version 3.3.2) and writes down each program instruction by instruction, each error, and each line, option, command and variable of many conversations. GMDialogue's self-test does the same with GML and must say the same.

Needed: Windows with .NET 10 and the compiler of the .NET Framework that comes with Windows, Git Bash, and these NuGet packages, unpacked: YarnSpinner 3.3.2, YarnSpinner.Compiler 3.3.2 and what they need (Antlr4.Runtime.Standard, Google.Protobuf, CsvHelper and the packages these ask for).

```bash
bash build.sh <folder with the packages> <work folder>
cd <work folder>
bash run.sh make <repo>/tools/reference/stories <YarnSpinner>/Tests/TestCases <YarnSpinner>/Tests conformance.txt    # -> datafiles/test
bash run.sh compile all.yarn <folder>          # a compiled story and its two tables -> datafiles/test/all*
bash run.sh markup lines.txt answers.txt       # one line each: <language> TAB <text with markup> -> datafiles/test/markup.txt
```

- `stories/`: our own stories, for what the test stories of Yarn Spinner don't reach: every operator with every pair of types, numbers as text, errors, smart variables, enums, line groups, node groups, `once`, detours, markup.
- `datafiles/test/plurals.txt` has the plural of 63 numbers in every language, asked in the same way as the markup.

Each story is walked with several ways of choosing and of picking. Where chance decides, both sides take the first of the equal ones.
