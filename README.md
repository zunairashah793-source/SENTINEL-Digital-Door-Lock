# SENTINEL — Sequential Digital Door Lock System

**A five-state Moore finite-state machine for password-based access control.**

SENTINEL is an individual Digital Logic Design project demonstrating how combinational logic, state encoding, D flip-flops and a finite-state machine can work together to control an access sequence.

> **Academic simulation, not a production security product.** The Logisim circuit is the gate-level implementation. The browser application in `docs/` is a separate behavioural visualization of the same design specification; it does not execute the Logisim gates or communicate with the `.circ` file.

## At a glance

- Four-bit fixed demonstration password: `1011`
- Five Moore states: READY, FIRST FAILURE, SECOND FAILURE, LOCKOUT and ACCESS GRANTED
- Three-bit binary state encoding stored in three D flip-flops
- Three consecutive incorrect submissions enter LOCKOUT
- Administrator reset recovers from LOCKOUT
- RELOCK returns ACCESS GRANTED to READY
- Outputs: `UNLOCK`, `WARNING` and `LOCKOUT`

## Interactive visualization

Open [`docs/index.html`](docs/index.html) locally in a modern browser, or publish the `docs/` directory with GitHub Pages. No build tools, package installation or external JavaScript libraries are required.

**GitHub Pages URL format:** `https://<your-username>.github.io/<repository-name>/`

## Repository structure

```text
SENTINEL-Digital-Door-Lock/
├── README.md
├── docs/
│   ├── index.html
│   └── assets/
│       ├── styles.css
│       └── app.js
├── circuit/
│   └── README.md              # Add your actual .circ file here
├── screenshots/
│   └── README.md              # Add genuine Logisim screenshots here
├── report/
│   └── README.md              # Add the final report PDF here
└── presentation/
    └── README.md              # Add the final presentation PDF here
```

## Run the Logisim circuit

1. Install/open Logisim Evolution.
2. Download `circuit/SENTINEL_DLD_Circuit_FINAL.circ` from this repository (after you add your actual file).
3. Open the `.circ` file in Logisim Evolution.
4. Use the input pins and clock as described in your report.

The `.circ` file is intentionally **not fabricated or included** in this starter repository. Copy your tested circuit file into `circuit/` before publishing.

## Design specification

### State encoding

| State | Code | Meaning |
|---|---:|---|
| S0 | `000` | READY |
| S1 | `001` | FIRST FAILURE |
| S2 | `010` | SECOND FAILURE |
| S3 | `011` | LOCKOUT |
| S4 | `100` | ACCESS GRANTED |

Unused codes `101`, `110` and `111` decode to no active state. The next-state equations produce `000` for these codes, so the register returns to READY on the next rising clock edge.

### Inputs and controls

| Signal | Meaning |
|---|---|
| `P3..P0` | Four password bits |
| `V` | SUBMIT request; assumed to be a clean one-clock-cycle pulse |
| `M` | MATCH result from the password comparator |
| `CLK` | Common rising-edge clock |
| `A` | Synchronous ADMIN_RESET from LOCKOUT |
| `R` | Synchronous RELOCK from ACCESS GRANTED |
| `POR` | Active-high asynchronous clear to `000` |

The comparator equation is:

`M = P3 · NOT(P2) · P1 · P0`

### Next-state equations

Let `S0` through `S4` be the one-hot decoded current-state signals. A prime denotes logical NOT; `+` denotes OR; juxtaposition denotes AND.

```text
D2 = (S0 + S1 + S2) · V · M + S4 · NOT(R)
D1 = S1 · V · NOT(M) + S2 · (NOT(V) + NOT(M)) + S3 · NOT(A)
D0 = (S0 + S2) · V · NOT(M) + S1 · NOT(V) + S3 · NOT(A)
```

### Moore outputs

```text
UNLOCK  = S4
WARNING = S1 + S2
LOCKOUT = S3
```

Outputs depend on the current decoded state, not directly on the password input.

## Verification scenarios

| Scenario | Expected state sequence |
|---|---|
| Reset | any state → `000` (S0) asynchronously |
| First incorrect attempt | `000` → `001` |
| Second incorrect attempt | `001` → `010` |
| Third incorrect attempt | `010` → `011` |
| Correct password from S0/S1/S2 | current state → `100` |
| Correct password during S3 | remains `011` |
| Administrator recovery | `011` → `000` |
| Relock | `100` → `000` |
| No submit in S0/S1/S2 | hold current state |

## Design limitations

- The demonstration password is four bits and fixed in the circuit.
- The lockout state is volatile: POR clears the register to READY.
- Physical input debouncing/synchronization is outside the current design.
- `ADMIN_RESET` is a logic control input, not an authenticated administrator interface.
- `UNLOCK` is a logic output; no physical actuator or door hardware is included.
- The HTML visualization is a separate behavioural model and is not electrically connected to Logisim.

## Future improvements

Longer and programmable credentials, persistent lockout storage, administrator authentication, debounced/synchronized physical inputs, timed relocking, event logging and a properly isolated actuator driver could be considered in a future version.

## Author and academic context

- **Author:** Syeda Zunaira Shah (edit as needed)
- **Project:** Individual Digital Logic Design assignment
- **Category:** B — Sequential Logic Systems
- **Tool:** Logisim Evolution; vanilla HTML, CSS and JavaScript for the supplementary visualization

## Publishing the visualization with GitHub Pages

1. Push this repository to GitHub.
2. Open **Settings → Pages**.
3. Under **Build and deployment**, choose **Deploy from a branch**.
4. Select branch `main` and folder `/docs`, then save.
5. Wait for the Pages deployment to finish. The published URL will be shown on the Pages settings screen.

Do not put private information, student IDs, phone numbers, access tokens or passwords into the public repository.

## Live Demo

After GitHub Pages is enabled, the interactive behavioural visualization will be available at:

https://zunairashah793-source.github.io/SENTINEL-Digital-Door-Lock/

The browser visualization is a separate behavioural model. It does not execute or synchronize with the Logisim .circ circuit.

## Submitted Project Artifacts

- circuit/SENTINEL_DLD_Circuit_FINAL.circ — original editable Logisim circuit.
- docs/original-visualization/ — original HTML visualization, if selected during publishing.
- eport/ and presentation/ — final academic documents, if selected.
- screenshots/ — genuine screenshots selected during publishing.

Original HTML visualization file(s) are included under docs/original-visualization/.

Original HTML visualization file(s) are included under docs/original-visualization/.
