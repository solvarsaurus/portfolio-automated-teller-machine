# CAT BANK ATM - Program Schematic

## System Flow Diagram

```text
                 PROGRAM START (MAIN-LOGIC)
                            │
                            ▼
                 INIT-DB: load 3 test accounts
                            │
                            ▼
   ┌──────────► DISPLAY-IDLE-SCREEN ──── input exactly "9" ──────┐
   │                        │                                    │
   │                  any other input                            │
   │                        ▼                                    │
   │            LOGIN-SCREEN: account, then PIN                  │
   │                        │                                    │
   │      ┌─────────────────┼──────────────────┐                 │
   │      │                 │                  │                 │
   │  bad format       no match            match                 │
   │  (not exactly     (AUTHENTICATE-USER)  │                    │
   │   5 / 4 digits)        │                  │                 │
   │      │          add 1 to FAIL-COUNT    FAIL-COUNT = 0       │
   │      │                 │               LOGGED-IN            │
   │      │        3 in a row? ── yes ──► "ATM LOCKED" ──────────┤
   │      │                 │ no               │                 │
   │◄─────┴─────────────────┘                  ▼                 │
   │                              MAIN-MENU loop                 │
   │                              (PERFORM UNTIL LOGGED-OUT)     │
   │                                           │                 │
   │                ┌──────────┬───────────────┼──────────┐      │
   │                ▼          ▼               ▼          ▼      │
   │            1 Balance  2 Deposit      3 Withdraw   4 Logout  │
   │            SHOW-      READ-AMOUNT    READ-AMOUNT  clear     │
   │            BALANCE    ADD, refused   refused if   session   │
   │                       above limit    > balance       │      │
   │                │          │               │          │      │
   │                └──────────┴── back to menu┘          │      │
   │                                                      │      │
   └──────────────────────────────────────────────────────┘      │
                                                                 ▼
                                             "SYSTEM POWERING DOWN" / STOP RUN
```

Any other menu key prints `INVALID SELECTION.` and shows the menu again.

## Data Flow

```text
┌──────────────────────────────────────────────────────────┐
│                   WORKING STORAGE                        │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  ACCOUNT-DB (3 accounts, INDEXED BY C-IDX)               │
│  ├─ DB-ACCT-NUM (5 digits)                               │
│  ├─ DB-PIN (4 digits)                                    │
│  ├─ DB-BALANCE (7 digits + 2 decimals)                   │
│  └─ DB-NAME (20 characters)                              │
│                                                          │
│  SESSION-STATE                                           │
│  ├─ CURRENT-USER-IDX (4 digits)                          │
│  ├─ FAIL-COUNT (failed logins in a row)                  │
│  ├─ IS-LOGGED-IN (Y/N flag)                              │
│  └─ SHUTDOWN-FLAG (Y/N flag)                             │
│                                                          │
│  INPUT VARIABLES                                         │
│  ├─ RAW-STRING (20 characters)                           │
│  ├─ INPUT-ACCT (5 digits)                                │
│  ├─ INPUT-PIN (4 digits)                                 │
│  ├─ INPUT-AMOUNT (7 digits + 2 decimals)                 │
│  ├─ MENU-CHOICE (1 character)                            │
│  └─ AMOUNT-FLAG (Y/N flag, set by READ-AMOUNT)           │
│                                                          │
│  DISPLAY-MONEY ($$,$$$,$$9.99, up to $9,999,999.99)      │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

## State Machine

| From | Event | To |
|------|-------|----|
| STARTUP | INIT-DB done | IDLE |
| IDLE | input exactly `9` | SHUTDOWN |
| IDLE | any other input | LOGIN |
| LOGIN | account not exactly 5 digits, or PIN not exactly 4 digits | IDLE |
| LOGIN | account and PIN match | MENU (failure count reset to 0) |
| LOGIN | no match, 1st or 2nd failure in a row | IDLE |
| LOGIN | no match, 3rd failure in a row | SHUTDOWN (`ATM LOCKED`) |
| MENU | 1, 2, 3 or any other key | MENU |
| MENU | 4 (logout, session cleared) | IDLE |
| SHUTDOWN | - | `SYSTEM POWERING DOWN`, STOP RUN |

## Module Dependencies

```text
MAIN-LOGIC
├── INIT-DB
├── DISPLAY-IDLE-SCREEN
├── LOGIN-SCREEN
│   └── AUTHENTICATE-USER (SEARCH CUSTOMER-ENTRY)
├── MAIN-MENU
│   ├── SHOW-BALANCE
│   ├── DEPOSIT-FUNDS
│   │   ├── READ-AMOUNT
│   │   └── SHOW-BALANCE
│   ├── WITHDRAW-FUNDS
│   │   ├── READ-AMOUNT
│   │   └── SHOW-BALANCE
│   └── LOGOUT-USER
└── System Termination
```

## Transaction Processing

```text
User Input
    │
    ▼
READ-AMOUNT
    │
    ├─ Numeric Check   (TEST-NUMVAL)
    ├─ Size Check      (fits 7 digits + 2 decimals)
    └─ Range Check     (> 0, no 3rd decimal, not negative)
    │
    ▼
Process Transaction
    │
    ├─ Deposit:  ADD, refused if the balance would pass $9,999,999.99
    └─ Withdraw: refused if the amount is more than the balance
    │
    ▼
Format Output
    │
    ├─ Currency Format (DISPLAY-MONEY)
    └─ Display Result
    │
    ▼
Return to Menu
```
