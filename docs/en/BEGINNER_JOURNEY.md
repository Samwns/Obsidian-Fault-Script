# OFS — Beginner's Journey

A step-by-step practical guide to learning Obsidian Fault Script (OFS) from the ground up, starting with primitives and advancing to structures, modules, and collections.

---

## How to Follow This Guide

1. Read and work through one module at a time.
2. Run each example via the terminal with `ofs run file.ofs` (or compile with `ofs build file.ofs -o app`).
3. Experiment by changing values and verifying compiler feedback.
4. Advance to the next module only after fully understanding the program output.

---

## Module 1: Variables and Primitive Types

**Goal**: Understand `core main()`, variable declarations with `fog` (or `forge`), console output with `echo()`, and fundamental types.

```ofs
core main() {
    fog name: rune = "Alice";
    fog age: ingot = 24;
    fog rating: crystal = 9.8;
    fog active: molten = true;

    echo(name);
    echo(age);
    echo(rating);
    echo(active);
}
```

**Challenge**: Declare additional variables to hold a city name (`rune`) and an exchange rate (`crystal`).

---

## Module 2: Conditionals and Loops

**Goal**: Use conditional branching (`if` / `else`) and loops (`while`).

```ofs
core main() {
    fog energy: ingot = 3;

    while (energy > 0) {
        echo(energy);
        energy = energy - 1;
    }

    if (energy == 0) {
        echo("Recharge required");
    }
}
```

**Challenge**: Write a loop that counts down from 5 to 1 and then prints "Liftoff".

---

## Module 3: Functions (`vein`)

**Goal**: Structure and reuse computational logic using the `vein` keyword.

```ofs
vein double(n: ingot) -> ingot {
    return n * 2;
}

vein add(a: ingot, b: ingot) -> ingot {
    return a + b;
}

core main() {
    echo(double(21));
    echo(add(10, 32));
}
```

**Challenge**: Write a function `average(a: ingot, b: ingot) -> ingot` that returns the integer arithmetic mean of two numbers.

---

## Module 4: Fixed-Width Integers

**Goal**: Work with machine-sized integer types (`glyph` (or `u8`), `u16`, `u32`, `i8`, `i32`).

```ofs
core main() {
    fog channel_r: glyph = 255;
    fog channel_g: glyph = 128;
    fog channel_b: glyph = 0;

    fog pixel: u32 = (channel_r as u32 << 16) | (channel_g as u32 << 8) | (channel_b as u32);
    echo(pixel);
}
```

**Challenge**: Extract the green channel (`channel_g`) back out from `pixel` using right bit-shifts and masking (`& 0xFF`).

---

## Module 5: Records (`monolith`) and Methods (`impl`)

**Goal**: Model composite structures and attach methods using `monolith` and `impl`.

```ofs
monolith Rectangle {
    width: ingot
    height: ingot
}

impl Rectangle {
    vein area(self: Rectangle) -> ingot {
        return self.width * self.height;
    }

    vein perimeter(self: Rectangle) -> ingot {
        return (self.width + self.height) * 2;
    }
}

core main() {
    fog r: Rectangle;
    r.width = 10;
    r.height = 20;

    echo(r.area());
    echo(r.perimeter());
}
```

**Challenge**: Add an `is_square(self: Rectangle) -> molten` method that returns true when width equals height.

---

## Module 6: Namespaces (`namespace`)

**Goal**: Group functions and constants under scoped identifiers to prevent collisions.

```ofs
namespace math_utils {
    vein square(x: ingot) -> ingot {
        return x * x;
    }

    vein cube(x: ingot) -> ingot {
        return x * x * x;
    }
}

core main() {
    echo(math_utils.square(5));
    echo(math_utils.cube(3));
}
```

---

## Module 7: Modular Code with `attach`

**Goal**: Split code across separate files and import functions.

Helper file `helper.ofs`:
```ofs
vein greet(name: rune) -> rune {
    return "Hello, " + name + "!";
}
```

Main file `main.ofs`:
```ofs
attach {F:./helper.ofs}

core main() {
    echo(greet("OFS"));
}
```

---

## Module 8: Arrays and Collections (`Array<T>`)

**Goal**: Store sequential collections of items, access values by index, and inspect array length.

```ofs
core main() {
    fog scores: Array<ingot> = [85, 92, 78];
    echo(scores[0]);

    scores[1] = 95;
    echo(scores[1]);
    echo(ofs_array_len(scores));
}
```

**Challenge**: Create an array with 4 numbers and compute their total sum using a loop.

---

## Module 9: Structured Loops (`cycle`)

**Goal**: Iterate cleanly using C-style indexed loops and collection traversal.

```ofs
core main() {
    cycle (fog i = 0; i < 5; i++) {
        echo(i);
    }

    fog items: Array<ingot> = [10, 20, 30];
    cycle (val in items) {
        echo(val);
    }
}
```

**Challenge**: Use `cycle (item in list)` to count how many numbers in an array are greater than 15.

---

## Next Steps

1. Read the [Getting Started Guide](../GETTING_STARTED.md)
2. Explore the [Language Reference](../LANGUAGE_REFERENCE.md)
3. Check out the real-world samples in `ofs/examples/`
