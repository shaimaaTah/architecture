# ENCS4370 Project #1 | Maximum Clique Detection (All Maximum Cliques)
# Student: Shaimaa Dar Taha (ID: 1222440)
# Description: This program finds ALL maximum cliques in an undirected graph
#              represented as an adjacency matrix. Uses brute-force algorithm
#              to check all possible vertex subsets (2^N combinations).
# Output: Console display + output.txt file with clique information
# Algorithm: Two-pass brute force - O(2^N × N^2) time complexity
# Limitation: Maximum N=5 vertices due to exponential complexity
############################################################ 

.data  # Data segment - contains all static variables and strings

# User-facing messages for prompts and feedback
msg_prompt: .asciiz "Please enter path of input file: "  # Prompt user for file path
msg_open_ok: .asciiz "File opened successfully.\n"  # Confirmation message
msg_open_fail: .asciiz "Unable to access the file.\n"  # File not found error
msg_read_fail: .asciiz "Error: could not read file.\n"  # I/O error message
msg_fmt_err: .asciiz "Error: invalid adjacency matrix format.\n"  # Format validation error
msg_diag_err: .asciiz "Error: diagonal must be zero (no self-loops).\n"  # Self-loop error
msg_validated: .asciiz "Matrix loaded and validated successfully.\n"  # Success message
msg_is_valid: .asciiz "The adjacency matrix is VALID.\n"  # Validation passed
msg_n_prefix: .asciiz "Detected N = "  # Prefix for printing graph size
msg_result1: .asciiz "\nMaximum clique size: "  # Result header
msg_result2: .asciiz "\nNumber of maximum cliques found: "  # Count of cliques
msg_result3: .asciiz "\nVertices in maximum clique: "  # Vertex list header
msg_clique_prefix: .asciiz "Clique #"  # Prefix for numbering cliques
msg_colon: .asciiz ": "  # Separator between clique number and vertices
msg_no_clique: .asciiz "No cliques detected in the graph.\n"  # No clique found message
newline: .asciiz "\n"  # Newline character for formatting
output_path: .asciiz "output.txt"  # Output file path (hardcoded)

# Data buffers for storing input and intermediate results
.align 2  # Align to word boundary (address divisible by 4) for efficient memory access
inbuf: .space 256  # Buffer for user input file path (255 chars + null terminator)
filebuf: .space 1024  # Buffer for raw file contents (max 1KB)
tokens: .space 200  # Array of parsed integers from file (50 integers × 4 bytes)
matrix: .space 100  # Adjacency matrix storage (5×5 max = 25 integers × 4 bytes)
n_size: .word 0  # Number of vertices in graph (N)
max_cliques: .space 128  # Array of clique bitmasks (32 cliques × 4 bytes each)
clique_count: .word 0  # Counter for number of maximum cliques found
.align 2  # Re-align for next word-sized data
one_char: .space 4  # Single character buffer for file I/O operations
output_buffer: .space 512  # Reserved buffer (currently unused in this version)

.text  # Code segment - contains all executable instructions
.globl main  # Make main function globally visible (entry point)

############################################################ 
# MAIN PROGRAM
# Purpose: Entry point and main control flow
# Flow: Input  Read  Parse  Validate  Find Cliques  Output
############################################################ 
main: 
    # Prompt for input file
    li $v0, 4  # Load syscall code 4 (print string)
    la $a0, msg_prompt  # Load address of prompt message
    syscall  # Execute syscall to print prompt

    # Read file path from user
    li $v0, 8  # Load syscall code 8 (read string)
    la $a0, inbuf  # Load address of input buffer
    li $a1, 256  # Set max characters to read (buffer size)
    syscall  # Execute syscall - stores path in inbuf

    # Remove newline character from user input
    la $t0, inbuf  # Load address of input buffer into $t0 (pointer)
clean_nl:  # Label: loop to find and remove newline
    lb $t1, 0($t0)  # Load byte at current position
    beq $t1, $zero, open_file  # If null terminator found, done cleaning
    li $t2, 10  # Load ASCII code for newline (LF)
    beq $t1, $t2, set_null  # If newline found, replace with null
    addi $t0, $t0, 1  # Advance pointer to next character
    j clean_nl  # Continue loop
set_null:  # Label: replace newline with null terminator
    sb $zero, 0($t0)  # Store null byte at current position

    # Open input file for reading
open_file:  # Label: file opening section
    li $v0, 13  # Load syscall code 13 (open file)
    la $a0, inbuf  # Load address of file path string
    li $a1, 0  # Set flags: 0 = read-only mode
    li $a2, 0  # Set mode (unused for read operations)
    syscall  # Execute syscall - returns file descriptor in $v0
    bltz $v0, open_error  # If $v0 < 0, file open failed - branch to error handler
    move $s0, $v0  # Save file descriptor in $s0 (saved register)

    li $v0, 4  # Load syscall code 4 (print string)
    la $a0, msg_open_ok  # Load address of success message
    syscall  # Execute syscall to print confirmation

    # Read file contents into buffer
    li $v0, 14  # Load syscall code 14 (read from file)
    move $a0, $s0  # Move file descriptor to $a0 (argument)
    la $a1, filebuf  # Load address of file content buffer
    li $a2, 1024  # Set max bytes to read (buffer capacity)
    syscall  # Execute syscall - returns bytes read in $v0
    blez $v0, read_error  # If $v0 <= 0, read failed - branch to error handler
    move $s1, $v0  # Save number of bytes read in $s1

    # Null-terminate the file buffer
    la $t0, filebuf  # Load base address of file buffer
    add $t0, $t0, $s1  # Add bytes read to get end position
    sb $zero, 0($t0)  # Store null terminator at end of content

    # Close input file
    li $v0, 16  # Load syscall code 16 (close file)
    move $a0, $s0  # Move file descriptor to $a0
    syscall  # Execute syscall to close file

    # Process and validate matrix - sequential pipeline
    jal tokenize_buffer  # Call function to parse integers from text
    jal tokens_to_matrix_N  # Call function to detect format and build matrix
    jal force_zero_diagonal  # Call function to ensure no self-loops
    jal validate_matrix_N  # Call function to check binary values
    jal symmetrize_matrix  # Call function to make graph undirected

    # Print validation confirmation to console
    li $v0, 4  # Load syscall code 4 (print string)
    la $a0, msg_validated  # Load address of validation message
    syscall  # Execute syscall

    li $v0, 4  # Load syscall code 4
    la $a0, msg_n_prefix  # Load "Detected N = " message
    syscall  # Execute syscall

    lw $a0, n_size  # Load N (number of vertices) into $a0
    li $v0, 1  # Load syscall code 1 (print integer)
    syscall  # Execute syscall to print N

    li $v0, 4  # Load syscall code 4
    la $a0, newline  # Load newline character
    syscall  # Execute syscall to print newline

    li $v0, 4  # Load syscall code 4
    la $a0, msg_is_valid  # Load "Matrix is VALID" message
    syscall  # Execute syscall

    # Find all maximum cliques
    jal find_all_max_cliques  # Call main algorithm function

    # Exit program normally
    li $v0, 10  # Load syscall code 10 (exit program)
    syscall  # Execute syscall - terminates program

