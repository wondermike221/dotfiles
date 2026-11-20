; Quick Capture — permanent registers
; Adjust vault path to match your Obsidian vault before Task 6.

; Temporary test register — remove after Task 2 is verified.
Capture.Register("t", {
    name:   "test file",
    file:   A_Temp "\capture_test_output.txt",
    format: "[{date} {time}] {text}",
    pre:    [],
    post:   [],
})
