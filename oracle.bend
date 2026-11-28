import Base

# BB(2) halting oracle as a spin-glass quasi-particle.
#
# A 2-state, 2-symbol machine is a charged quasi-particle on a 16-site
# Edwards-Anderson chain. Couplings and fields are a hash of the transition
# table. Each hop of the particle is one machine step, and between hops
# Metropolis (beta = 1) thermalizes the bath. The particle is pinned to the
# bath site under the head.
#
# Thermal flips conserve charge. The halt transition is the only annihilation
# proposal. It releases a fixed excitation, the energy change is negative, and
# Metropolis accepts it: the quasi-particle decays. Decay means the machine
# halts. A particle still present after the horizon does not.
#
# S(2) = 6, so every halting BB(2) machine dies inside a horizon of 40 steps
# on a 32-cell tape. This does not decide arbitrary machines. A finite Monte
# Carlo spin glass is computable, and the halting problem is not.

type Bath is Data:
  Bath{spins: U32, seed: U32, accepts: U32}

type Pack is Data:
  Pack{halt: Bool, escaped: Bool, tape: U32, head: U32, flavor: U32, spins: U32, seed: U32, accepts: U32, steps: U32}

type Verdict is Data:
  Verdict{charge: U32, steps: U32, ones: U32, accepts: U32, bias: U32}

def bit(+word: U32, i: Nat) -> U32:
  U32.and(U32.shrn(word, i), 1)

def xorshift(+s: U32) -> U32:
  +a = (s .^. (s << 13n : U32) : U32)
  +b = (a .^. (a >> 7n : U32) : U32)
  (b .^. (b << 17n : U32) : U32)

def stir_if(z: Bool, x: U32) -> U32:
  match z:
    case True{}:
      1
    case False{}:
      x

def stir(s: U32) -> U32:
  +x = xorshift(s)
  stir_if(U32.is_zero(x), x)

def left_nat(site: Nat) -> Nat:
  match site:
    case 0n:
      15n
    case 1n+p:
      p

def right_nat(site: Nat) -> Nat:
  i = U32.from_nat(site)
  U32.to_nat(U32.mod(U32.add(i, 1), 16))

def add_pm(acc: U32, plus: Bool) -> U32:
  match plus:
    case True{}:
      (acc + 1 : U32)
    case False{}:
      (acc - 1 : U32)

def judge_8(is8: Bool, roll: U32) -> Bool:
  match is8:
    case True{}:
      (roll < 3 : U32)
    case False{}:
      False{}

def judge_mag(is4: Bool, is8: Bool, roll: U32) -> Bool:
  match is4:
    case True{}:
      (roll < 183 : U32)
    case False{}:
      judge_8(is8, roll)

def judge_pos(zero: Bool, +mag: U32, roll: U32) -> Bool:
  match zero:
    case True{}:
      True{}
    case False{}:
      judge_mag(U32.is_eq(mag, 4), U32.is_eq(mag, 8), roll)

def judge(neg: Bool, +mag: U32, roll: U32) -> Bool:
  match neg:
    case True{}:
      True{}
    case False{}:
      judge_pos(U32.is_zero(mag), mag, roll)

def delta_neg(up: Bool, lt: Bool, gt: Bool) -> Bool:
  match up:
    case True{}:
      lt
    case False{}:
      gt

def delta_mag_if(less: Bool, +k: U32) -> U32:
  match less:
    case True{}:
      U32.mul(4, U32.sub(2, k))
    case False{}:
      U32.mul(4, U32.sub(k, 2))

def delta_mag(+k: U32) -> U32:
  delta_mag_if(U32.is_lt(k, 2), k)

def add4(a: U32, b: U32, c: U32, d: U32) -> U32:
  U32.add(U32.add(a, b), U32.add(c, d))

def flip_ok(+site: Nat, +spins: U32, +bonds: U32, +fields: U32, seed: U32, particle: U32) -> Bool:
  +spin = bit(spins, site)
  +left = left_nat(site)
  s_left = bit(spins, left)
  s_right = bit(spins, right_nat(site))
  j_left = bit(bonds, left)
  j_right = bit(bonds, site)
  h = bit(fields, site)
  here = Bool.to_u32(U32.is_eq(U32.from_nat(site), particle))
  +k = add4(Bool.to_u32(U32.is_eq(j_left, s_left)), Bool.to_u32(U32.is_eq(j_right, s_right)), h, here)
  +roll = xorshift(seed)
  judge(delta_neg(U32.is_eq(spin, 1), U32.is_lt(k, 2), U32.is_gt(k, 2)), delta_mag(k), (roll % 10000 : U32))