############################################################ 
# ERROR HANDLERS
# Purpose: Print error messages and exit program
# Note: No cleanup needed - OS reclaims resources on exit
############################################################ 
open_error:  # Label: handle file open failure
    li $v0, 4  # Load syscall code 4 (print string)
    la $a0, msg_open_fail  # Load address of error message
    syscall  # Execute syscall to print error
    li $v0, 10  # Load syscall code 10 (exit program)
    syscall  # Execute syscall - terminates with error

read_error:  # Label: handle file read failure
    li $v0, 4  # Load syscall code 4
    la $a0, msg_read_fail  # Load read error message
    syscall  # Execute syscall
    li $v0, 10  # Load exit syscall
    syscall  # Terminate program

fmt_error:  # Label: handle invalid matrix format
    li $v0, 4  # Load syscall code 4
    la $a0, msg_fmt_err  # Load format error message
    syscall  # Execute syscall
    li $v0, 10  # Load exit syscall
    syscall  # Terminate program

diag_error:  # Label: handle non-zero diagonal (self-loop)
    li $v0, 4  # Load syscall code 4
    la $a0, msg_diag_err  # Load diagonal error message
    syscall  # Execute syscall
    li $v0, 10  # Load exit syscall
    syscall  # Terminate program

############################################################ 
# TOKENIZE_BUFFER
# Purpose: Parse integers from text buffer into tokens array
# Algorithm: State machine with two states (in_number, not_in_number)
# Input: filebuf containing text
# Output: tokens array filled with integers, $s2 contains token count
# Registers modified: $t0-$t7 (temporaries)
# Registers preserved: $s2 (returns token count)
############################################################ 
tokenize_buffer:  # Function entry point
    la $t0, filebuf  # Load address of file buffer (source pointer)
    la $t5, tokens  # Load address of tokens array (destination pointer)
    li $t6, 0  # Initialize token count to 0
    li $t2, 0  # Initialize in_number flag to 0 (false)
    move $a0, $s2      
    li $v0, 1           
    syscall

    li $v0, 11          
    li $a0, 10         
    syscall
tok_loop:  # Main tokenization loop
    lb $t1, 0($t0)  # Load byte from current buffer position
    beq $t1, $zero, tok_end  # If null terminator, end of input - exit loop

    # Check for separator characters (space, tab, LF, CR)
    li $t7, 32  # Load ASCII code for space
    beq $t1, $t7, tok_sep  # If space found, handle separator
    li $t7, 9  # Load ASCII code for tab
    beq $t1, $t7, tok_sep  # If tab found, handle separator
    li $t7, 10  # Load ASCII code for line feed (LF)
    beq $t1, $t7, tok_sep  # If LF found, handle separator
    li $t7, 13  # Load ASCII code for carriage return (CR)
    beq $t1, $t7, tok_sep  # If CR found, handle separator

    # Check if character is a digit ('0' to '9')
    li $t7, '0'  # Load ASCII code for '0' (48)
    blt $t1, $t7, tok_next  # If char < '0', not a digit - skip
    li $t7, '9'  # Load ASCII code for '9' (57)
    bgt $t1, $t7, tok_next  # If char > '9', not a digit - skip

    # Process digit character
    beq $t2, $zero, tok_start  # If not in number, start new number
    addi $t1, $t1, -48  # Convert ASCII to digit (subtract '0')
    mul $t3, $t3, 10  # Multiply accumulated value by 10 (shift left decimal)
    add $t3, $t3, $t1  # Add new digit to accumulated value
    j tok_adv  # Jump to advance pointer

tok_start:  # Start accumulating new number
    li $t2, 1  # Set in_number flag to 1 (true)
    addi $t1, $t1, -48  # Convert ASCII digit to integer
    move $t3, $t1  # Initialize accumulated value with first digit
    j tok_adv  # Jump to advance pointer

tok_sep:  # Handle separator - end current number if in one
    beq $t2, $zero, tok_adv  # If not in number, just advance pointer
    sw $t3, 0($t5)  # Store accumulated number in tokens array
    addi $t5, $t5, 4  # Advance tokens pointer by 4 bytes (word size)
    addi $t6, $t6, 1  # Increment token count
    li $t2, 0  # Reset in_number flag to 0 (false)
    j tok_adv  # Jump to advance pointer

tok_next:  # Skip non-digit, non-separator characters
    j tok_adv  # Jump to advance pointer

tok_adv:  # Advance to next character in buffer
    addi $t0, $t0, 1  # Increment buffer pointer by 1 byte
    j tok_loop  # Continue main loop

tok_end:  # End of tokenization - save final number if exists
    beq $t2, $zero, tok_done  # If not in number, skip final save
    sw $t3, 0($t5)  # Store last accumulated number
    addi $t6, $t6, 1  # Increment token count for last number

