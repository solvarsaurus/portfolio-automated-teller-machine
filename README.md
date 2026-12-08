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

1. **Idle screen.** Press Enter to start, or 9 to shut the system down.
2. **Login.** Enter a 5-digit account number and a 4-digit PIN. A wrong account and a wrong PIN give the same message, so the screen does not reveal which accounts exist.
3. **Menu.**

   | Key | Action |
   |-----|--------|
   | 1 | Balance inquiry |
   | 2 | Deposit funds |
   | 3 | Withdraw funds (refused if the balance is too low) |
   | 4 | Log out and eject the card |
   | 9 | Shut down the system |

A session from a real run:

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
 9. SHUTDOWN SYSTEM
===================================
SELECT OPTION:
CURRENT BALANCE:   $1,000.50
```

The program flow is drawn in [SCHEMATIC.md](SCHEMATIC.md).

## Known issues

These were found in a code review and are being fixed:

- Deposit and withdrawal reject normal amounts such as `100.00` or `50`. Only an input of exactly 10 digits is accepted.
- The balance display holds 6 whole-number digits, so the $5,000,000.00 test balance shows as `$000,000.00`.
- There is no limit on login attempts, the PIN is shown while typed, and logout does not clear the session. This is a demo, not secure software.

## Layout

```
ATM.cob        the program
SCHEMATIC.md   flow and state diagrams
LICENSE        MIT
```

## License

MIT. See [LICENSE](LICENSE).
