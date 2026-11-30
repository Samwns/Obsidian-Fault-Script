// Stub minimo do modulo `vscode`, so para testar src/lsp/client.js fora do VS Code.
// Guarda os providers registrados (em __providers) e as diagnosticas (em __diags).
'use strict';

const providers = {};
const diags = new Map();

class Range {
  constructor(a, b, c, d) {
    this.start = { line: a, character: b };
    this.end = { line: c, character: d };
  }
}
class Location {
  constructor(uri, range) {
    this.uri = uri;
    this.range = range;
  }
}
class Hover {
  constructor(contents, range) {
    this.contents = contents;
    this.range = range;
  }
}
class MarkdownString {
  constructor(value) {
    this.value = value;
  }
}
class CompletionItem {
  constructor(label, kind) {
    this.label = label;
    this.kind = kind;
  }
}
class Diagnostic {
  constructor(range, message, severity) {
    this.range = range;
    this.message = message;
    this.severity = severity;
  }
}
class WorkspaceEdit {
  constructor() {
    this.edits = [];
  }
  replace(uri, range, newText) {
    this.edits.push({ uri: uri.toString(), range, newText });
  }
}
const reg = (name) => (_sel, provider) => {
  providers[name] = provider;
  return { dispose() {} };
};

module.exports = {
  Range, Location, Hover, MarkdownString, CompletionItem, Diagnostic, WorkspaceEdit,
  DiagnosticSeverity: { Error: 0, Warning: 1, Information: 2, Hint: 3 },
  CompletionItemKind: new Proxy({}, { get: () => 0 }),
  Uri: { parse: (s) => ({ toString: () => s, scheme: 'file', fsPath: s.replace(/^file:\/\//, '') }) },
  window: {
    createOutputChannel: () => ({ append() {}, appendLine() {}, dispose() {} }),
    showWarningMessage() {},
    showInformationMessage() {}
  },
  workspace: { textDocuments: [], workspaceFolders: [], getConfiguration: () => ({ get: (k, d) => d }) },
  languages: {
    createDiagnosticCollection: () => ({ set: (u, l) => diags.set(u.toString(), l), delete() {} }),
    registerDefinitionProvider: reg('def'),
    registerReferenceProvider: reg('ref'),
    registerRenameProvider: reg('rename'),
    registerHoverProvider: reg('hover'),
    registerCompletionItemProvider: reg('comp')
  },
  __providers: providers,
  __diags: diags
};
