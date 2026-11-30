package main

import "fmt"

var a [100000]int64

func qs(lo, hi int64) {
	if lo >= hi {
		return
	}
	m := (lo + hi) / 2
	p := a[m]
	a[m] = a[hi]
	a[hi] = p
	s := lo
	for i := lo; i < hi; i++ {
		if a[i] < p {
			a[i], a[s] = a[s], a[i]
			s++
		}
	}
	a[hi] = a[s]
	a[s] = p
	qs(lo, s-1)
	qs(s+1, hi)
}

func main() {
	n := int64(100000)
	x := int64(12345)
	for k := int64(0); k < n; k++ {
		x = (x*1103515245 + 12345) % 2147483648
		a[k] = x
	}
	qs(0, n-1)
	var c int64
	for i := int64(0); i < n; i++ {
		c = (c + a[i]%1000003*(i+1)) % 1000000007
	}
	fmt.Println(a[0])
	fmt.Println(a[n-1])
	fmt.Println(c)
}
