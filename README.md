# BB(2) spin-glass oracle

A Bend 2 program that decides every 2-state, 2-symbol Busy Beaver machine. Each machine is a charged quasi-particle on a 16-site Edwards-Anderson Ising chain. Metropolis Monte Carlo, at β = 1, thermalizes the bath between hops. The particle carries the tape, the head, and the state, and it is pinned to the bath site under the head.

Thermal flips never change the particle's charge. The halt transition is the only annihilation move. Its energy change is negative, so Metropolis accepts it and the particle decays.

- Decay means the machine halts.
- A particle still present after the horizon means it does not halt.

The horizon is 40 steps on a 32-cell tape. That decides BB(2) because every halting 2-state, 2-symbol machine halts within 6 steps (`S(2) = 6`). A finite Monte Carlo spin glass is computable, so this is not a halting oracle for arbitrary machines.

## Run

Install [Bend 2](https://bend-lang.com), then:

```bash
bend oracle.bend
```

To build a native binary:

```bash
bend oracle.bend -o oracle
./oracle
```

## Machines

| Name | Table | Verdict |
| --- | --- | --- |
| champion | `A0:1RB A1:1LB B0:1LA B1:1RH` | halts in 6 steps, 4 ones |
| immediate | `A0:1RH` | halts in 1 step, 1 one |
| three | `A0:1RB A1:1RH B0:1LA B1:1RH` | halts in 3 steps, 2 ones |
| writer | `A0:1RB A1:0LB B0:1LA B1:1RH` | halts in 6 steps, 3 ones |
| blank-halt | `A0:0LH` | halts in 1 step, 0 ones |
| bounce | `A0:1RB A1:1RB B0:1LA B1:1LA` | does not halt |
| right-run | `A0:0RA` | does not halt |
| left-run | `A0:1LA` | does not halt |

Each line also prints how many Metropolis proposals the bath accepted and the final energy of the glass, including the particle's excitation while it is alive. A line ends in `ok` when the verdict matches the expected charge, and, for the halting machines, the expected step and one counts.
