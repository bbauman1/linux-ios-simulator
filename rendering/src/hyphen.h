// Where words may be hyphenated.
#pragma once
#include <string>
#include <vector>

namespace hyphen {
void set_language(const std::string &tag);  // lower case, such as "en" or "pt-br"
// Offsets inside `word` (letters only) before which it can be divided, in order.
// Empty when there are no patterns for the language.
std::vector<int> points(const std::u16string &word);
}  // namespace hyphen