tok_done:  # Tokenization complete
    move $s2, $t6  # Move token count to $s2 (return value)
    jr $ra  # Return to caller

############################################################ 
# TOKENS_TO_MATRIX_N  (FIXED VERSION)
# Purpose: Detect matrix format and convert tokens to adjacency matrix
# Supports 3 formats: Plain (N²), Header+Labels (N²+2N), Corner (1+N²+2N)
# FIXES:
#   - Removes any tokens > 1 for plain mode
#   - Ignores CR/LF/BOM or any non-digit artifacts from Windows files
############################################################ 

tokens_to_matrix_N:
    move $t9, $s2          # token count
    la   $t6, tokens       # pointer to tokens

    # Reject if token count = 1 (invalid)
    li $t0, 1
    beq $t9, $t0, fmt_error

    # Try N = 1 ? 5
    li $t0, 1

ttn_try:
    bgt $t0, 5, fmt_error   # None matched ? invalid format

    mul $t1, $t0, $t0       # N²
    mul $t2, $t0, $t0
    sll $t3, $t0, 1         # 2N
    add $t4, $t2, $t3       # N² + 2N
    addi $t5, $t4, 1        # 1 + N² + 2N

    beq $t9, $t1, ttn_plain
    beq $t9, $t4, ttn_hl
    beq $t9, $t5, ttn_corner

    addi $t0, $t0, 1
    j ttn_try

############################################################
# CASE 1 — PLAIN FORMAT (N×N)
############################################################
ttn_plain:
    # Save N
    la $t7, n_size
    sw $t0, 0($t7)

    # Validate all tokens are 0 or 1
    la $t6, tokens
    li $t1, 0
    mul $t3, $t0, $t0    # expected count = N²

validate_plain_tokens:
    beq $t1, $t3, vp_done

    lw $t2, 0($t6)

    # FIX: reject any garbage token (?0,1)
    bltz $t2, fmt_error
    bgt $t2, 1, fmt_error

    addi $t6, $t6, 4
    addi $t1, $t1, 1
    j validate_plain_tokens

vp_done:
    # Copy clean tokens to matrix
    la $t6, tokens
    la $t8, matrix
    li $t1, 0

tp_copy:
    beq $t1, $t3, ttn_done
    lw $t2, 0($t6)
    sw $t2, 0($t8)
    addi $t6, $t6, 4
    addi $t8, $t8, 4
    addi $t1, $t1, 1
    j tp_copy

############################################################
# HEADER FORMAT
############################################################
ttn_hl:
    la $t7, n_size
    sw $t0, 0($t7)

    la $t6, tokens
    la $t8, matrix
    li $t1, 0

th_head:
    beq $t1, $t0, th_rows
    lw $t2, 0($t6)
    bne $t2, $t1, fmt_error
    addi $t6, $t6, 4
    addi $t1, $t1, 1
    j th_head

th_rows:
    li $t1, 0

th_rowloop:
    beq $t1, $t0, ttn_done
    lw $t2, 0($t6)
    bne $t2, $t1, fmt_error
    addi $t6, $t6, 4
    li $t3, 0

th_copy:
    beq $t3, $t0, th_rownext
    lw $t4, 0($t6)
    sw $t4, 0($t8)
    addi $t6, $t6, 4
    addi $t8, $t8, 4
    addi $t3, $t3, 1
    j th_copy

th_rownext:
    addi $t1, $t1, 1
    j th_rowloop

############################################################
# CORNER FORMAT
############################################################
ttn_corner:
    la $t7, n_size
    sw $t0, 0($t7)

    la $t6, tokens
    addi $t6, $t6, 4   # Skip corner

    sll $t8, $t0, 2
    add $t6, $t6, $t8  # Skip header row

    la $t8, matrix
    li $t1, 0

tc_rows:
    beq $t1, $t0, ttn_done
    lw $t2, 0($t6)
    bne $t2, $t1, fmt_error
    addi $t6, $t6, 4
    li $t3, 0

tc_copy:
    beq $t3, $t0, tc_next
    lw $t4, 0($t6)
    sw $t4, 0($t8)
    addi $t6, $t6, 4
    addi $t8, $t8, 4
    addi $t3, $t3, 1
    j tc_copy

tc_next:
    addi $t1, $t1, 1
    j tc_rows

############################################################
ttn_done:
    jr $ra

############################################################ 
# FORCE_ZERO_DIAGONAL
# Purpose: Set all diagonal elements to 0 (no self-loops)
# Algorithm: For i = 0 to N-1, set matrix[i][i] = 0
# Graph theory: Vertices cannot connect to themselves
# Formula: diagonal index = i×N + i, byte offset = (i×N + i)×4
############################################################ 
force_zero_diagonal:  # Function entry point
    lw $t8, n_size  # Load N (number of vertices)
    la $t0, matrix  # Load base address of matrix
    li $t1, 0  # Initialize loop counter i = 0

fzd_loop:  # Loop through diagonal elements
    beq $t1, $t8, fzd_done  # If i = N, done
    mul $t2, $t1, $t8  # Calculate i×N (row offset)
    add $t2, $t2, $t1  # Add i (column offset) = i×N + i
    sll $t2, $t2, 2  # Multiply by 4 (word size) for byte offset
    add $t3, $t0, $t2  # Calculate absolute address
    sw $zero, 0($t3)  # Store 0 at matrix[i][i]
    addi $t1, $t1, 1  # Increment i
    j fzd_loop  # Continue loop

fzd_done:  # All diagonal elements set to 0
    jr $ra  # Return to caller

############################################################ 
# VALIDATE_MATRIX_N
# Purpose: Ensure all matrix values are binary (0 or 1) and diagonal is 0
# Checks: value >= 0, value <= 1, diagonal = 0
# Exits with error if any validation fails
############################################################ 
validate_matrix_N:  # Function entry point
    lw $t8, n_size  # Load N
    beqz $t8, fmt_error  # If N = 0, invalid - error
    la $t0, matrix  # Load matrix base address
    li $t1, 0  # Initialize row counter i = 0

