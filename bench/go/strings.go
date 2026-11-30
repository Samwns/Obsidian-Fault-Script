package main

import "fmt"

func main() {
	chunk := ""
	for k := 0; k < 64; k++ {
		chunk += "abcdefghijklmnop"
	}
	s := ""
	for j := 0; j < 1024; j++ {
		s += chunk
	}
	n := int64(len(s))
	var h int64
	for i := 0; i < len(s); i++ {
		h = (h*31 + int64(s[i])) % 1000003
	}
	fmt.Println(n)
	fmt.Println(h)
}
