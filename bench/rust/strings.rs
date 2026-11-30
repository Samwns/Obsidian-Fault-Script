// Mesmo trabalho de C/C++/Zig/OFS/Go: cada passo aloca uma string nova de
// n+m bytes e copia os dois lados (sem o clone() extra da versão anterior).
fn cat(a: String, b: &str) -> String {
    let mut t = String::with_capacity(a.len() + b.len());
    t.push_str(&a);
    t.push_str(b);
    t
}
fn main() {
    let mut chunk = String::new();
    for _ in 0..64 { chunk = cat(chunk, "abcdefghijklmnop"); }
    let mut s = String::new();
    for _ in 0..1024 { s = cat(s, &chunk); }
    let mut h: i64 = 0;
    for b in s.bytes() { h = (h * 31 + b as i64) % 1000003; }
    println!("{}\n{}", s.len(), h);
}