vm_outer:  # Outer loop (rows)
    beq $t1, $t8, vm_ok  # If i = N, all validated - success
    li $t2, 0  # Initialize column counter j = 0

vm_inner:  # Inner loop (columns)
    beq $t2, $t8, vm_next_row  # If j = N, next row
    mul $t3, $t1, $t8  # Calculate i×N
    add $t3, $t3, $t2  # Add j = i×N + j (linear index)
    sll $t3, $t3, 2  # Multiply by 4 for byte offset
    add $t4, $t0, $t3  # Calculate address
    lw $t5, 0($t4)  # Load matrix[i][j]
    bltz $t5, fmt_error  # If value < 0, error
    bgt $t5, 1, fmt_error  # If value > 1, error
    bne $t1, $t2, vm_next_col  # If not diagonal, skip diagonal check
    bnez $t5, diag_error  # If diagonal ? 0, error

vm_next_col:  # Move to next column
    addi $t2, $t2, 1  # Increment j
    j vm_inner  # Continue inner loop

vm_next_row:  # Move to next row
    addi $t1, $t1, 1  # Increment i
    j vm_outer  # Continue outer loop

vm_ok:  # Validation passed
    jr $ra  # Return to caller

############################################################ 
# SYMMETRIZE_MATRIX
# Purpose: Make matrix symmetric (undirected graph)
# Algorithm: For i < j, set matrix[i][j] = matrix[j][i] = OR(both values)
# Reason: Undirected edge means if i?j exists, then j?i must exist
# Optimization: Only check upper triangle (i < j) since symmetric
############################################################ 
symmetrize_matrix:  # Function entry point
    lw $t8, n_size  # Load N
    la $t0, matrix  # Load matrix base address
    li $t1, 0  # Initialize outer loop counter i = 0

sym_i:  # Outer loop (rows)
    bge $t1, $t8, sym_done  # If i >= N, done
    addi $t2, $t1, 1  # Initialize inner loop j = i+1 (upper triangle)

sym_j:  # Inner loop (columns, only j > i)
    bge $t2, $t8, sym_next_i  # If j >= N, next row
    
    # Get matrix[i][j]
    mul $t3, $t1, $t8  # Calculate i×N
    add $t3, $t3, $t2  # Add j
    sll $t3, $t3, 2  # Convert to byte offset
    add $t4, $t0, $t3  # Calculate address
    lw $t5, 0($t4)  # Load matrix[i][j] into $t5
    
    # Get matrix[j][i]
    mul $t3, $t2, $t8  # Calculate j×N
    add $t3, $t3, $t1  # Add i
    sll $t3, $t3, 2  # Convert to byte offset
    add $t6, $t0, $t3  # Calculate address
    lw $t7, 0($t6)  # Load matrix[j][i] into $t7
    
    # If either is 1, set both to 1 (OR operation)
    or $t9, $t5, $t7  # Compute OR of both values
    sw $t9, 0($t4)  # Store result in matrix[i][j]
    sw $t9, 0($t6)  # Store result in matrix[j][i]
    
    addi $t2, $t2, 1  # Increment j
    j sym_j  # Continue inner loop

sym_next_i:  # Move to next row
    addi $t1, $t1, 1  # Increment i
    j sym_i  # Continue outer loop

sym_done:  # Symmetrization complete
    jr $ra  # Return to caller

############################################################ 
# POPCOUNT
# Purpose: Count number of set bits (1s) in a bitmask
# Algorithm: Shift right, test LSB, accumulate count
# Input: $a0 = bitmask (e.g., 0b1110 = vertices {1,2,3})
# Output: $v0 = number of 1-bits (e.g., 3)
# Use case: Determine clique size from bitmask representation
############################################################ 
popcount:  # Function entry point
    move $t0, $a0  # Copy input bitmask to working register
    li $v0, 0  # Initialize bit count to 0

pc_loop:  # Bit counting loop
    beqz $t0, pc_done  # If all bits processed (value = 0), done
    andi $t1, $t0, 1  # Extract least significant bit (AND with 1)
    addu $v0, $v0, $t1  # Add bit value (0 or 1) to count
    srl $t0, $t0, 1  # Shift right by 1 (process next bit)
    j pc_loop  # Continue loop

pc_done:  # Counting complete
    jr $ra  # Return to caller (result in $v0)

############################################################ 
# FIND_ALL_MAX_CLIQUES
# Purpose: Main algorithm - find ALL maximum cliques using brute force
# Algorithm: Two-pass approach
#   Pass 1: Find maximum clique size by checking all 2^N subsets
#   Pass 2: Collect all cliques that have maximum size
# Time complexity: O(2^N × N^2) where N = number of vertices
# Stack frame: 20 bytes (return address + 4 saved registers)
############################################################ 
find_all_max_cliques:  # Function entry point
    addi $sp, $sp, -20  # Allocate stack frame (5 words × 4 bytes = 20 bytes)
    sw $ra, 0($sp)  # Save return address at offset 0
    sw $s0, 4($sp)  # Save $s0 (will hold max clique size)
    sw $s1, 8($sp)  # Save $s1 (will hold clique storage pointer)
    sw $s2, 12($sp)  # Save $s2 (will hold current subset mask)
    sw $s3, 16($sp)  # Save $s3 (will hold maximum mask value 2^N-1)

    # Initialize clique storage
    sw $zero, clique_count  # Set clique count to 0 (no cliques found yet)

    # Compute 2^N - 1 (represents all possible non-empty subsets)
    lw $t1, n_size  # Load N (number of vertices)
    li $t0, 1  # Load constant 1
    sllv $t3, $t0, $t1  # Shift left by N positions: 1 << N = 2^N
    addi $t3, $t3, -1  # Subtract 1 to get 2^N - 1 (all N bits set)
    move $s3, $t3  # Save maximum mask in $s3

    li $s2, 1  # Initialize current mask to 1 (start with single vertex {0})
    li $s0, 0  # Initialize best clique size to 0

    # PASS 1: Find maximum clique size
    # Iterate through all possible subsets and find largest clique
