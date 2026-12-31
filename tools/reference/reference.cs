// Runs dialogue files with Yarn Spinner's own compiler and runtime (NuGet, C#) and writes down everything they give:
// the file that GMDialogue's self-test must match line by line.
//   reference make <folder> [<folder> ...] <out.txt>      compiles and runs every .yarn file of the folders
//   reference compile <file.yarn> <out folder>            <name>.yarnc, <name>-Lines.csv and <name>-Metadata.csv
//   reference markup <lines.txt> <out.txt>                one line of text each: what the markup becomes
// See README.md in this folder. Every line of the output starts with a letter that says what it is.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Yarn;
using Yarn.Compiler;
using Yarn.Markup;
using Google.Protobuf;

class Player : IDialogueResponder {
    public List<string> Log = new List<string>();
    public CompilationResult R; public Dialogue D; public int Seed; public int Steps; public bool Enough;
    public LineParser Markup; int turn;
    static string E(string t) { return Program_.Esc(t); }
    string Text(Line l) {
        Yarn.Compiler.StringInfo i; string id = l.ID;
        if (!R.StringTable.TryGetValue(id, out i)) return "?";
        if (i.text == null && i.shadowLineID != null) R.StringTable.TryGetValue(i.shadowLineID, out i);
        string t = LineParser.ExpandSubstitutions(i.text, l.Substitutions);
        return Program_.Mark(Markup.ParseString(t, "en"));
    }
    void Step() { if (++Steps > 400) Enough = true; }
    public ValueTask HandleLine(Line line, CancellationToken token) { Step(); Log.Add("L " + line.ID + "\t" + Text(line)); if (Enough) Stop(); return new ValueTask(); }
    void Stop() { throw new OperationCanceledException(); }
    public ValueTask<int> HandleOptions(OptionSet options, CancellationToken token) {
        Step(); if (Enough) Stop();
        var open = new List<int>();
        foreach (var o in options.Options) { Log.Add("O " + (o.IsAvailable ? "1" : "0") + " " + o.Line.ID + "\t" + Text(o.Line)); if (o.IsAvailable) open.Add(o.ID); }
        int pick = open.Count == 0 ? -1 : open[(Seed + turn * (Seed + 1)) % open.Count]; turn++;
        Log.Add("=P " + pick);
        return new ValueTask<int>(pick);
    }
    public ValueTask HandleCommand(Command command, CancellationToken token) { Step(); Log.Add("C " + E(command.Text)); if (Enough) Stop(); return new ValueTask(); }
    public ValueTask HandleNodeStart(string node, CancellationToken token) { Step(); Log.Add("N " + E(node)); if (Enough) Stop(); return new ValueTask(); }
    public ValueTask HandleNodeComplete(string node, CancellationToken token) { Log.Add("n " + E(node)); return new ValueTask(); }
    public ValueTask HandleDialogueComplete() { Log.Add("."); return new ValueTask(); }
    public ValueTask PrepareForLines(List<string> lineIDs, CancellationToken token) { return new ValueTask(); }
    public bool CanCallFunction(string f) { return f == "visited" || f == "visited_count" || f == "assert" || Program_.Extra.ContainsKey(f); }
    public ValueTask<IConvertible> InvokeFunction(string f, IConvertible[] p, CancellationToken token) {
        IConvertible r;
        if (f == "visited") r = D.IsNodeVisited(p[0].ToString(CultureInfo.InvariantCulture));
        else if (f == "visited_count") r = D.GetNodeVisitCount(p[0].ToString(CultureInfo.InvariantCulture));
        else { r = Program_.Call(f, p); }
        return new ValueTask<IConvertible>(r);
    }
}

static class Program_ {
    public static string Esc(string t) { return t == null ? "~" : t.Replace("\\", "\\\\").Replace("\n", "\\n").Replace("\r", "\\r").Replace("\t", "\\t"); }
    static string F(float f) { return f.ToString("R", CultureInfo.InvariantCulture); }

