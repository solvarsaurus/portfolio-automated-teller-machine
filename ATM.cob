       IDENTIFICATION DIVISION.
       PROGRAM-ID. CAT-BANK-ATM.
       AUTHOR. ANDY - SOLVARSAURUS GITHUB.

       DATA DIVISION.
       WORKING-STORAGE SECTION.

       *> ---------------------------------------------------
       *> SIMULATED DATABASE (TABLE OF ACCOUNTS)
       *> ---------------------------------------------------
       01  ACCOUNT-DB.
           05  CUSTOMER-ENTRY OCCURS 3 TIMES INDEXED BY C-IDX.
               10  DB-ACCT-NUM     PIC 9(5).
               10  DB-PIN          PIC 9(4).
               10  DB-BALANCE      PIC 9(7)V99.
               10  DB-NAME         PIC X(20).

       *> ---------------------------------------------------
       *> SESSION STATE
       *> ---------------------------------------------------
       01  SESSION-STATE.
           05  CURRENT-USER-IDX   PIC 9(4).
           05  FAIL-COUNT         PIC 9(1) VALUE 0.
           05  IS-LOGGED-IN       PIC X(1) VALUE 'N'.
               88  LOGGED-IN       VALUE 'Y'.
               88  LOGGED-OUT      VALUE 'N'.
           05  SHUTDOWN-FLAG      PIC X(1) VALUE 'N'.
               88  SYSTEM-SHUTDOWN VALUE 'Y'.

       *> ---------------------------------------------------
       *> INPUT VARIABLES (ROBUST)
       *> ---------------------------------------------------
       01  RAW-INPUT.
           05  RAW-STRING         PIC X(20).
       
       01  PARSED-INPUTS.
           05  INPUT-ACCT         PIC 9(5).
           05  INPUT-PIN          PIC 9(4).
           05  INPUT-AMOUNT       PIC 9(7)V99.
           05  MENU-CHOICE        PIC X(1).
           05  AMOUNT-FLAG        PIC X(1).
               88  AMOUNT-OK       VALUE 'Y'.
               88  AMOUNT-BAD      VALUE 'N'.

       *> ---------------------------------------------------
       *> FORMATTING VARIABLES
       *> ---------------------------------------------------
       01  DISPLAY-MONEY          PIC $$,$$$,$$9.99.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM INIT-DB.

           *> THE MAIN SYSTEM LOOP
           PERFORM UNTIL SYSTEM-SHUTDOWN
               PERFORM DISPLAY-IDLE-SCREEN
               
               IF NOT SYSTEM-SHUTDOWN
                   SET LOGGED-OUT TO TRUE
                   PERFORM LOGIN-SCREEN
                   
                   *> IF LOGIN SUCCESSFUL, SHOW MENU
                   IF LOGGED-IN
                       PERFORM UNTIL LOGGED-OUT OR SYSTEM-SHUTDOWN
                           PERFORM MAIN-MENU
                       END-PERFORM
                   END-IF
               END-IF
           END-PERFORM.

           DISPLAY " "
           DISPLAY "SYSTEM POWERING DOWN. SECURE."
           STOP RUN.

       *> ---------------------------------------------------
       *> DATABASE INITIALIZATION (MOCK DATA)
       *> ---------------------------------------------------
       INIT-DB.
           *> USER 1: MR. WHISKERS
           MOVE 12345 TO DB-ACCT-NUM(1)
           MOVE 1111  TO DB-PIN(1)
           MOVE 1000.50 TO DB-BALANCE(1)
           MOVE "MR. WHISKERS" TO DB-NAME(1).

           *> USER 2: DOC BROWN
           MOVE 88888 TO DB-ACCT-NUM(2)
           MOVE 1985  TO DB-PIN(2)
           MOVE 5000000.00 TO DB-BALANCE(2)
           MOVE "DR. E. BROWN" TO DB-NAME(2).

           *> USER 3: MCFLY
           MOVE 54321 TO DB-ACCT-NUM(3)
           MOVE 0000  TO DB-PIN(3)
           MOVE 10.00 TO DB-BALANCE(3)
           MOVE "MARTY MCFLY" TO DB-NAME(3).

       *> ---------------------------------------------------
       *> LOGIN LOGIC
       *> ---------------------------------------------------
       LOGIN-SCREEN.
           DISPLAY " "
           DISPLAY "PLEASE ENTER ACCOUNT NUMBER (5 DIGITS): " 
               WITH NO ADVANCING.
           ACCEPT RAW-STRING.

           IF RAW-STRING(1:5) IS NUMERIC AND RAW-STRING(6:) = SPACES
               MOVE RAW-STRING(1:5) TO INPUT-ACCT
               DISPLAY "PLEASE ENTER PIN (4 DIGITS): "
                   WITH NO ADVANCING
               ACCEPT RAW-STRING

               IF RAW-STRING(1:4) IS NUMERIC AND RAW-STRING(5:) = SPACES
                   MOVE RAW-STRING(1:4) TO INPUT-PIN
                   PERFORM AUTHENTICATE-USER
               ELSE
                   DISPLAY "INVALID PIN FORMAT."
               END-IF
           ELSE
               DISPLAY "INVALID ACCOUNT FORMAT."
           END-IF.

       *> 3 FAILED LOGINS IN A ROW LOCK THE ATM UNTIL IT IS RESTARTED.
       AUTHENTICATE-USER.
           SET C-IDX TO 1
           SEARCH CUSTOMER-ENTRY
               AT END
                   DISPLAY " "
                   DISPLAY "ERROR: INVALID CREDENTIALS. DISPERSING SECURITY CATS."
                   ADD 1 TO FAIL-COUNT
                   IF FAIL-COUNT >= 3
                       DISPLAY "TOO MANY FAILED LOGINS. ATM LOCKED. CALL THE OPERATOR."
                       SET SYSTEM-SHUTDOWN TO TRUE
                   END-IF
               WHEN DB-ACCT-NUM(C-IDX) = INPUT-ACCT
                AND DB-PIN(C-IDX) = INPUT-PIN
                   SET CURRENT-USER-IDX TO C-IDX
                   SET LOGGED-IN TO TRUE
                   MOVE 0 TO FAIL-COUNT
                   DISPLAY " "
                   DISPLAY "ACCESS GRANTED. WELCOME, " DB-NAME(C-IDX)
           END-SEARCH.

       *> ---------------------------------------------------
       *> MENU & TRANSACTIONS
       *> ---------------------------------------------------
       MAIN-MENU.
           DISPLAY " "
           DISPLAY "==================================="
           DISPLAY "       CAT BANK OPERATIONS"
           DISPLAY "==================================="
           DISPLAY " 1. BALANCE INQUIRY"
           DISPLAY " 2. DEPOSIT FUNDS"
           DISPLAY " 3. WITHDRAW FUNDS"
           DISPLAY " 4. LOGOUT / EJECT CARD"
           DISPLAY "==================================="
           DISPLAY "SELECT OPTION: " WITH NO ADVANCING.
           
           ACCEPT MENU-CHOICE.

           EVALUATE MENU-CHOICE
               WHEN '1' PERFORM SHOW-BALANCE
               WHEN '2' PERFORM DEPOSIT-FUNDS
               WHEN '3' PERFORM WITHDRAW-FUNDS
               WHEN '4' PERFORM LOGOUT-USER
               WHEN OTHER DISPLAY "INVALID SELECTION."
           END-EVALUATE.

       SHOW-BALANCE.
           MOVE DB-BALANCE(CURRENT-USER-IDX) TO DISPLAY-MONEY.
           DISPLAY " "
           DISPLAY "CURRENT BALANCE: " DISPLAY-MONEY.
           DISPLAY " ".

       *> ACCEPTS "100", "100.5", "100.00". REFUSES ZERO, NEGATIVE,
       *> NON-NUMERIC, MORE THAN 2 DECIMALS AND MORE THAN 7 DIGITS.
       *> A NEGATIVE OR A 3RD DECIMAL IS LOST IN INPUT-AMOUNT,
       *> SO THE STORED VALUE NO LONGER EQUALS THE TYPED ONE.
       READ-AMOUNT.
           ACCEPT RAW-STRING
           SET AMOUNT-BAD TO TRUE
           IF FUNCTION TEST-NUMVAL(RAW-STRING) = 0
               COMPUTE INPUT-AMOUNT = FUNCTION NUMVAL(RAW-STRING)
                   NOT ON SIZE ERROR
                       IF INPUT-AMOUNT > 0 AND
                          INPUT-AMOUNT = FUNCTION NUMVAL(RAW-STRING)
                           SET AMOUNT-OK TO TRUE
                       END-IF
               END-COMPUTE
           END-IF
           IF AMOUNT-BAD
               DISPLAY "INVALID AMOUNT."
           END-IF.

       DEPOSIT-FUNDS.
           DISPLAY "ENTER DEPOSIT AMOUNT: " WITH NO ADVANCING
           PERFORM READ-AMOUNT
           IF AMOUNT-OK
               ADD INPUT-AMOUNT TO DB-BALANCE(CURRENT-USER-IDX)
                   ON SIZE ERROR
                       DISPLAY "AMOUNT EXCEEDS ACCOUNT LIMIT."
                   NOT ON SIZE ERROR
                       DISPLAY "DEPOSIT SUCCESSFUL."
                       PERFORM SHOW-BALANCE
               END-ADD
           END-IF.

       WITHDRAW-FUNDS.
           DISPLAY "ENTER WITHDRAWAL AMOUNT: " WITH NO ADVANCING
           PERFORM READ-AMOUNT
           IF AMOUNT-OK
               IF INPUT-AMOUNT > DB-BALANCE(CURRENT-USER-IDX)
                   DISPLAY "INSUFFICIENT FUNDS (NOT ENOUGH TREATS)."
               ELSE
                   SUBTRACT INPUT-AMOUNT FROM DB-BALANCE(CURRENT-USER-IDX)
                   DISPLAY "CASH BEING COUNTED...PLEASE WAIT"
                   PERFORM SHOW-BALANCE
               END-IF
           END-IF.

       LOGOUT-USER.
           SET LOGGED-OUT TO TRUE
           MOVE 0 TO CURRENT-USER-IDX
           INITIALIZE RAW-INPUT PARSED-INPUTS.
           DISPLAY "CARD EJECTED. THANK YOU FOR CHOOSING CAT BANK.".

       *> ---------------------------------------------------
       *> VISUALS
       *> ---------------------------------------------------
       DISPLAY-IDLE-SCREEN.
           DISPLAY " ".
           DISPLAY " ".
           DISPLAY "  ██████╗  █████╗ ████████╗    ██████╗  █████╗ ███╗   ██╗██╗  ██╗".
           DISPLAY " ██╔════╝ ██╔══██╗╚══██╔══╝    ██╔══██╗██╔══██╗████╗  ██║██║ ██╔╝".
           DISPLAY " ██║      ███████║   ██║       ██████╔╝███████║██╔██╗ ██║█████╔╝ ".
           DISPLAY " ██║      ██╔══██║   ██║       ██╔══██╗██╔══██║██║╚██╗██║██╔═██╗ ".
           DISPLAY " ╚██████╗ ██║  ██║   ██║       ██████╔╝██║  ██║██║ ╚████║██║  ██╗".
           DISPLAY "  ╚═════╝ ╚═╝  ╚═╝   ╚═╝       ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝  ╚═╝".
           DISPLAY " ".
           DISPLAY "               WELCOME TO THE CAT BANK ATM".
           DISPLAY "            PLEASE INSERT CARD TO BEGIN...".
           DISPLAY " ".
           DISPLAY "             [ PRESS ENTER TO START ]".
           DISPLAY "             [ PRESS 9 TO SHUTDOWN ]".
           ACCEPT RAW-STRING.
           IF RAW-STRING = "9"
               SET SYSTEM-SHUTDOWN TO TRUE
           END-IF.