fc_loop1:  # First pass loop
    bgt $s2, $s3, fc_pass2  # If mask > 2^N-1, all subsets checked - start pass 2
    move $a0, $s2  # Copy current mask to argument register
    jal is_clique  # Call function to check if this subset is a clique
    beqz $v0, fc_next1  # If not a clique (returns 0), skip to next subset

    move $a0, $s2  # Copy mask to argument for popcount
    jal popcount  # Count number of vertices in this clique
    move $t4, $v0  # Save clique size in $t4

    ble $t4, $s0, fc_next1  # If size <= current best, skip (not better)
    move $s0, $t4  # Update best size with new maximum

fc_next1:  # Move to next subset in pass 1
    addi $s2, $s2, 1  # Increment mask to try next subset
    j fc_loop1  # Continue pass 1 loop

fc_pass2:  # Start of pass 2
    # Check if clique size >= 1 (any vertices found)
    li $t0, 1  # Load constant 1
    bge $s0, $t0, fc_valid_clique  # If max size >= 1, we have valid cliques

    # No vertices at all (shouldn't happen with valid input)
    li $v0, 4  # Load syscall code 4 (print string)
    la $a0, msg_no_clique  # Load "no clique" message
    syscall  # Print message to console
    jal write_no_clique_file  # Write message to output file
    j fc_restore  # Skip to cleanup and return

fc_valid_clique:  # Valid cliques found - collect them all
    # PASS 2: Collect all cliques of maximum size
    la $s1, max_cliques  # Load base address of clique storage array
    li $t6, 0  # Initialize clique counter to 0
    li $t5, 1  # Reset mask to 1 (start from beginning again)

fc_loop2:  # Second pass loop
    bgt $t5, $s3, fc_print_all  # If checked all subsets, done collecting
    
    move $a0, $t5  # Copy current mask to argument
    jal is_clique  # Check if this subset is a clique
    beqz $v0, fc_next2  # If not a clique, skip to next

    move $a0, $t5  # Copy mask to argument
    jal popcount  # Count vertices in this clique
    
    # Check if this clique has maximum size
    bne $v0, $s0, fc_next2  # If size ? maximum, skip (not a max clique)
    
    # Store this maximum clique
    sw $t5, 0($s1)  # Store bitmask in clique array
    addi $s1, $s1, 4  # Advance storage pointer by 4 bytes
    addi $t6, $t6, 1  # Increment clique counter

fc_next2:  # Move to next subset in pass 2
    addi $t5, $t5, 1  # Increment mask
    j fc_loop2  # Continue pass 2 loop

fc_print_all:  # All cliques collected - print results
    # Store final count
    sw $t6, clique_count  # Save total number of max cliques found
    
    # Print summary information to console
    li $v0, 4  # Load syscall code 4
    la $a0, msg_result1  # Load "Maximum clique size:" message
    syscall  # Print message

    move $a0, $s0  # Move max size to argument register
    li $v0, 1  # Load syscall code 1 (print integer)
    syscall  # Print clique size

    li $v0, 4  # Load syscall code 4
    la $a0, msg_result2  # Load "Number of maximum cliques found:" message
    syscall  # Print message

    lw $a0, clique_count  # Load clique count
    li $v0, 1  # Load syscall code 1
    syscall  # Print count

    li $v0, 4  # Load syscall code 4
    la $a0, newline  # Load newline character
    syscall  # Print newline

    # Print each clique to console
    jal print_all_cliques  # Call function to print detailed clique list

    # Write to file - ONLY write the first clique
    move $a0, $s0  # Pass clique size as argument
    la $t0, max_cliques  # Load base address of clique array
    lw $a1, 0($t0)  # Load first clique mask as argument
    jal write_single_clique_file  # Write one clique to file

fc_restore:  # Cleanup and return
    lw $ra, 0($sp)  # Restore return address
    lw $s0, 4($sp)  # Restore $s0
    lw $s1, 8($sp)  # Restore $s1
    lw $s2, 12($sp)  # Restore $s2
    lw $s3, 16($sp)  # Restore $s3
    addi $sp, $sp, 20  # Deallocate stack frame
    jr $ra  # Return to caller

############################################################ 
# PRINT_ALL_CLIQUES
# Purpose: Print all stored maximum cliques to console
# Format: "Clique #1: 0 1 2" (one per line)
# Input: max_cliques array, clique_count variable
# Stack frame: 16 bytes (return address + 3 saved registers)
############################################################ 
print_all_cliques:  # Function entry point
    addi $sp, $sp, -16  # Allocate stack frame (4 words)
    sw $ra, 0($sp)  # Save return address
    sw $s0, 4($sp)  # Save $s0 (remaining count)
    sw $s1, 8($sp)  # Save $s1 (clique array pointer)
    sw $s2, 12($sp)  # Save $s2 (display number)

    lw $s0, clique_count  # Load total number of cliques
    la $s1, max_cliques  # Load base address of clique array
    li $s2, 1  # Initialize display number to 1 (for "Clique #1")

pac_loop:  # Main printing loop
    blez $s0, pac_done  # If no cliques remaining, done

    # Print "Clique #X: "
    li $v0, 4  # Load syscall code 4
    la $a0, msg_clique_prefix  # Load "Clique #" string
    syscall  # Print prefix

    move $a0, $s2  # Move clique number to argument
    li $v0, 1  # Load syscall code 1 (print integer)
    syscall  # Print clique number

    li $v0, 4  # Load syscall code 4
    la $a0, msg_colon  # Load ": " string
    syscall  # Print separator

    # Print vertices in this clique
    lw $a0, 0($s1)  # Load clique bitmask from array
    jal print_vertices  # Call function to print vertex list

    # Next clique
    addi $s1, $s1, 4  # Advance to next clique in array
    addi $s2, $s2, 1  # Increment display number
    addi $s0, $s0, -1  # Decrement remaining count
    j pac_loop  # Continue loop

