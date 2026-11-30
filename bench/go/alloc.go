package main

import "fmt"

// sink força a alocação no heap (evita que o compilador elida o array).
var sink *[2]int64

func main() {
	var s int64
	for i := int64(0); i < 1000000; i++ {
		b := &[2]int64{i, i + 1}
		sink = b
		s = (s + b[1]) % 1000000007
	}
	fmt.Println(s)
}
