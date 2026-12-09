<p align="center">
  <img src="docs/assets/logo.jpg" alt="Logo: the letter S with an ESP32 board, wires and an SSD" width="180">
</p>

<h1 align="center">Cat Bank ATM</h1>

<p align="center">
  <b>An automated teller machine in COBOL: account and PIN login, balance, deposit and withdrawal, in a terminal.</b>
</p>

<p align="center">
  <img alt="COBOL" src="https://img.shields.io/badge/language-COBOL-005CA5">
  <img alt="GnuCOBOL 3.x" src="https://img.shields.io/badge/compiler-GnuCOBOL%203.x-555555">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-green">
</p>

## What this is

A single COBOL program that acts like a bank ATM. Three test accounts live in a table in memory. You log in with an account number and a PIN, then pick an operation from a menu. Everything runs in the terminal; there are no files and no database.

It is a small exercise in the things banking COBOL is known for: fixed-point money fields, edited pictures for display, table lookups and a menu-driven state loop.

## Run it

You need [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x. The source is free-format, so pass `-free`.

```bash
cobc -x -free ATM.cob -o atm
./atm
```

## Test accounts

| Account | PIN  | Name         | Opening balance |
|---------|------|--------------|-----------------|
| 12345   | 1111 | MR. WHISKERS | $1,000.50       |
| 88888   | 1985 | DR. E. BROWN | $5,000,000.00   |
| 54321   | 0000 | MARTY MCFLY  | $10.00          |

## How it works

```mermaid
flowchart TD
  Start([Start]) --> Init["INIT-DB: load 3 accounts"]
  Init --> DB[("ACCOUNT-DB table, in memory")]
  Init --> Nine
  subgraph Idle["Idle screen"]
    Nine{"Input is exactly 9?"}
  end
  Nine -- yes --> Off(["SYSTEM POWERING DOWN"])
  Nine -- no --> Acct
  subgraph Login["Login"]
    Acct{"Account is 5 digits?"} -- yes --> Pin{"PIN is 4 digits?"}
    Pin -- yes --> Match{"Account and PIN match?"}
    Match -- no --> Third{"3rd failure in a row?"}
  end
  Acct -- no --> Nine
  Pin -- no --> Nine
  Third -- no --> Nine
  Third -- yes --> Lock["ATM LOCKED"] --> Off
  DB -.-> Match
  Match -- yes --> Menu
  subgraph Session["Menu, logged in"]
    Menu{"Menu key?"}
    Menu -- 1 --> Bal["Show balance"]
    Menu -- 2 --> Dep["Read amount, deposit if under the limit"]
    Menu -- 3 --> Wd["Read amount, withdraw if funds allow"]
    Menu -- other --> Bad["INVALID SELECTION"]
    Bal & Dep & Wd & Bad --> Menu
    Menu -- 4 --> Out["Log out, clear session"]
  end
  Dep & Wd -.-> DB
  Out --> Nine
```

- **Idle screen.** Press Enter to start. Type exactly `9` to shut the system down (this is the operator's shutdown; customers cannot shut down from the menu).
- **Login.** A wrong account and a wrong PIN give the same message, so the screen does not reveal which accounts exist. After 3 failed logins in a row the ATM prints `ATM LOCKED` and shuts down; restart it to use it again.
- **Menu.**

  | Key | Action |
  |-----|--------|
  | 1 | Balance inquiry |
  | 2 | Deposit funds |
  | 3 | Withdraw funds (refused if the balance is too low) |
  | 4 | Log out, eject the card and clear the session |

Amounts accept `100`, `100.5` or `100.00`. Zero, negative, non-numeric input and more than 2 decimal places of value are refused with `INVALID AMOUNT.`. A deposit that would take the balance above $9,999,999.99 is refused with `AMOUNT EXCEEDS ACCOUNT LIMIT.` and the balance stays the same.

Part of a real run (input piped in, so the typed values do not echo). The user logs in as 12345, deposits `100.00`, then withdraws `50`:

```
PLEASE ENTER ACCOUNT NUMBER (5 DIGITS): PLEASE ENTER PIN (4 DIGITS):
ACCESS GRANTED. WELCOME, MR. WHISKERS

===================================
       CAT BANK OPERATIONS
===================================
 1. BALANCE INQUIRY
 2. DEPOSIT FUNDS
 3. WITHDRAW FUNDS
 4. LOGOUT / EJECT CARD
===================================
SELECT OPTION: ENTER DEPOSIT AMOUNT: DEPOSIT SUCCESSFUL.

CURRENT BALANCE:     $1,100.50
...
SELECT OPTION: ENTER WITHDRAWAL AMOUNT: CASH BEING COUNTED...PLEASE WAIT

CURRENT BALANCE:     $1,050.50
```

The program flow is drawn in [SCHEMATIC.md](SCHEMATIC.md).

## Test

```bash
bash test.sh
```

It needs `cobc` on the PATH. It builds the program in a temp folder, pipes scripted sessions into it and checks the output: amount parsing, the $5,000,000.00 display, the account limit, login format checks, the lockout and the shutdown rule. It prints one line per check and exits non-zero if any check fails.

## Known issues

- The PIN is shown while you type it. A hidden PIN needs a SCREEN SECTION field with `SECURE`. That runs the program in full-screen (curses) mode: it fails with no terminal (`Error opening terminal`), which breaks `test.sh` and piped input, and it does not mix with the line-mode `DISPLAY` output used everywhere else.
- The PINs are stored in plain text in the program. This is a demo, not secure software.

## Layout

```
ATM.cob        the program
test.sh        scripted session tests
SCHEMATIC.md   flow and state diagrams
LICENSE        MIT
```

## License

MIT. See [LICENSE](LICENSE).
