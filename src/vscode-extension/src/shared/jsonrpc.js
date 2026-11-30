// Framing JSON-RPC 2.0 com cabecalho Content-Length (LSP e DAP usam o mesmo).
// Implementado a mao, sem dependencias: o vscode-jsonrpc nao esta instalado.

// Le um fluxo de bytes e chama onMessage(objeto) para cada mensagem completa.
class FrameReader {
  constructor(onMessage, onError) {
    this.buf = Buffer.alloc(0);
    this.onMessage = onMessage;
    this.onError = onError || (() => {});
  }

  push(chunk) {
    this.buf = this.buf.length ? Buffer.concat([this.buf, chunk]) : chunk;
    for (;;) {
      const sep = this.buf.indexOf('\r\n\r\n');
      if (sep < 0) return;
      const head = this.buf.subarray(0, sep).toString('ascii');
      const m = /Content-Length:\s*(\d+)/i.exec(head);
      if (!m) {
        this.onError(new Error('cabecalho sem Content-Length'));
        this.buf = Buffer.alloc(0);
        return;
      }
      const len = parseInt(m[1], 10);
      const start = sep + 4;
      if (this.buf.length < start + len) return;
      const body = this.buf.subarray(start, start + len).toString('utf8');
      this.buf = this.buf.subarray(start + len);
      let msg;
      try {
        msg = JSON.parse(body);
      } catch (err) {
        this.onError(err);
        continue;
      }
      this.onMessage(msg);
    }
  }
}

// Monta um quadro (cabecalho + corpo) para gravar no stream.
function frame(obj) {
  const body = Buffer.from(JSON.stringify(obj), 'utf8');
  return Buffer.concat([Buffer.from(`Content-Length: ${body.length}\r\n\r\n`, 'ascii'), body]);
}

module.exports = { FrameReader, frame };