    // functions of the "game", the same as in the self-test
    public static Dictionary<string, FunctionType> Extra = new Dictionary<string, FunctionType>();
    static FunctionType Fn(IType r, params IType[] p) { return new FunctionType(r, p); }
    public static void Setup() {
        Extra["assert"] = Fn(Types.Boolean, Types.Boolean);
        Extra["add_three_operands"] = Fn(Types.Number, Types.Number, Types.Number, Types.Number);
        Extra["set_objective_complete"] = Fn(Types.Boolean, Types.String);
        Extra["is_objective_active"] = Fn(Types.Boolean, Types.String);
        Extra["last_value"] = null;
        Extra.Remove("last_value");
        Extra["dummy_bool"] = Fn(Types.Boolean); Extra["dummy_number"] = Fn(Types.Number); Extra["dummy_string"] = Fn(Types.String);
        Extra["shout"] = Fn(Types.String, Types.String);
    }
    public static IConvertible Call(string f, IConvertible[] p) {
        var c = CultureInfo.InvariantCulture;
        switch (f) {
            case "assert": return p[0].ToBoolean(c);
            case "add_three_operands": return p[0].ToSingle(c) + p[1].ToSingle(c) + p[2].ToSingle(c);
            case "set_objective_complete": case "is_objective_active": case "dummy_bool": return true;
            case "dummy_number": return 1; case "dummy_string": return "string";
            case "shout": return p[0].ToString(c).ToUpperInvariant() + "!";
        }
        throw new Exception("no function " + f);
    }

    public static string Mark(MarkupParseResult m) {
        var s = new StringBuilder(Esc(m.Text));
        foreach (var a in m.Attributes) {
            s.Append("\t" + a.Name + " " + a.Position + " " + a.Length);
            foreach (var p in a.Properties) s.Append(" " + p.Key + "=" + p.Value.Type.ToString()[0] + Esc(p.Value.ToString(CultureInfo.InvariantCulture)).Replace(" ", "\\s"));
        }
        return s.ToString();
    }

    static string Ins(Instruction i) {
        switch (i.InstructionTypeCase) {
            case Instruction.InstructionTypeOneofCase.JumpTo: return "jump " + i.JumpTo.Destination;
            case Instruction.InstructionTypeOneofCase.PeekAndJump: return "peek_jump";
            case Instruction.InstructionTypeOneofCase.RunLine: return "line " + i.RunLine.LineID + " " + i.RunLine.SubstitutionCount;
            case Instruction.InstructionTypeOneofCase.RunCommand: return "command " + i.RunCommand.SubstitutionCount + " " + Esc(i.RunCommand.CommandText);
            case Instruction.InstructionTypeOneofCase.AddOption: return "option " + i.AddOption.LineID + " " + i.AddOption.Destination + " " + i.AddOption.SubstitutionCount + " " + (i.AddOption.HasCondition ? 1 : 0);
            case Instruction.InstructionTypeOneofCase.ShowOptions: return "show";
            case Instruction.InstructionTypeOneofCase.PushString: return "string " + Esc(i.PushString.Value);
            case Instruction.InstructionTypeOneofCase.PushFloat: return "number " + F(i.PushFloat.Value);
            case Instruction.InstructionTypeOneofCase.PushBool: return "bool " + (i.PushBool.Value ? 1 : 0);
            case Instruction.InstructionTypeOneofCase.JumpIfFalse: return "jump_false " + i.JumpIfFalse.Destination;
            case Instruction.InstructionTypeOneofCase.Pop: return "pop";
            case Instruction.InstructionTypeOneofCase.CallFunc: return "call " + i.CallFunc.FunctionName;
            case Instruction.InstructionTypeOneofCase.PushVariable: return "get " + i.PushVariable.VariableName;
            case Instruction.InstructionTypeOneofCase.StoreVariable: return "set " + i.StoreVariable.VariableName;
            case Instruction.InstructionTypeOneofCase.Stop: return "stop";
            case Instruction.InstructionTypeOneofCase.RunNode: return "node " + i.RunNode.NodeName;
            case Instruction.InstructionTypeOneofCase.PeekAndRunNode: return "peek_node";
            case Instruction.InstructionTypeOneofCase.DetourToNode: return "detour " + i.DetourToNode.NodeName;
            case Instruction.InstructionTypeOneofCase.PeekAndDetourToNode: return "peek_detour";
            case Instruction.InstructionTypeOneofCase.Return: return "return";
            case Instruction.InstructionTypeOneofCase.AddSaliencyCandidate: return "candidate " + i.AddSaliencyCandidate.ContentID + " " + i.AddSaliencyCandidate.ComplexityScore + " " + i.AddSaliencyCandidate.Destination;
            case Instruction.InstructionTypeOneofCase.AddSaliencyCandidateFromNode: return "candidate_node " + i.AddSaliencyCandidateFromNode.NodeName + " " + i.AddSaliencyCandidateFromNode.Destination;
            case Instruction.InstructionTypeOneofCase.SelectSaliencyCandidate: return "select";
        }
        return "?";
    }

