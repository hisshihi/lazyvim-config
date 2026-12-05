; extends

((raw_string_literal
  (raw_string_literal_content) @injection.content)
 (#vim-match? @injection.content "\\m\\c^\\%([[:space:]]\\|\\n\\)*\\%(select\\|insert\\|update\\|delete\\|with\\)\\>")
 (#set! injection.language "sql"))

((interpreted_string_literal) @injection.content
 (#vim-match? @injection.content "\\m\\c^\"\\s*\\%(select\\|insert\\|update\\|delete\\|with\\)\\>")
 (#offset! @injection.content 0 1 0 -1)
 (#set! injection.include-children)
 (#set! injection.language "sql"))
