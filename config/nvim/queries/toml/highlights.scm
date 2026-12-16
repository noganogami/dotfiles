; extends

(table
  [
    "["
    "]"
    (bare_key)
    (dotted_key)
    (quoted_key)
  ] @markup.heading
  (#set! priority 105))

(table_array_element
  [
    "[["
    "]]"
    (bare_key)
    (dotted_key)
    (quoted_key)
  ] @markup.heading
  (#set! priority 105))