pac_done:  # All cliques printed
    lw $ra, 0($sp)  # Restore return address
    lw $s0, 4($sp)  # Restore $s0
    lw $s1, 8($sp)  # Restore $s1
    lw $s2, 12($sp)  # Restore $s2
    addi $sp, $sp, 16  # Deallocate stack frame
    jr $ra  # Return to caller

############################################################ 
# IS_CLIQUE
# Purpose: Check if a subset of vertices forms a valid clique
# Algorithm: For all pairs (i,j) in subset, verify edge exists
# Input: $a0 = bitmask representing vertex subset
# Output: $v0 = 1 if clique, 0 if not
# Definition: Clique = all vertices pairwise connected
# Stack frame: 32 bytes (return address + 7 saved registers)
############################################################ 
is_clique:  # Function entry point
    addi $sp, $sp, -32  # Allocate stack frame (8 words)
    sw $ra, 0($sp)  # Save return address
    sw $s0, 4($sp)  # Save $s0 (outer loop index i)
    sw $s1, 8($sp)  # Save $s1 (inner loop index j)
    sw $s2, 12($sp)  # Save $s2 (input bitmask)
    sw $s3, 16($sp)  # Save $s3 (N - number of vertices)
    sw $s4, 20($sp)  # Save $s4 (matrix base address)
    sw $s5, 24($sp)  # Save $s5 (unused but preserved)
    sw $s6, 28($sp)  # Save $s6 (unused but preserved)

    move $s2, $a0  # Copy bitmask to saved register
    lw $s3, n_size  # Load N
    la $s4, matrix  # Load matrix base address

    li $s0, 0  # Initialize outer loop counter i = 0

ic_outer:  # Outer loop - iterate through all vertices
    bge $s0, $s3, ic_true  # If i >= N, checked all pairs - is a clique
    li $t0, 1  # Load constant 1
    sllv $t0, $t0, $s0  # Shift to bit position i (create mask 1 << i)
    and $t1, $s2, $t0  # Test if vertex i is in subset
    beqz $t1, ic_next_i  # If bit not set, vertex not in subset - skip

    addi $s1, $s0, 1  # Initialize inner loop j = i+1 (avoid duplicate checks)

ic_inner:  # Inner loop - check all higher vertices
    bge $s1, $s3, ic_next_i  # If j >= N, checked all pairs for this i
    li $t0, 1  # Load constant 1
    sllv $t0, $t0, $s1  # Shift to bit position j (create mask 1 << j)
    and $t1, $s2, $t0  # Test if vertex j is in subset
    beqz $t1, ic_next_j  # If bit not set, vertex not in subset - skip

    # Both vertices i and j are in subset - check if edge exists
    mul $t2, $s0, $s3  # Calculate i×N (row offset)
    add $t2, $t2, $s1  # Add j (column offset) = i×N + j
    sll $t2, $t2, 2  # Convert to byte offset (×4)
    add $t2, $s4, $t2  # Add matrix base address
    lw $t3, 0($t2)  # Load matrix[i][j]
    beqz $t3, ic_fail  # If matrix[i][j] = 0, no edge - NOT a clique

ic_next_j:  # Move to next vertex in inner loop
    addi $s1, $s1, 1  # Increment j
    j ic_inner  # Continue inner loop

ic_next_i:  # Move to next vertex in outer loop
    addi $s0, $s0, 1  # Increment i
    j ic_outer  # Continue outer loop

ic_fail:  # Found missing edge - not a clique
    move $v0, $zero  # Set return value to 0 (false)
    j ic_end  # Jump to cleanup

ic_true:  # All pairs connected - is a clique
    li $v0, 1  # Set return value to 1 (true)

ic_end:  # Cleanup and return
    lw $ra, 0($sp)  # Restore return address
    lw $s0, 4($sp)  # Restore $s0
    lw $s1, 8($sp)  # Restore $s1
    lw $s2, 12($sp)  # Restore $s2
    lw $s3, 16($sp)  # Restore $s3
    lw $s4, 20($sp)  # Restore $s4
    lw $s5, 24($sp)  # Restore $s5
    lw $s6, 28($sp)  # Restore $s6
    addi $sp, $sp, 32  # Deallocate stack frame
    jr $ra  # Return to caller (result in $v0)

############################################################ 
# PRINT_VERTICES
# Purpose: Print space-separated list of vertices from bitmask
# Input: $a0 = bitmask (e.g., 0b1110 for vertices {1,2,3})
# Output: Console displays "1 2 3 \n"
# Algorithm: Test each bit position 0 to N-1, print if set
############################################################ 
print_vertices:  # Function entry point
    move $t0, $a0  # Copy bitmask to working register
    lw $t2, n_size  # Load N (number of vertices)
    li $t3, 0  # Initialize loop counter i = 0

pv_loop:  # Main loop - test each bit position
    beq $t3, $t2, pv_done  # If i = N, all bits checked - done
    li $t4, 1  # Load constant 1
    sllv $t4, $t4, $t3  # Shift to position i (create mask 1 << i)
    and $t5, $t0, $t4  # Test if bit i is set in bitmask
    beqz $t5, pv_skip  # If bit not set, skip this vertex

    # Print vertex number
    li $v0, 1  # Load syscall code 1 (print integer)
    move $a0, $t3  # Move vertex number to argument
    syscall  # Print vertex number

    # Print space separator
    li $v0, 11  # Load syscall code 11 (print character)
    li $a0, 32  # Load ASCII code for space
    syscall  # Print space

pv_skip:  # Move to next bit position
    addi $t3, $t3, 1  # Increment counter
    j pv_loop  # Continue loop