    static void Dump(StringBuilder w, CompilationResult r) {
        foreach (var kv in r.Program.InitialValues.OrderBy(k => k.Key, StringComparer.Ordinal)) {
            var v = kv.Value;
            w.Append("V " + kv.Key + " " + (v.ValueCase == Operand.ValueOneofCase.FloatValue ? "N" + F(v.FloatValue) : v.ValueCase == Operand.ValueOneofCase.BoolValue ? "B" + (v.BoolValue ? 1 : 0) : "S" + Esc(v.StringValue)) + "\n");
        }
        foreach (var kv in r.StringTable) {
            var s = kv.Value;
            w.Append("S " + kv.Key + "\t" + Esc(s.text) + "\t" + s.nodeName + "\t" + s.lineNumber + "\t" + (s.isImplicitTag ? 1 : 0) + "\t" + (s.shadowLineID ?? "~") + "\t" + string.Join(" ", s.metadata) + "\n");
        }
        foreach (var kv in r.Program.Nodes.OrderBy(k => k.Key, StringComparer.Ordinal)) {
            w.Append("@ " + kv.Key + "\n");
            foreach (var h in kv.Value.Headers) w.Append("H " + h.Key + "\t" + Esc(h.Value) + "\n");
            foreach (var i in kv.Value.Instructions) w.Append("I " + Ins(i) + "\n");
        }
    }

    public static CompilationResult Compile(string name, string text) {
        var decl = new List<Declaration>();
        foreach (var kv in Extra) decl.Add(new DeclarationBuilder().WithName(kv.Key).WithType(kv.Value).Declaration);
        var job = CompilationJob.CreateFromString(name, text, decl);
        return Compiler.Compile(job);
    }

    static int programs, walks, lines, refused;

    static void One(StringBuilder w, string name, string text) {
        w.Append("## " + name + "\n");
        foreach (var l in text.Split('\n')) w.Append("|" + l.Replace("\r", "\\r") + "\n");
        CompilationResult r = null; string broke = null;
        try { r = Compile(name, text); } catch (Exception e) { broke = e.GetType().Name; }
        if (broke != null) { w.Append("X " + broke + "\n"); refused++; return; }
        foreach (var d in r.Diagnostics) w.Append("D " + d.Code + " " + d.Severity.ToString()[0] + " " + (d.Range.Start.Line + 1) + " " + d.Range.Start.Character + "\t" + Esc(d.Message) + "\n");
        if (r.Program == null || r.Diagnostics.Any(d => d.Severity == Diagnostic.DiagnosticSeverity.Error)) { w.Append("X\n"); refused++; return; }
        programs++;
        Dump(w, r);
        bool random = text.Contains("random") || text.Contains("dice(");
        var seen = new HashSet<string>();
        foreach (string strategy in new[] { "first", "best", "least" })
        foreach (var node in r.Program.Nodes.Values.Where(n => !n.Tags.Contains("Yarn.SmartVariable")).Select(n => n.Name).OrderBy(n => n, StringComparer.Ordinal).Take(12)) {
            if (random) break;
            for (int seed = 0; seed < 5; seed++) {
                var store = new MemoryVariableStore(); var d = new Dialogue(store); var p = new Player { R = r, D = d, Seed = seed, Markup = new LineParser() };
                var b = new BuiltInMarkupReplacer(); p.Markup.RegisterMarkerProcessor("select", b); p.Markup.RegisterMarkerProcessor("plural", b); p.Markup.RegisterMarkerProcessor("ordinal", b);
                d.Responder = p; d.Program = r.Program; string end = "";
                d.ContentSaliencyStrategy = strategy == "first" ? new Yarn.Saliency.FirstSaliencyStrategy() : strategy == "best" ? (Yarn.Saliency.IContentSaliencyStrategy)new Yarn.Saliency.BestSaliencyStrategy() : new Yarn.Saliency.BestLeastRecentlyViewedSaliencyStrategy(store);
                // twice with the same variables, so that what depends on earlier visits is reached too
                for (int round = 0; round < 3 && end == ""; round++) {
                    p.Log.Add("=G " + node);
                    try { d.StartDialogue(node).AsTask().GetAwaiter().GetResult(); }
                    catch (OperationCanceledException) { end = "E enough"; }
                    catch (Exception) { end = "E error"; }
                }
                if (end != "") p.Log.Add(end);
                foreach (var v in r.Program.InitialValues.Keys.OrderBy(k => k, StringComparer.Ordinal)) {
                    IConvertible c; if (store.TryGetValue<IConvertible>(v, out c)) p.Log.Add("v " + v + " " + (c is string ? "S" + Esc((string)c) : c is bool ? "B" + ((bool)c ? 1 : 0) : "N" + F(c.ToSingle(CultureInfo.InvariantCulture))));
                }
                string body = string.Join("\n", p.Log);
                if (!seen.Add(body)) continue;
                w.Append("=W " + strategy + "\n" + body + "\n"); walks++; lines += p.Log.Count;
            }
        }
    }

