package main

import "fmt"

func main() {
	var s int64
	for i := int64(0); i < 100000000; i++ {
		s = (s + i*i) % 1000000007
	}
	fmt.Println(s)
}
