// Hyphenation with Liang's algorithm, as TeX does it, and the pattern files
// that Linux distributions install for it (Ubuntu's hyphen-* packages). The
// files are read when first needed and are not part of this library.
#include "hyphen.h"

#include <unicode/uchar.h>

#include <algorithm>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <unordered_map>

namespace {
struct Patterns {
    std::unordered_map<std::u16string, std::vector<char>> levels;  // before each letter and at the end
    size_t longest = 0;
    int left = 2, right = 3;
};
std::string language = "en";

std::u16string from_utf8(const std::string &s) {  // up to U+FFFF, which every pattern file stays within
    std::u16string out;
    for (size_t i = 0; i < s.size();) {
        const unsigned char c = s[i];
        const int more = c < 0x80 ? 0 : c < 0xE0 ? 1 : c < 0xF0 ? 2 : 3;
        unsigned v = more == 0 ? c : c & (0x3F >> more);
        for (int k = 1; k <= more && i + k < s.size(); k++) v = v << 6 | (s[i + k] & 0x3F);
        out += (char16_t)v;
        i += more + 1;
    }
    return out;
}
std::string file_for(const std::string &tag) {
    const char *env = std::getenv("SIMRENDER_HYPHEN_PATH");
    const std::filesystem::path dir = env && *env ? env : "/usr/share/hyphen";
    std::string want = tag, base = tag.substr(0, tag.find('-'));
    std::replace(want.begin(), want.end(), '-', '_');
    std::string found, any;
    std::error_code ec;
    for (std::filesystem::directory_iterator it(dir, ec), end; !ec && it != end; it.increment(ec)) {
        std::string name = it->path().filename().string(), low = name;
        for (char &c : low) if (c >= 'A' && c <= 'Z') c += 32;
        if (low.size() < 9 || low.rfind("hyph_", 0) || low.substr(low.size() - 4) != ".dic") continue;
        low = low.substr(5, low.size() - 9);
        if (low == want) found = it->path().string();
        // Another region will do. The first by name, so that every machine agrees.
        if ((low == base || low.rfind(base + "_", 0) == 0) && (any.empty() || it->path().string() < any)) any = it->path().string();
    }
    return found.empty() ? any : found;
}
const Patterns &patterns() {
    static std::unordered_map<std::string, Patterns> all;
    auto known = all.find(language);
    if (known != all.end()) return known->second;
    Patterns &p = all[language];
    std::ifstream in(file_for(language));
    std::string line;
    if (!std::getline(in, line) || line.rfind("UTF-8", 0)) return p;  // the older files use other encodings
    while (std::getline(in, line)) {
        while (!line.empty() && (line.back() == '\r' || line.back() == ' ')) line.pop_back();
        if (line.rfind("LEFTHYPHENMIN ", 0) == 0) { p.left = std::max(1, std::atoi(line.c_str() + 14)); continue; }
        if (line.rfind("RIGHTHYPHENMIN ", 0) == 0) { p.right = std::max(1, std::atoi(line.c_str() + 15)); continue; }
        // Rules that also change the spelling are left out, as are comments and other settings.
        if (line.empty() || line[0] == '%' || line[0] == '#' || line.find('/') != line.npos || (line[0] >= 'A' && line[0] <= 'Z')) continue;
        std::u16string letters;
        std::vector<char> levels(1, 0);
        for (char16_t c : from_utf8(line)) {
            if (c >= '0' && c <= '9') levels.back() = (char)(c - '0');
            else { letters += c; levels.push_back(0); }
        }
        p.longest = std::max(p.longest, letters.size());
        p.levels[letters] = std::move(levels);
    }
    return p;
}
}  // namespace

void hyphen::set_language(const std::string &tag) { language = tag.empty() ? "en" : tag; }

std::vector<int> hyphen::points(const std::u16string &word) {
    const Patterns &p = patterns();
    std::vector<int> out;
    const int n = (int)word.size();
    if (p.levels.empty() || n < p.left + p.right || n > 100) return out;
    std::u16string w = u".";
    for (char16_t c : word) w += (char16_t)u_tolower(c);
    w += u'.';
    std::vector<char> best(w.size() + 1, 0);
    for (size_t a = 0; a < w.size(); a++)
        for (size_t len = 1; len <= p.longest && a + len <= w.size(); len++) {
            auto f = p.levels.find(w.substr(a, len));
            if (f == p.levels.end()) continue;
            for (size_t k = 0; k <= len; k++) best[a + k] = std::max(best[a + k], f->second[k]);
        }
    for (int i = p.left; i <= n - p.right; i++) if (best[i + 1] & 1) out.push_back(i);
    return out;
}