def next_spins(ok: Bool, site: Nat, spins: U32) -> U32:
  match ok:
    case True{}:
      U32.xor(spins, U32.shln(1, site))
    case False{}:
      spins

def next_accepts(ok: Bool, accepts: U32) -> U32:
  match ok:
    case True{}:
      (accepts + 1 : U32)
    case False{}:
      accepts

def sweep(i: Nat, +spins: U32, +bonds: U32, +fields: U32, +seed: U32, accepts: U32, +particle: U32) -> Bath:
  match i:
    case 0n:
      Bath{spins, seed, accepts}
    case 1n++p:
      +ok = flip_ok(p, spins, bonds, fields, seed, particle)
      sweep(p, next_spins(ok, p, spins), bonds, fields, xorshift(seed), next_accepts(ok, accepts), particle)

def write_symbol(+tape: U32, +head: U32, w: U32) -> U32:
  +i = U32.to_nat(head)
  U32.or(U32.and(tape, U32.not(U32.shln(1, i))), U32.shln(w, i))

def move_right_h(at_end: Bool, head: U32) -> U32:
  match at_end:
    case True{}:
      32
    case False{}:
      (head + 1 : U32)

def move_left_h(at_start: Bool, head: U32) -> U32:
  match at_start:
    case True{}:
      32
    case False{}:
      (head - 1 : U32)

def move_head(+head: U32, move_right: Bool) -> U32:
  match move_right:
    case True{}:
      move_right_h(U32.is_eq(head, 31), head)
    case False{}:
      move_left_h(U32.is_zero(head), head)

def nibble(+machine: U32, flavor: U32, symbol: U32) -> U32:
  idx = U32.add(U32.mul(flavor, 2), symbol)
  U32.and(U32.shrn(machine, U32.to_nat(U32.mul(idx, 4))), 15)

def keep_head_esc(escaped: Bool, old: U32, new: U32) -> U32:
  match escaped:
    case True{}:
      old
    case False{}:
      new

def keep_head(halt: Bool, escaped: Bool, old: U32, new: U32) -> U32:
  match halt:
    case True{}:
      old
    case False{}:
      keep_head_esc(escaped, old, new)

def with_bath(b: Bath, halt: Bool, escaped: Bool, tape: U32, head: U32, flavor: U32, steps: U32) -> Pack:
  match b:
    case Bath{spins, seed, accepts}:
      Pack{halt, escaped, tape, head, flavor, spins, seed, accepts, steps}

def prepare(+machine: U32, +tape: U32, +head: U32, flavor: U32, +spins: U32, +bonds: U32, +fields: U32, seed: U32, accepts: U32, steps: U32) -> Pack:
  +nib = nibble(machine, flavor, bit(tape, U32.to_nat(head)))
  w = U32.and(nib, 1)
  move_right = U32.is_eq(U32.and(U32.shr(nib), 1), 1)
  +nxt = U32.and(U32.shrn(nib, 2n), 3)
  tape2 = write_symbol(tape, head, w)
  +head2 = move_head(head, move_right)
  +halt = U32.is_eq(nxt, 2)
  +escaped = U32.is_eq(head2, 32)
  kept = keep_head(halt, escaped, head, head2)
  with_bath(sweep(16n, spins, bonds, fields, seed, accepts, U32.mod(head, 16)), halt, escaped, tape2, kept, nxt, (steps + 1 : U32))

def add_exc_if(dead: Bool, acc: U32) -> U32:
  match dead:
    case True{}:
      acc
    case False{}:
      (acc + 32 : U32)

def add_exc(acc: U32, charge: U32) -> U32:
  add_exc_if(U32.is_zero(charge), acc)

def add_bond(+site: Nat, +spins: U32, bonds: U32, acc: U32) -> U32:
  eq = Bool.to_u32(U32.is_eq(bit(spins, site), bit(spins, right_nat(site))))
  add_pm(acc, U32.is_ne(bit(bonds, site), eq))