pv_done:  # All vertices printed
    li $v0, 11  # Load syscall code 11
    li $a0, 10  # Load ASCII code for newline
    syscall  # Print newline
    jr $ra  # Return to caller

############################################################ 
# WRITE_ALL_CLIQUES_FILE (UNUSED IN CURRENT VERSION)
# Purpose: Write all maximum cliques to output.txt
# Note: This function exists but is not called in current version
#       Only write_single_clique_file is used to avoid encoding issues
# Stack frame: 20 bytes (return address + 4 saved registers)
############################################################ 
write_all_cliques_file:  # Function entry point (currently unused)
    addi $sp, $sp, -20  # Allocate stack frame
    sw $ra, 0($sp)  # Save return address
    sw $s0, 4($sp)  # Save $s0 (file descriptor)
    sw $s1, 8($sp)  # Save $s1 (clique counter)
    sw $s2, 12($sp)  # Save $s2 (clique size)
    sw $s3, 16($sp)  # Save $s3 (clique array pointer)

    move $s2, $a0  # Save clique size argument

    # Open file for writing
    li $v0, 13  # Load syscall code 13 (open file)
    la $a0, output_path  # Load output file path
    li $a1, 1  # Set flags: 1 = write-only (create if doesn't exist)
    li $a2, 0  # Set mode (unused)
    syscall  # Open file - returns file descriptor
    move $s0, $v0  # Save file descriptor
    bltz $s0, wacf_done  # If negative, open failed - skip writing

    # Write "Maximum clique size: "
    li $v0, 15  # Load syscall code 15 (write to file)
    move $a0, $s0  # Move file descriptor to argument
    la $a1, msg_result1  # Load message address
    li $a2, 23  # Set number of bytes to write
    syscall  # Write string to file

    # Convert and write size digit
    la $t7, one_char  # Load address of single char buffer
    move $t0, $s2  # Copy clique size
    addi $t0, $t0, 48  # Convert to ASCII (add '0' = 48)
    sb $t0, 0($t7)  # Store ASCII digit in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    move $a1, $t7  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write digit to file

    # Write newline
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    la $a1, newline  # Newline string address
    li $a2, 1  # Write 1 byte
    syscall  # Write newline

    # Write "Number of maximum cliques found: "
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    la $a1, msg_result2  # Message address
    li $a2, 35  # Number of bytes
    syscall  # Write string

    # Convert and write count digit
    la $t7, one_char  # Load char buffer address
    lw $t0, clique_count  # Load clique count
    addi $t0, $t0, 48  # Convert to ASCII
    sb $t0, 0($t7)  # Store in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    move $a1, $t7  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write count digit

    # Write newline
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    la $a1, newline  # Newline address
    li $a2, 1  # Write 1 byte
    syscall  # Write newline

    # Write each clique (loop through all)
    lw $s1, clique_count  # Load total clique count
    la $s3, max_cliques  # Load clique array base address
    li $t9, 1  # Initialize clique display number

wacf_loop:  # Loop through all cliques
    blez $s1, wacf_close  # If no cliques remaining, close file

    # Write newline first (separator)
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    la $a1, newline  # Newline address
    li $a2, 1  # Write 1 byte
    syscall  # Write newline

    # Write "Clique #"
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    la $a1, msg_clique_prefix  # Message address
    li $a2, 8  # Number of bytes (without newline)
    syscall  # Write prefix

    # Write clique number
    la $t7, one_char  # Load char buffer
    move $t0, $t9  # Copy clique number
    addi $t0, $t0, 48  # Convert to ASCII
    sb $t0, 0($t7)  # Store in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    move $a1, $t7  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write number

    # Write ": "
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    la $a1, msg_colon  # Colon+space string
    li $a2, 2  # Write 2 bytes
    syscall  # Write separator

    # Write vertices for this clique
    lw $t0, 0($s3)  # Load clique bitmask from array
    lw $t2, n_size  # Load N
    li $t3, 0  # Initialize vertex counter

wacf_vloop:  # Loop through vertices in this clique
    beq $t3, $t2, wacf_next_clique  # If all vertices checked, next clique
    li $t4, 1  # Load constant 1
    sllv $t4, $t4, $t3  # Shift to bit position
    and $t5, $t0, $t4  # Test if vertex in clique
    beqz $t5, wacf_vskip  # If not in clique, skip

    # Write vertex digit
    la $t7, one_char  # Load char buffer
    move $t6, $t3  # Copy vertex number
    addi $t6, $t6, 48  # Convert to ASCII
    sb $t6, 0($t7)  # Store in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    move $a1, $t7  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write digit

    # Write space
    la $t7, one_char  # Load char buffer
    li $t6, 32  # Load space ASCII code
    sb $t6, 0($t7)  # Store in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $s0  # File descriptor
    move $a1, $t7  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write space

wacf_vskip:  # Next vertex
    addi $t3, $t3, 1  # Increment vertex counter
    j wacf_vloop  # Continue vertex loop

wacf_next_clique:  # Move to next clique
    addi $s3, $s3, 4  # Advance clique pointer
    addi $t9, $t9, 1  # Increment display number
    addi $s1, $s1, -1  # Decrement remaining count
    j wacf_loop  # Continue clique loop

wacf_close:  # Close file
    li $v0, 16  # Load syscall code 16 (close file)
    move $a0, $s0  # File descriptor
    syscall  # Close file

wacf_done:  # Cleanup and return
    lw $ra, 0($sp)  # Restore return address
    lw $s0, 4($sp)  # Restore $s0
    lw $s1, 8($sp)  # Restore $s1
    lw $s2, 12($sp)  # Restore $s2
    lw $s3, 16($sp)  # Restore $s3
    addi $sp, $sp, 20  # Deallocate stack frame
    jr $ra  # Return to caller