    static IEnumerable<string> Bodies(string file) {
        // a file of several small stories: "#### name" before each
        yield return File.ReadAllText(file);
    }

    static void Make(string[] a) {
        var w = new StringBuilder();
        for (int d = 1; d < a.Length - 1; d++)
            foreach (string f in Directory.GetFiles(a[d], "*.yarn", SearchOption.AllDirectories).OrderBy(x => x, StringComparer.Ordinal)) {
                if (new FileInfo(f).Length > 100000) continue;
                string t = File.ReadAllText(f), name = Path.GetFileName(Path.GetDirectoryName(f)) + "/" + Path.GetFileName(f);
                if (t.StartsWith("#### ")) {
                    foreach (var part in ("\n" + t.Replace("\r", "")).Split(new[] { "\n#### " }, StringSplitOptions.RemoveEmptyEntries)) {
                        int e = (part + "\n").IndexOf('\n'); One(w, part.Substring(0, e).Trim() + ".yarn", e < part.Length ? part.Substring(e + 1) : "");
                    }
                } else One(w, name, t);
            }
        File.WriteAllText(a[a.Length - 1], w.ToString(), new UTF8Encoding(false));
        Console.WriteLine(programs + " programs, " + refused + " refused, " + walks + " walks, " + lines + " lines");
    }

    static string Csv(string t) { t = t ?? ""; return t.IndexOfAny(new[] { ',', '"', '\n', '\r' }) >= 0 || t.StartsWith(" ") || t.EndsWith(" ") ? "\"" + t.Replace("\"", "\"\"") + "\"" : t; }

    static void Out(string file, string folder) {
        string name = Path.GetFileNameWithoutExtension(file); var r = Compile(Path.GetFileName(file), File.ReadAllText(file));
        foreach (var d in r.Diagnostics) Console.WriteLine(d);
        if (r.Program == null) return;
        File.WriteAllBytes(Path.Combine(folder, name + ".yarnc"), r.Program.ToByteArray());
        var l = new StringBuilder("id,text,file,node,lineNumber\n"); var m = new StringBuilder("id,node,lineNumber,tags\n");
        foreach (var kv in r.StringTable) {
            var s = kv.Value; string text = s.text; if (text == null && s.shadowLineID != null) text = r.StringTable[s.shadowLineID].text;
            l.Append(kv.Key + "," + Csv(text) + "," + Csv(s.fileName) + "," + Csv(s.nodeName) + "," + s.lineNumber + "\n");
            if (s.metadata.Length > 0) m.Append(kv.Key + "," + Csv(s.nodeName) + "," + s.lineNumber + "," + Csv(string.Join(" ", s.metadata)) + "\n");
        }
        File.WriteAllText(Path.Combine(folder, name + "-Lines.csv"), l.ToString(), new UTF8Encoding(false));
        File.WriteAllText(Path.Combine(folder, name + "-Metadata.csv"), m.ToString(), new UTF8Encoding(false));
    }

    static void MarkupAll(string from, string to) {
        var w = new StringBuilder();
        foreach (var line in File.ReadAllLines(from)) {
            if (line == "") continue;
            int tab = line.IndexOf('\t'); string code = line.Substring(0, tab), text = line.Substring(tab + 1).Replace("\\n", "\n");
            var p = new LineParser(); var b = new BuiltInMarkupReplacer(); p.RegisterMarkerProcessor("select", b); p.RegisterMarkerProcessor("plural", b); p.RegisterMarkerProcessor("ordinal", b);
            string s; try { var r = p.ParseStringAndIncludeMarkupDiagnostics(text, code, true); s = (r.Item2.Count > 0 ? "!" + string.Join("|", r.Item2.Select(x => Esc(x.Message))) + "\t" : "") + Mark(r.Item1); } catch (Exception e) { s = "X " + e.GetType().Name; }
            w.Append(line + "\n>" + s + "\n");
        }
        File.WriteAllText(to, w.ToString(), new UTF8Encoding(false));
    }

    static int Main(string[] a) {
        CultureInfo.CurrentCulture = CultureInfo.InvariantCulture; Setup();
        if (a[0] == "make") Make(a);
        else if (a[0] == "compile") Out(a[1], a[2]);
        else if (a[0] == "markup") MarkupAll(a[1], a[2]);
        return 0;
    }
}