def add_field(+site: Nat, spins: U32, fields: U32, acc: U32) -> U32:
  add_pm(acc, U32.is_ne(bit(fields, site), bit(spins, site)))

def add_pin_if(dead: Bool, +site: Nat, spins: U32, particle: U32, acc: U32) -> U32:
  match dead:
    case True{}:
      acc
    case False{}:
      pin = Bool.to_u32(U32.is_eq(U32.from_nat(site), particle))
      add_pm(acc, U32.is_ne(pin, bit(spins, site)))

def add_pin(site: Nat, spins: U32, particle: U32, charge: U32, acc: U32) -> U32:
  add_pin_if(U32.is_zero(charge), site, spins, particle, acc)

def energy(i: Nat, +spins: U32, +bonds: U32, +fields: U32, +particle: U32, +charge: U32, acc: U32) -> U32:
  match i:
    case 0n:
      add_exc(acc, charge)
    case 1n++p:
      acc1 = add_bond(p, spins, bonds, acc)
      acc2 = add_field(p, spins, fields, acc1)
      acc3 = add_pin(p, spins, particle, charge, acc2)
      energy(p, spins, bonds, fields, particle, charge, acc3)

def finish(+charge: U32, steps: U32, tape: U32, accepts: U32, +spins: U32, +bonds: U32, +fields: U32, head: U32) -> Verdict:
  ones = U32.from_nat(U32.popcount(tape))
  bias = energy(16n, spins, bonds, fields, U32.mod(head, 16), charge, 100)
  Verdict{charge, steps, ones, accepts, bias}

def halt_ok(seed: U32) -> Bool:
  +roll = xorshift(seed)
  judge(True{}, 0, (roll % 10000 : U32))

def finish_decay(ok: Bool, steps: U32, tape: U32, accepts: U32, spins: U32, bonds: U32, fields: U32, head: U32) -> Verdict:
  match ok:
    case True{}:
      finish(0, steps, tape, accepts, spins, bonds, fields, head)
    case False{}:
      finish(1, steps, tape, accepts, spins, bonds, fields, head)

@unsafe def drive(fuel: Nat, +machine: U32, +tape: U32, +head: U32, +flavor: U32, +spins: U32, +bonds: U32, +fields: U32, seed: U32, accepts: U32, steps: U32) -> Verdict:
  match fuel:
    case 0n:
      finish(1, steps, tape, accepts, spins, bonds, fields, head)
    case 1n+p:
      drive_on(p, machine, bonds, fields, prepare(machine, tape, head, flavor, spins, bonds, fields, seed, accepts, steps))

@unsafe def drive_on(fuel: Nat, +machine: U32, +bonds: U32, +fields: U32, pack: Pack) -> Verdict:
  match pack:
    case Pack{halt, escaped, tape, head, flavor, spins, seed, accepts, steps}:
      drive_halt(halt, escaped, fuel, machine, tape, head, flavor, spins, bonds, fields, seed, accepts, steps)

@unsafe def drive_halt(halt: Bool, escaped: Bool, fuel: Nat, +machine: U32, tape: U32, head: U32, flavor: U32, spins: U32, +bonds: U32, +fields: U32, seed: U32, accepts: U32, steps: U32) -> Verdict:
  match halt:
    case True{}:
      finish_decay(halt_ok(seed), steps, tape, accepts, spins, bonds, fields, head)
    case False{}:
      drive_escape(escaped, fuel, machine, tape, head, flavor, spins, bonds, fields, seed, accepts, steps)

@unsafe def drive_escape(escaped: Bool, fuel: Nat, machine: U32, tape: U32, head: U32, flavor: U32, spins: U32, bonds: U32, fields: U32, seed: U32, accepts: U32, steps: U32) -> Verdict:
  match escaped:
    case True{}:
      finish(1, steps, tape, accepts, spins, bonds, fields, head)
    case False{}:
      drive(fuel, machine, tape, head, flavor, spins, bonds, fields, seed, accepts, steps)

def rule(w: U32, m: U32, n: U32) -> U32:
  U32.add(U32.add(w, U32.shln(m, 1n)), U32.shln(n, 2n))

def program(a0: U32, a1: U32, b0: U32, b1: U32) -> U32:
  U32.add(U32.add(a0, U32.shln(a1, 4n)), U32.add(U32.shln(b0, 8n), U32.shln(b1, 12n)))