############################################################ 
# WRITE_NO_CLIQUE_FILE
# Purpose: Write "no clique detected" message to output.txt
# Used when: Maximum clique size = 0 (no vertices in graph)
# Stack frame: 4 bytes (1 saved register)
############################################################ 
write_no_clique_file:  # Function entry point
    addi $sp, $sp, -4  # Allocate minimal stack frame
    sw $s0, 0($sp)  # Save $s0 (file descriptor)
    
    # Open file for writing
    li $v0, 13  # Load syscall code 13 (open file)
    la $a0, output_path  # Load output file path
    li $a1, 1  # Set flags: write-only
    li $a2, 0  # Set mode (unused)
    syscall  # Open file
    move $s0, $v0  # Save file descriptor
    bltz $s0, wnc_done  # If open failed, skip writing

    # Write message directly from .data segment
    li $v0, 15  # Load syscall code 15 (write to file)
    move $a0, $s0  # File descriptor
    la $a1, msg_no_clique  # Message address
    li $a2, 33  # EXACT length (33 bytes without null terminator)
    syscall  # Write entire message

    # Close file
    li $v0, 16  # Load syscall code 16 (close file)
    move $a0, $s0  # File descriptor
    syscall  # Close file

wnc_done:  # Cleanup and return
    lw $s0, 0($sp)  # Restore $s0
    addi $sp, $sp, 4  # Deallocate stack frame
    jr $ra  # Return to caller

############################################################ 
# WRITE_SINGLE_CLIQUE_FILE
# Purpose: Write only ONE maximum clique to output.txt
# Reason: Avoids UTF-16 encoding issues when writing multiple cliques
# Input: $a0 = clique size, $a1 = clique bitmask
# Output: output.txt with format "Maximum clique size: X\nVertices: ... "
# Stack frame: 12 bytes (return address + 2 saved registers)
############################################################ 
write_single_clique_file:  # Function entry point
    addi $sp, $sp, -12  # Allocate stack frame
    sw $ra, 0($sp)  # Save return address
    sw $s0, 4($sp)  # Save $s0 (clique size)
    sw $s1, 8($sp)  # Save $s1 (clique bitmask)

    move $s0, $a0  # Save clique size argument
    move $s1, $a1  # Save clique bitmask argument

    # Open file - EXACT same way as write_no_clique_file
    li $v0, 13  # Load syscall code 13 (open file)
    la $a0, output_path  # Load file path
    li $a1, 1  # Flags: write-only (creates if doesn't exist)
    li $a2, 0  # Mode: unused
    syscall  # Open file
    move $t8, $v0  # Save file descriptor in $t8 (temporary)
    bltz $t8, wscf_done  # If open failed, skip to cleanup

    # Write "Maximum clique size: " directly from .data
    li $v0, 15  # Load syscall code 15 (write to file)
    move $a0, $t8  # File descriptor
    la $a1, msg_result1  # Message address
    li $a2, 22  # Exact byte count (22 bytes)
    syscall  # Write header string

    # Write size digit (single digit only, N <= 5)
    la $t7, one_char  # Load char buffer address
    move $t0, $s0  # Copy clique size
    addi $t0, $t0, 48  # Convert to ASCII (size + '0')
    sb $t0, 0($t7)  # Store ASCII character in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $t8  # File descriptor
    la $a1, one_char  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write size digit

    # Write newline
    li $v0, 15  # Load syscall code 15
    move $a0, $t8  # File descriptor
    la $a1, newline  # Newline string address
    li $a2, 1  # Write 1 byte
    syscall  # Write newline

    # Write "Vertices in maximum clique: "
    li $v0, 15  # Load syscall code 15
    move $a0, $t8  # File descriptor
    la $a1, msg_result3  # Message address
    li $a2, 30  # Exact byte count (30 bytes)
    syscall  # Write vertex list header

    # Write vertices from bitmask
    move $t0, $s1  # Copy clique bitmask to working register
    lw $t2, n_size  # Load N (number of vertices)
    li $t3, 0  # Initialize vertex counter i = 0

wscf_vloop:  # Loop through all possible vertices
    beq $t3, $t2, wscf_close  # If checked all vertices, close file
    li $t4, 1  # Load constant 1
    sllv $t4, $t4, $t3  # Shift to bit position i (create mask 1 << i)
    and $t5, $t0, $t4  # Test if vertex i is in clique bitmask
    beqz $t5, wscf_vskip  # If bit not set, skip this vertex

    # Write vertex digit to file
    la $t7, one_char  # Load char buffer address
    move $t6, $t3  # Copy vertex number
    addi $t6, $t6, 48  # Convert to ASCII (vertex + '0')
    sb $t6, 0($t7)  # Store ASCII character in buffer
    li $v0, 15  # Load syscall code 15 (write to file)
    move $a0, $t8  # File descriptor
    la $a1, one_char  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write vertex digit

    # Write space separator after vertex
    la $t7, one_char  # Load char buffer address
    li $t6, 32  # Load ASCII code for space
    sb $t6, 0($t7)  # Store space in buffer
    li $v0, 15  # Load syscall code 15
    move $a0, $t8  # File descriptor
    la $a1, one_char  # Buffer address
    li $a2, 1  # Write 1 byte
    syscall  # Write space

wscf_vskip:  # Move to next vertex
    addi $t3, $t3, 1  # Increment vertex counter
    j wscf_vloop  # Continue loop

wscf_close:  # All vertices written
    # Write final newline to end file properly
    li $v0, 15  # Load syscall code 15
    move $a0, $t8  # File descriptor
    la $a1, newline  # Newline address
    li $a2, 1  # Write 1 byte
    syscall  # Write newline

    # Close file
    li $v0, 16  # Load syscall code 16 (close file)
    move $a0, $t8  # File descriptor
    syscall  # Close file - flushes buffer and saves changes

wscf_done:  # Cleanup and return
    lw $ra, 0($sp)  # Restore return address
    lw $s0, 4($sp)  # Restore $s0
    lw $s1, 8($sp)  # Restore $s1
    addi $sp, $sp, 12  # Deallocate stack frame (3 words)
    jr $ra  # Return to caller