def run(machine: U32) -> Verdict:
  +m = machine
  bonds = U32.and(stir((m + 2654435761 : U32)), 65535)
  fields = U32.and(stir(((m * 1315423911 : U32) + 97 : U32)), 65535)
  drive(40n, m, 0, 16, 0, 0, bonds, fields, stir((m + 123456789 : U32)), 0, 0)

def champion() -> U32:
  program(rule(1, 1, 1), rule(1, 0, 1), rule(1, 0, 0), rule(1, 1, 2))

def immediate() -> U32:
  program(rule(1, 1, 2), rule(1, 1, 2), rule(1, 1, 2), rule(1, 1, 2))

def three() -> U32:
  program(rule(1, 1, 1), rule(1, 1, 2), rule(1, 0, 0), rule(1, 1, 2))

def writer() -> U32:
  program(rule(1, 1, 1), rule(0, 0, 1), rule(1, 0, 0), rule(1, 1, 2))

def blank_halt() -> U32:
  program(rule(0, 0, 2), rule(0, 0, 2), rule(0, 0, 2), rule(0, 0, 2))

def bounce() -> U32:
  program(rule(1, 1, 1), rule(1, 1, 1), rule(1, 0, 0), rule(1, 0, 0))

def right_runner() -> U32:
  program(rule(0, 1, 0), rule(0, 1, 0), rule(0, 1, 1), rule(0, 1, 1))

def left_runner() -> U32:
  program(rule(1, 0, 0), rule(1, 0, 0), rule(1, 0, 1), rule(1, 0, 1))

def status_if(halted: Bool) -> String:
  match halted:
    case True{}:
      "halts"
    case False{}:
      "does not halt"

def status(charge: U32) -> String:
  status_if(U32.is_zero(charge))

def word2(ok: Bool) -> String:
  match ok:
    case True{}:
      "ok"
    case False{}:
      "FAIL"

def verdict_word(charge_ok: Bool, detail_ok: Bool) -> String:
  match charge_ok:
    case False{}:
      "FAIL"
    case True{}:
      word2(detail_ok)

def detail_if(skip: Bool, steps_ok: Bool, ones_ok: Bool) -> Bool:
  match skip:
    case True{}:
      True{}
    case False{}:
      Bool.and(steps_ok, ones_ok)

def detail_ok(check: U32, steps_ok: Bool, ones_ok: Bool) -> Bool:
  detail_if(U32.is_zero(check), steps_ok, ones_ok)

def show_bias_if(ge: Bool, +bias: U32) -> String:
  match ge:
    case True{}:
      U32.show((bias - 100 : U32))
    case False{}:
      "-" ++ U32.show((100 - bias : U32))

def show_bias(bias: U32) -> String:
  +b = bias
  show_bias_if(U32.is_ge(b, 100), b)

def line(name: String, v: Verdict, want_charge: U32, want_steps: U32, want_ones: U32, check: U32) -> String:
  match v:
    case Verdict{+charge, +steps, +ones, accepts, bias}:
      flag = verdict_word(U32.is_eq(charge, want_charge), detail_ok(check, U32.is_eq(steps, want_steps), U32.is_eq(ones, want_ones)))
      name ++ " " ++ status(charge) ++ " steps=" ++ U32.show(steps) ++ " ones=" ++ U32.show(ones) ++ " accepts=" ++ U32.show(accepts) ++ " energy=" ++ show_bias(bias) ++ " " ++ flag

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("BB(2) spin-glass oracle")
    IO.print("Quasi-particle on a 16-site Edwards-Anderson chain. Metropolis, beta=1.")
    IO.print("Decay means the BB(2) machine halts. Survival to step 40 means it does not.")
    IO.print(line("champion   ", run(champion()), 0, 6, 4, 1))
    IO.print(line("immediate  ", run(immediate()), 0, 1, 1, 1))
    IO.print(line("three      ", run(three()), 0, 3, 2, 1))
    IO.print(line("writer     ", run(writer()), 0, 6, 3, 1))
    IO.print(line("blank-halt ", run(blank_halt()), 0, 1, 0, 1))
    IO.print(line("bounce     ", run(bounce()), 1, 0, 0, 0))
    IO.print(line("right-run  ", run(right_runner()), 1, 0, 0, 0))
    IO.print(line("left-run   ", run(left_runner()), 1, 0, 0, 0))
